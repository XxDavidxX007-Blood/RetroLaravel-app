import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/producto.dart';
import '../../services/admin_service.dart';
import '../../services/cliente_service.dart';
import '../../state/auth_provider.dart';
import '../../widgets/estado_conexion.dart';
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
  final _busqueda = TextEditingController();

  String? _filtro;
  String _search = '';
  Map<String, dynamic> _resumen = {};

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  Future<void> _movimiento(Producto p, String tipo) async {
    final cantidad = TextEditingController();
    final motivo = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).colorScheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: RetroColors.gold.withValues(alpha: 0.22),
          ),
        ),
        title: Text(
          tipo == 'entrada' ? 'Registrar entrada' : 'Registrar salida',
          style: Theme.of(ctx).textTheme.titleLarge,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              p.nombre,
              style: Theme.of(ctx).textTheme.titleSmall,
            ),
            const SizedBox(height: 5),
            Text(
              'Stock actual: ${p.inventario?.cantidad ?? 0} ${p.inventario?.unidad ?? ''}',
              style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                    color: Theme.of(ctx)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.62),
                  ),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: cantidad,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Cantidad',
                prefixIcon: Icon(Icons.numbers_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: motivo,
              decoration: const InputDecoration(
                labelText: 'Motivo (opcional)',
                prefixIcon: Icon(Icons.notes_rounded),
              ),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Registrar'),
          ),
        ],
      ),
    );

    if (ok == true && mounted) {
      final n = int.tryParse(cantidad.text) ?? 0;
      if (n <= 0) {
        mostrarMensaje(context, 'Ingresa una cantidad mayor que cero.', error: true);
      } else {
        final correcto = await ejecutar(
          context,
          () => context.read<AdminService>().movimientoStock(
                p.id,
                tipo,
                n,
                motivo.text.trim(),
              ),
        );
        if (correcto) _lista.reload();
      }
    }

    cantidad.dispose();
    motivo.dispose();
  }

  Future<void> _historial(Producto p) async {
    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.72,
          child: FutureBuilder<List<MovimientoInventario>>(
            future: context.read<AdminService>().historial(p.id),
            builder: (ctx, snap) {
              if (snap.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(mensajeDeError(snap.error!)),
                  ),
                );
              }
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final movs = snap.data!;
              if (movs.isEmpty) {
                return const EmptyState(
                  icono: Icons.history_rounded,
                  texto: 'Todavía no hay movimientos registrados.',
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Historial de inventario',
                          style: Theme.of(ctx).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          p.nombre,
                          style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                                color: RetroColors.goldLight,
                              ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: movs.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (ctx, i) {
                        final m = movs[i];
                        final entrada = m.esEntrada;
                        final color = entrada
                            ? const Color(0xFF78B985)
                            : const Color(0xFFE17D78);

                        return Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: Theme.of(ctx).colorScheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: color.withValues(alpha: 0.20),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: Icon(
                                  entrada
                                      ? Icons.south_west_rounded
                                      : Icons.north_east_rounded,
                                  color: color,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${entrada ? '+' : '-'}${m.cantidad} · ${m.tipo}',
                                      style: Theme.of(ctx).textTheme.titleSmall,
                                    ),
                                    if ((m.motivo ?? '').isNotEmpty) ...[
                                      const SizedBox(height: 3),
                                      Text(
                                        m.motivo!,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(ctx).textTheme.bodySmall,
                                      ),
                                    ],
                                    if (m.fecha != null) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        fechaHora(m.fecha),
                                        style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                                              color: Theme.of(ctx)
                                                  .colorScheme
                                                  .onSurface
                                                  .withValues(alpha: 0.48),
                                            ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _formulario([Producto? p]) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => InventarioForm(producto: p),
      ),
    );
    if (ok == true) _lista.reload();
  }

  @override
  Widget build(BuildContext context) {
    final service = context.read<AdminService>();
    final esAdmin = context.read<AuthProvider>().user!.isAdmin;

    const filtros = [
      (null, 'Todos'),
      ('con_stock', 'Con stock'),
      ('stock_bajo', 'Stock bajo'),
      ('sin_stock', 'Sin stock'),
    ];

    return Scaffold(
      appBar: AppBar(
        leading: const MenuButton(),
        title: const Text('Inventario'),
        actions: const [ServerConfigButton()],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(112),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: TextField(
                    controller: _busqueda,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (v) {
                      _search = v.trim();
                      _lista.reload();
                    },
                    decoration: InputDecoration(
                      hintText: 'Buscar producto o categoría',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: IconButton(
                        tooltip: 'Buscar',
                        onPressed: () {
                          _search = _busqueda.text.trim();
                          _lista.reload();
                        },
                        icon: const Icon(Icons.arrow_forward_rounded),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: [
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
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _formulario,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Producto'),
      ),
      body: PaginatedList<Producto>(
        controller: _lista,
        emptyIcon: Icons.inventory_2_outlined,
        emptyText: 'No hay productos con este filtro.',
        onPageLoaded: (page) {
          final r = (page.extra['resumen'] as Map?)
                  ?.cast<String, dynamic>() ??
              {};
          if (mounted) setState(() => _resumen = r);
        },
        header: _resumen.isEmpty
            ? null
            : SizedBox(
                height: 104,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  children: [
                    _metricBox(
                      'Productos',
                      '${_resumen['total_productos'] ?? 0}',
                      Icons.inventory_2_rounded,
                      const Color(0xFF83A9D5),
                    ),
                    _metricBox(
                      'Valor en stock',
                      dinero(toDouble(_resumen['valor_stock'])),
                      Icons.payments_outlined,
                      const Color(0xFF78B985),
                      width: 190,
                    ),
                    _metricBox(
                      'Stock bajo',
                      '${_resumen['stock_bajo'] ?? 0}',
                      Icons.warning_amber_rounded,
                      const Color(0xFFE7A84B),
                    ),
                    _metricBox(
                      'Sin stock',
                      '${_resumen['sin_stock'] ?? 0}',
                      Icons.remove_shopping_cart_rounded,
                      const Color(0xFFE17D78),
                    ),
                    _metricBox(
                      'Operaciones del mes',
                      '${_resumen['operaciones_mes'] ?? 0}',
                      Icons.swap_vert_rounded,
                      const Color(0xFFB79ACF),
                      width: 190,
                    ),
                  ],
                ),
              ),
        fetch: (page) => service.inventario(
          page: page,
          search: _search,
          filtroStock: _filtro,
        ),
        itemBuilder: (ctx, p) {
          final inv = p.inventario;

          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  FotoProducto(
                    url: p.imagenUrl,
                    width: 70,
                    height: 78,
                    radius: 14,
                    icono: Icons.inventory_2_outlined,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.nombre,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          p.categoria?.nombre ?? 'Sin categoría',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                                color: Theme.of(ctx)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.55),
                              ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          dinero(p.precio),
                          style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                                color: RetroColors.goldLight,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 5,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            EstadoChip(inv?.estadoStock ?? 'sin_stock'),
                            Text(
                              '${inv?.cantidad ?? 0} ${inv?.unidad ?? 'uds'} · mín. ${inv?.stockMinimo ?? 0}',
                              style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                                    fontSize: 10,
                                    color: Theme.of(ctx)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.62),
                                  ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Acciones del producto',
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
                          if (await confirmar(
                                context,
                                'Eliminar producto',
                                'Se eliminará "${p.nombre}" junto con su inventario e historial. Esta acción no se puede deshacer.',
                                accion: 'Eliminar',
                                peligro: true,
                              ) &&
                              context.mounted) {
                            if (await ejecutar(
                              context,
                              () => service.eliminarProductoInventario(p.id),
                            )) {
                              _lista.reload();
                            }
                          }
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'entrada',
                        child: ListTile(
                          dense: true,
                          leading: Icon(Icons.south_west_rounded),
                          title: Text('Registrar entrada'),
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'salida',
                        child: ListTile(
                          dense: true,
                          leading: Icon(Icons.north_east_rounded),
                          title: Text('Registrar salida'),
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'historial',
                        child: ListTile(
                          dense: true,
                          leading: Icon(Icons.history_rounded),
                          title: Text('Ver historial'),
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'editar',
                        child: ListTile(
                          dense: true,
                          leading: Icon(Icons.edit_outlined),
                          title: Text('Editar'),
                        ),
                      ),
                      if (esAdmin)
                        const PopupMenuItem(
                          value: 'eliminar',
                          child: ListTile(
                            dense: true,
                            leading: Icon(Icons.delete_outline_rounded),
                            title: Text('Eliminar'),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _metricBox(
    String titulo,
    String valor,
    IconData icono,
    Color color, {
    double width = 166,
  }) {
    return SizedBox(
      width: width,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: MetricCard(
          titulo: titulo,
          valor: valor,
          icono: icono,
          color: color,
        ),
      ),
    );
  }
}

/// Crear producto con stock inicial o editar datos y mínimos.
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
  late final _precio = TextEditingController(
    text: p != null ? p!.precio.toStringAsFixed(0) : '',
  );
  late final _unidad = TextEditingController(
    text: p?.inventario?.unidad ?? 'uds',
  );
  late final _cantidad = TextEditingController(
    text: '${p?.inventario?.cantidad ?? 0}',
  );
  late final _minimo = TextEditingController(
    text: '${p?.inventario?.stockMinimo ?? 5}',
  );

  late int? _categoriaId = p?.categoriaId;
  List<Categoria> _categorias = [];
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    context.read<ClienteService>().categorias().then((categorias) {
      if (mounted) setState(() => _categorias = categorias);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _nombre.dispose();
    _precio.dispose();
    _unidad.dispose();
    _cantidad.dispose();
    _minimo.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;

    setState(() => _guardando = true);
    final service = context.read<AdminService>();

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
          ? service.crearProductoInventario({
              ...base,
              'stock_inicial': int.tryParse(_cantidad.text) ?? 0,
            })
          : service.actualizarInventario(p!.id, {
              ...base,
              'cantidad': int.tryParse(_cantidad.text) ?? 0,
            }),
    );

    if (mounted) setState(() => _guardando = false);
    if (ok && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    String? numero(String? v) =>
        int.tryParse(v ?? '') == null ? 'Ingresa un número entero' : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(p == null ? 'Nuevo producto' : 'Editar producto'),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            _formSection(
              titulo: 'Información del producto',
              subtitulo: 'Datos principales para identificarlo.',
              child: Column(
                children: [
                  TextFormField(
                    controller: _nombre,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Nombre del producto',
                      prefixIcon: Icon(Icons.inventory_2_outlined),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Este campo es obligatorio'
                        : null,
                  ),
                  const SizedBox(height: 13),
                  DropdownButtonFormField<int>(
                    initialValue: _categorias.any((c) => c.id == _categoriaId)
                        ? _categoriaId
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'Categoría',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    items: _categorias
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.id,
                            child: Text(c.nombre),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _categoriaId = v),
                    validator: (v) =>
                        v == null ? 'Selecciona una categoría' : null,
                  ),
                  const SizedBox(height: 13),
                  TextFormField(
                    controller: _precio,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Precio de referencia',
                      prefixText: r'$ ',
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                    validator: (v) =>
                        double.tryParse(v ?? '') == null || (double.tryParse(v ?? '') ?? -1) < 0
                            ? 'Ingresa un precio válido'
                            : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _formSection(
              titulo: 'Control de existencias',
              subtitulo: 'Define la unidad y los niveles de inventario.',
              child: Column(
                children: [
                  TextFormField(
                    controller: _unidad,
                    decoration: const InputDecoration(
                      labelText: 'Unidad (uds, kg, lt…)',
                      prefixIcon: Icon(Icons.straighten_rounded),
                    ),
                  ),
                  const SizedBox(height: 13),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _cantidad,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: p == null ? 'Stock inicial' : 'Cantidad actual',
                            prefixIcon: const Icon(Icons.numbers_rounded),
                          ),
                          validator: numero,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _minimo,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Stock mínimo',
                            prefixIcon: Icon(Icons.warning_amber_rounded),
                          ),
                          validator: numero,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _guardando ? null : _guardar,
              icon: _guardando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_guardando ? 'Guardando…' : 'Guardar producto'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _formSection({
    required String titulo,
    required String subtitulo,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: RetroColors.gold.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            subtitulo,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.55),
                ),
          ),
          const SizedBox(height: 17),
          child,
        ],
      ),
    );
  }
}
