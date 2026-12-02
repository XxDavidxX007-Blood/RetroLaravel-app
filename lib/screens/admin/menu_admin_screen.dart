import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../models/producto.dart';
import '../../services/admin_service.dart';
import '../../services/cliente_service.dart';
import '../../widgets/paginated_list.dart';
import '../../widgets/brand.dart';
import '../../widgets/selector_foto.dart';
import '../../widgets/ui.dart';
import 'admin_home_screen.dart';

class MenuAdminScreen extends StatefulWidget {
  const MenuAdminScreen({super.key});

  @override
  State<MenuAdminScreen> createState() => _MenuAdminScreenState();
}

class _MenuAdminScreenState extends State<MenuAdminScreen> {
  final _lista = PaginatedListController();
  String? _visibilidad;
  String _search = '';
  Map<String, dynamic> _resumen = {};

  Future<void> _formulario([Producto? p]) async {
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => PlatoForm(producto: p)));
    if (ok == true) _lista.reload();
  }

  @override
  Widget build(BuildContext context) {
    final service = context.read<AdminService>();

    return Scaffold(
      appBar: AppBar(
        leading: const MenuButton(),
        title: const Text('Menú'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(104),
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: TextField(
                decoration: const InputDecoration(hintText: 'Buscar plato', prefixIcon: Icon(Icons.search), isDense: true),
                onSubmitted: (v) {
                  _search = v.trim();
                  _lista.reload();
                },
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (final f in const [(null, 'Todos'), ('visible', 'Visibles'), ('oculto', 'Ocultos')])
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(f.$2),
                    selected: _visibilidad == f.$1,
                    onSelected: (_) {
                      setState(() => _visibilidad = f.$1);
                      _lista.reload();
                    },
                  ),
                ),
            ]),
          ]),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(onPressed: _formulario, icon: const Icon(Icons.add), label: const Text('Plato')),
      body: PaginatedList<Producto>(
        controller: _lista,
        syncOn: const {'producto'},
        emptyIcon: Icons.restaurant_menu,
        emptyText: 'No hay platos con este filtro.',
        onPageLoaded: (p) {
          final r = (p.extra['resumen'] as Map?)?.cast<String, dynamic>() ?? {};
          if (mounted) setState(() => _resumen = r);
        },
        header: _resumen.isEmpty
            ? null
            : Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  '${_resumen['total_platos']} platos · ${_resumen['platos_ocultos']} ocultos · precio promedio ${dinero(toDouble(_resumen['precio_promedio']))}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
        fetch: (page) => service.menu(page: page, search: _search, visibilidad: _visibilidad),
        itemBuilder: (ctx, p) => Card(
          child: ListTile(
            leading: FotoProducto(url: p.imagenUrl, width: 56, height: 56, radius: 12),
            title: Text(p.nombre, style: TextStyle(decoration: p.estado ? null : TextDecoration.lineThrough)),
            subtitle: Text('${p.categoria?.nombre ?? ''} · ${dinero(p.precio)}'),
            onTap: () => _formulario(p),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              Switch(
                value: p.estado,
                onChanged: (_) async {
                  if (await ejecutar(context, () => service.toggleVisibilidadPlato(p.id))) _lista.reload();
                },
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  if (await confirmar(context, 'Eliminar plato', '¿Eliminar "${p.nombre}" del menú?', accion: 'Eliminar', peligro: true) && context.mounted) {
                    if (await ejecutar(context, () => service.eliminarPlato(p.id))) _lista.reload();
                  }
                },
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class PlatoForm extends StatefulWidget {
  const PlatoForm({super.key, this.producto});
  final Producto? producto;

  @override
  State<PlatoForm> createState() => _PlatoFormState();
}

class _PlatoFormState extends State<PlatoForm> {
  final _form = GlobalKey<FormState>();
  late final p = widget.producto;
  late final _nombre = TextEditingController(text: p?.nombre ?? '');
  late final _precio = TextEditingController(text: p != null ? p!.precio.toStringAsFixed(0) : '');
  late final _desc = TextEditingController(text: p?.descripcion ?? '');
  late final _imagen = TextEditingController(text: (p?.imagenUrl ?? '').startsWith('http') ? p!.imagenUrl! : '');
  final _stock = TextEditingController(text: '20');
  late int? _categoriaId = p?.categoriaId;
  late bool _visible = p?.estado ?? true;
  List<Categoria> _categorias = [];
  FotoElegida? _foto;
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
    final campos = <String, String>{
      'nombre': _nombre.text.trim(),
      'categoria_producto_id': '$_categoriaId',
      'precio': _precio.text.trim(),
      'descripcion': _desc.text.trim(),
      'estado': _visible ? '1' : '0',
      if (_foto == null && _imagen.text.trim().isNotEmpty) 'imagen_url': _imagen.text.trim(),
      if (p == null) 'stock_inicial': _stock.text.trim(),
    };
    final ok = await ejecutar(context, () => context.read<AdminService>().guardarPlato(p?.id, campos, foto: _foto?.bytes, nombreFoto: _foto?.nombre));
    if (mounted) setState(() => _guardando = false);
    if (ok && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(p == null ? 'Nuevo plato' : 'Editar plato')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          SelectorFoto(urlActual: p?.imagenUrl, nueva: _foto, onElegida: (f) => setState(() => _foto = f)),
          const SizedBox(height: 6),
          Text('Toca la foto para tomar una nueva o elegirla de la galería. Se actualiza en vivo en la app y en la web.', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 16),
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
          TextFormField(controller: _desc, maxLines: 3, decoration: const InputDecoration(labelText: 'Descripción')),
          const SizedBox(height: 12),
          TextFormField(controller: _imagen, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'O pega la URL de una imagen (opcional)')),
          if (p == null) ...[
            const SizedBox(height: 12),
            TextFormField(controller: _stock, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Stock inicial')),
          ],
          SwitchListTile(value: _visible, onChanged: (v) => setState(() => _visible = v), title: const Text('Visible en el menú')),
          const SizedBox(height: 12),
          FilledButton(onPressed: _guardando ? null : _guardar, child: const Text('Guardar')),
        ]),
      ),
    );
  }
}
