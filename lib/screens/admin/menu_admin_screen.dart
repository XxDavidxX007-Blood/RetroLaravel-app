import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/producto.dart';
import '../../services/admin_service.dart';
import '../../services/cliente_service.dart';
import '../../widgets/estado_conexion.dart';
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
  final _busqueda = TextEditingController();

  String? _visibilidad;
  String _search = '';
  Map<String, dynamic> _resumen = {};

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  Future<void> _formulario([Producto? p]) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PlatoForm(producto: p),
      ),
    );
    if (ok == true) _lista.reload();
  }

  Future<void> _cambiarVisibilidad(
    BuildContext ctx,
    AdminService service,
    Producto p,
  ) async {
    final ok = await ejecutar(
      ctx,
      () => service.toggleVisibilidadPlato(p.id),
    );
    if (ok) _lista.reload();
  }

  @override
  Widget build(BuildContext context) {
    final service = context.read<AdminService>();

    const filtros = [
      (null, 'Todos'),
      ('visible', 'Visibles'),
      ('oculto', 'Ocultos'),
    ];

    return Scaffold(
      appBar: AppBar(
        leading: const MenuButton(),
        title: const Text('Menú'),
        actions: const [ServerConfigButton()],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(108),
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
                      hintText: 'Buscar plato o categoría',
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
                            selected: _visibilidad == f.$1,
                            onSelected: (_) {
                              setState(() => _visibilidad = f.$1);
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
        label: const Text('Nuevo plato'),
      ),
      body: PaginatedList<Producto>(
        controller: _lista,
        syncOn: const {'producto'},
        emptyIcon: Icons.restaurant_menu_rounded,
        emptyText: 'No hay platos con este filtro.',
        onPageLoaded: (page) {
          final r = (page.extra['resumen'] as Map?)
                  ?.cast<String, dynamic>() ??
              {};
          if (mounted) setState(() => _resumen = r);
        },
        header: _resumen.isEmpty
            ? null
            : Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: RetroColors.gradienteTarjeta,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: RetroColors.gold.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Row(
                    children: [
                      _resumenDato(
                        '${_resumen['total_platos'] ?? 0}',
                        'Platos',
                        Icons.restaurant_menu_rounded,
                      ),
                      _divisor(),
                      _resumenDato(
                        '${_resumen['platos_ocultos'] ?? 0}',
                        'Ocultos',
                        Icons.visibility_off_outlined,
                      ),
                      _divisor(),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Precio promedio',
                              textAlign: TextAlign.end,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.58),
                                  ),
                            ),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                dinero(toDouble(_resumen['precio_promedio'])),
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                      color: RetroColors.goldLight,
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        fetch: (page) => service.menu(
          page: page,
          search: _search,
          visibilidad: _visibilidad,
        ),
        itemBuilder: (ctx, p) {
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _formulario(p),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FotoProducto(
                          url: p.imagenUrl,
                          width: 82,
                          height: 86,
                          radius: 14,
                          icono: Icons.restaurant_rounded,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.nombre,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        decoration: p.estado
                                            ? null
                                            : TextDecoration.lineThrough,
                                      ),
                                ),
                                const SizedBox(height: 5),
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
                                const SizedBox(height: 9),
                                Text(
                                  dinero(p.precio),
                                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                                        color: RetroColors.goldLight,
                                        fontWeight: FontWeight.w800,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        PopupMenuButton<String>(
                          tooltip: 'Opciones del plato',
                          onSelected: (v) async {
                            if (v == 'editar') {
                              _formulario(p);
                            } else if (v == 'eliminar') {
                              if (await confirmar(
                                    context,
                                    'Eliminar plato',
                                    '¿Eliminar "${p.nombre}" del menú?',
                                    accion: 'Eliminar',
                                    peligro: true,
                                  ) &&
                                  context.mounted) {
                                if (await ejecutar(
                                  context,
                                  () => service.eliminarPlato(p.id),
                                )) {
                                  _lista.reload();
                                }
                              }
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'editar',
                              child: ListTile(
                                dense: true,
                                leading: Icon(Icons.edit_outlined),
                                title: Text('Editar plato'),
                              ),
                            ),
                            PopupMenuItem(
                              value: 'eliminar',
                              child: ListTile(
                                dense: true,
                                leading: Icon(Icons.delete_outline_rounded),
                                title: Text('Eliminar plato'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 11),
                    Divider(
                      height: 1,
                      color: RetroColors.gold.withValues(alpha: 0.12),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: (p.estado
                                    ? const Color(0xFF78B985)
                                    : const Color(0xFFE7A84B))
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Text(
                            p.estado ? 'Visible en el menú' : 'Oculto',
                            style: TextStyle(
                              color: p.estado
                                  ? const Color(0xFF78B985)
                                  : const Color(0xFFE7A84B),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'Mostrar',
                          style: Theme.of(ctx).textTheme.bodySmall,
                        ),
                        Switch.adaptive(
                          value: p.estado,
                          onChanged: (_) => _cambiarVisibilidad(ctx, service, p),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _resumenDato(String valor, String label, IconData icono) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icono,
            color: RetroColors.goldLight,
            size: 18,
          ),
          const SizedBox(height: 5),
          Text(
            valor,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.58),
                ),
          ),
        ],
      ),
    );
  }

  Widget _divisor() {
    return Container(
      height: 44,
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 10),
      color: RetroColors.gold.withValues(alpha: 0.20),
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
  late final _precio = TextEditingController(
    text: p != null ? p!.precio.toStringAsFixed(0) : '',
  );
  late final _desc = TextEditingController(text: p?.descripcion ?? '');
  late final _imagen = TextEditingController(
    text: (p?.imagenUrl ?? '').startsWith('http') ? p!.imagenUrl! : '',
  );

  final _stock = TextEditingController(text: '20');

  late int? _categoriaId = p?.categoriaId;
  late bool _visible = p?.estado ?? true;

  List<Categoria> _categorias = [];
  FotoElegida? _foto;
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
    _desc.dispose();
    _imagen.dispose();
    _stock.dispose();
    super.dispose();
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
      if (_foto == null && _imagen.text.trim().isNotEmpty)
        'imagen_url': _imagen.text.trim(),
      if (p == null) 'stock_inicial': _stock.text.trim(),
    };

    final ok = await ejecutar(
      context,
      () => context.read<AdminService>().guardarPlato(
            p?.id,
            campos,
            foto: _foto?.bytes,
            nombreFoto: _foto?.nombre,
          ),
    );

    if (mounted) setState(() => _guardando = false);
    if (ok && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(p == null ? 'Nuevo plato' : 'Editar plato'),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            SelectorFoto(
              urlActual: p?.imagenUrl,
              nueva: _foto,
              onElegida: (f) => setState(() => _foto = f),
              height: 210,
            ),
            const SizedBox(height: 9),
            Text(
              'Usa una fotografía clara y atractiva. Se mostrará en el menú digital de tus clientes.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.58),
                  ),
            ),
            const SizedBox(height: 18),
            _seccion(
              'Información del plato',
              Column(
                children: [
                  TextFormField(
                    controller: _nombre,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Nombre del plato',
                      prefixIcon: Icon(Icons.restaurant_menu_rounded),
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
                      labelText: 'Precio',
                      prefixText: r'$ ',
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                    validator: (v) =>
                        double.tryParse(v ?? '') == null ||
                                (double.tryParse(v ?? '') ?? -1) < 0
                            ? 'Ingresa un precio válido'
                            : null,
                  ),
                  const SizedBox(height: 13),
                  TextFormField(
                    controller: _desc,
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Descripción',
                      alignLabelWithHint: true,
                      prefixIcon: Icon(Icons.notes_rounded),
                    ),
                  ),
                  const SizedBox(height: 13),
                  TextFormField(
                    controller: _imagen,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'URL de imagen (opcional)',
                      prefixIcon: Icon(Icons.link_rounded),
                    ),
                  ),
                  if (p == null) ...[
                    const SizedBox(height: 13),
                    TextFormField(
                      controller: _stock,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Stock inicial',
                        prefixIcon: Icon(Icons.inventory_2_outlined),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainer,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: RetroColors.gold.withValues(alpha: 0.15),
                ),
              ),
              child: SwitchListTile.adaptive(
                value: _visible,
                onChanged: (v) => setState(() => _visible = v),
                secondary: Icon(
                  _visible
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: RetroColors.goldLight,
                ),
                title: const Text('Visible en el menú'),
                subtitle: Text(
                  _visible
                      ? 'Los clientes pueden ver este plato.'
                      : 'El plato estará oculto para los clientes.',
                ),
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
              label: Text(_guardando ? 'Guardando…' : 'Guardar plato'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _seccion(String titulo, Widget child) {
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
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}
