import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../models/producto.dart';
import '../../services/admin_service.dart';
import '../../services/cliente_service.dart';
import '../../state/auth_provider.dart';
import '../../widgets/paginated_list.dart';
import '../../widgets/brand.dart';
import '../../widgets/ui.dart';
import 'admin_home_screen.dart';

class InventarioScreen extends StatefulWidget {
  const InventarioScreen({super.key});

  @override
  State<InventarioScreen> createState() => _InventarioScreenState();
}

class _InventarioScreenState extends State<InventarioScreen> {
  final _lista = PaginatedListController();
  String? _filtro;
  String _search = '';
  Map<String, dynamic> _resumen = {};

  Future<void> _movimiento(Producto p, String tipo) async {
    final cantidad = TextEditingController();
    final motivo = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${tipo == 'entrada' ? 'Entrada' : 'Salida'} de ${p.nombre}'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Stock actual: ${p.inventario?.cantidad ?? 0} ${p.inventario?.unidad ?? ''}'),
          const SizedBox(height: 12),
          TextField(controller: cantidad, autofocus: true, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Cantidad')),
          const SizedBox(height: 12),
          TextField(controller: motivo, decoration: const InputDecoration(labelText: 'Motivo (opcional)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Registrar')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final n = int.tryParse(cantidad.text) ?? 0;
    if (await ejecutar(context, () => context.read<AdminService>().movimientoStock(p.id, tipo, n, motivo.text.trim()))) _lista.reload();
  }

  Future<void> _historial(Producto p) async {
    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.6,
        child: FutureBuilder<List<MovimientoInventario>>(
          future: context.read<AdminService>().historial(p.id),
          builder: (ctx, snap) {
            if (snap.hasError) return Center(child: Text(mensajeDeError(snap.error!)));
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final movs = snap.data!;
            if (movs.isEmpty) return const EmptyState(icono: Icons.history, texto: 'Sin movimientos registrados.');
            return ListView(children: [
              Padding(padding: const EdgeInsets.all(16), child: Text('Historial · ${p.nombre}', style: Theme.of(ctx).textTheme.titleMedium)),
              ...movs.map((m) => ListTile(
                    leading: Icon(m.esEntrada ? Icons.arrow_downward : Icons.arrow_upward, color: m.esEntrada ? Colors.green : Colors.red),
                    title: Text('${m.esEntrada ? '+' : '-'}${m.cantidad} · ${m.tipo}'),
                    subtitle: Text('${m.motivo ?? ''}\n${fechaHora(m.fecha)}'),
                    isThreeLine: true,
                  )),
            ]);
          },
        ),
      ),
    );
  }

  Future<void> _formulario([Producto? p]) async {
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => InventarioForm(producto: p)));
    if (ok == true) _lista.reload();
  }

  @override
  Widget build(BuildContext context) {
    final service = context.read<AdminService>();
    final esAdmin = context.read<AuthProvider>().user!.isAdmin;
    const filtros = [(null, 'Todos'), ('con_stock', 'Con stock'), ('stock_bajo', 'Stock bajo'), ('sin_stock', 'Sin stock')];

    return Scaffold(
      appBar: AppBar(
        leading: const MenuButton(),
        title: const Text('Inventario'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(104),
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: TextField(
                decoration: const InputDecoration(hintText: 'Buscar producto o categoría', prefixIcon: Icon(Icons.search), isDense: true),
                onSubmitted: (v) {
                  _search = v.trim();
                  _lista.reload();
                },
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8), children: [
                for (final f in filtros)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(f.$2),
                      selected: _filtro == f.$1,
                      onSelected: (_) {
                        setState(() => _filtro = f.$1);
                        _lista.reload();
                      },
                    ),
                  ),
              ]),
            ),
          ]),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(onPressed: _formulario, icon: const Icon(Icons.add), label: const Text('Producto')),
      body: PaginatedList<Producto>(
        controller: _lista,
        emptyIcon: Icons.inventory_2_outlined,
        emptyText: 'No hay productos con este filtro.',
        onPageLoaded: (p) {
          final r = (p.extra['resumen'] as Map?)?.cast<String, dynamic>() ?? {};
          if (mounted) setState(() => _resumen = r);
        },
        header: _resumen.isEmpty
            ? null
            : SizedBox(
                height: 92,
                child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.all(4), children: [
                  SizedBox(width: 170, child: MetricCard(titulo: 'Productos', valor: '${_resumen['total_productos']}', icono: Icons.inventory_2, color: Colors.blue)),
                  SizedBox(width: 200, child: MetricCard(titulo: 'Valor en stock', valor: dinero(toDouble(_resumen['valor_stock'])), icono: Icons.attach_money, color: Colors.green)),
                  SizedBox(width: 170, child: MetricCard(titulo: 'Stock bajo', valor: '${_resumen['stock_bajo']}', icono: Icons.warning_amber, color: Colors.orange)),
                  SizedBox(width: 170, child: MetricCard(titulo: 'Sin stock', valor: '${_resumen['sin_stock']}', icono: Icons.remove_shopping_cart, color: Colors.red)),
                  SizedBox(width: 170, child: MetricCard(titulo: 'Operaciones del mes', valor: '${_resumen['operaciones_mes']}', icono: Icons.swap_vert, color: Colors.purple)),
                ]),
              ),
        fetch: (page) => service.inventario(page: page, search: _search, filtroStock: _filtro),
        itemBuilder: (ctx, p) {
          final inv = p.inventario;
          return Card(
            child: ListTile(
              leading: FotoProducto(url: p.imagenUrl, width: 52, height: 52, radius: 12),
              title: Text(p.nombre, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('${p.categoria?.nombre ?? ''} · ${dinero(p.precio)}\nStock: ${inv?.cantidad ?? 0} ${inv?.unidad ?? ''} (mín. ${inv?.stockMinimo ?? 0})'),
              isThreeLine: true,
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                EstadoChip(inv?.estadoStock ?? 'sin_stock'),
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    switch (v) {
                      case 'entrada':
                      case 'salida':
                        await _movimiento(p, v);
                      case 'historial':
                        await _historial(p);
                      case 'editar':
                        await _formulario(p);
                      case 'eliminar':
                        if (await confirmar(context, 'Eliminar producto', 'Se eliminará "${p.nombre}" junto con su inventario e historial. Esta acción no se puede deshacer.', accion: 'Eliminar', peligro: true) && context.mounted) {
                          if (await ejecutar(context, () => service.eliminarProductoInventario(p.id))) _lista.reload();
                        }
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'entrada', child: Text('Registrar entrada')),
                    const PopupMenuItem(value: 'salida', child: Text('Registrar salida')),
                    const PopupMenuItem(value: 'historial', child: Text('Ver historial')),
                    const PopupMenuItem(value: 'editar', child: Text('Editar')),
                    if (esAdmin) const PopupMenuItem(value: 'eliminar', child: Text('Eliminar')),
                  ],
                ),
              ]),
            ),
          );
        },
      ),
    );
  }
}

/// Crear producto con stock inicial o editar datos/mínimos.
class InventarioForm extends StatefulWidget {
  const InventarioForm({super.key, this.producto});
  final Producto? producto;

  @override
  State<InventarioForm> createState() => _InventarioFormState();
}

class _InventarioFormState extends State<InventarioForm> {
  final _form = GlobalKey<FormState>();
  late final p = widget.producto;
  late final _nombre = TextEditingController(text: p?.nombre ?? '');
  late final _precio = TextEditingController(text: p != null ? p!.precio.toStringAsFixed(0) : '');
  late final _unidad = TextEditingController(text: p?.inventario?.unidad ?? 'uds');
  late final _cantidad = TextEditingController(text: '${p?.inventario?.cantidad ?? 0}');
  late final _minimo = TextEditingController(text: '${p?.inventario?.stockMinimo ?? 5}');
  late int? _categoriaId = p?.categoriaId;
  List<Categoria> _categorias = [];
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    context.read<ClienteService>().categorias().then((c) {
      if (mounted) setState(() => _categorias = c);
    }).catchError((_) {});
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _guardando = true);
    final s = context.read<AdminService>();
    final base = {
      'nombre': _nombre.text.trim(),
      'categoria_producto_id': _categoriaId,
      'precio': double.tryParse(_precio.text) ?? 0,
      'unidad': _unidad.text.trim(),
      'stock_minimo': int.tryParse(_minimo.text) ?? 0,
    };
    final ok = await ejecutar(
      context,
      () => p == null
          ? s.crearProductoInventario({...base, 'stock_inicial': int.tryParse(_cantidad.text) ?? 0})
          : s.actualizarInventario(p!.id, {...base, 'cantidad': int.tryParse(_cantidad.text) ?? 0}),
    );
    if (mounted) setState(() => _guardando = false);
    if (ok && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    String? numero(String? v) => int.tryParse(v ?? '') == null ? 'Número entero' : null;

    return Scaffold(
      appBar: AppBar(title: Text(p == null ? 'Nuevo producto' : 'Editar ${p!.nombre}')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(controller: _nombre, decoration: const InputDecoration(labelText: 'Nombre'), validator: (v) => v == null || v.trim().isEmpty ? 'Obligatorio' : null),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            initialValue: _categorias.any((c) => c.id == _categoriaId) ? _categoriaId : null,
            decoration: const InputDecoration(labelText: 'Categoría'),
            items: _categorias.map((c) => DropdownMenuItem(value: c.id, child: Text(c.nombre))).toList(),
            onChanged: (v) => setState(() => _categoriaId = v),
            validator: (v) => v == null ? 'Selecciona una categoría' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(controller: _precio, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Precio', prefixText: r'$ '), validator: (v) => double.tryParse(v ?? '') == null ? 'Precio inválido' : null),
          const SizedBox(height: 12),
          TextFormField(controller: _unidad, decoration: const InputDecoration(labelText: 'Unidad (uds, kg, lt…)')),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextFormField(controller: _cantidad, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: p == null ? 'Stock inicial' : 'Cantidad actual'), validator: numero)),
            const SizedBox(width: 12),
            Expanded(child: TextFormField(controller: _minimo, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Stock mínimo'), validator: numero)),
          ]),
          const SizedBox(height: 20),
          FilledButton(onPressed: _guardando ? null : _guardar, child: const Text('Guardar')),
        ]),
      ),
    );
  }
}
