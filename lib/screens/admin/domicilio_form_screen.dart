import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../models/producto.dart';
import '../../services/admin_service.dart';
import '../../services/cliente_service.dart';
import '../../widgets/brand.dart';
import '../../widgets/ui.dart';

/// Registro manual de un domicilio por el personal (pedido telefónico).
class DomicilioFormScreen extends StatefulWidget {
  const DomicilioFormScreen({super.key});

  @override
  State<DomicilioFormScreen> createState() => _DomicilioFormScreenState();
}

class _DomicilioFormScreenState extends State<DomicilioFormScreen> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _telefono = TextEditingController();
  final _direccion = TextEditingController();
  final _obs = TextEditingController();
  List<Producto> _productos = [];
  final Map<int, int> _cantidades = {};
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    final service = context.read<ClienteService>();
    service.productos(page: 1).then((r) async {
      final todos = [...r.items];
      var page = r;
      while (page.hasMore) {
        page = await service.productos(page: page.currentPage + 1);
        todos.addAll(page.items);
      }
      if (mounted) setState(() => _productos = todos);
    }).catchError((_) {});
  }

  double get _total => _productos.fold(0, (s, p) => s + p.precio * (_cantidades[p.id] ?? 0));

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    if (_cantidades.values.every((c) => c == 0)) {
      mostrarMensaje(context, 'Agrega al menos un producto.', error: true);
      return;
    }
    setState(() => _guardando = true);
    final ok = await ejecutar(
      context,
      () => context.read<AdminService>().crearDomicilio({
        'nombre_cliente': _nombre.text.trim(),
        'telefono': _telefono.text.trim(),
        'direccion': _direccion.text.trim(),
        'observaciones': _obs.text.trim(),
        'productos': _cantidades.entries.where((e) => e.value > 0).map((e) => {'id': e.key, 'cantidad': e.value}).toList(),
      }),
    );
    if (mounted) setState(() => _guardando = false);
    if (ok && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    String? requerido(String? v) => v == null || v.trim().isEmpty ? 'Campo obligatorio' : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo domicilio')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 100), children: [
          TextFormField(controller: _nombre, decoration: const InputDecoration(labelText: 'Nombre del cliente'), validator: requerido),
          const SizedBox(height: 12),
          TextFormField(controller: _telefono, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Teléfono')),
          const SizedBox(height: 12),
          TextFormField(controller: _direccion, decoration: const InputDecoration(labelText: 'Dirección de entrega'), validator: requerido),
          const SizedBox(height: 12),
          TextFormField(controller: _obs, decoration: const InputDecoration(labelText: 'Observaciones')),
          const SizedBox(height: 16),
          Text('Productos', style: Theme.of(context).textTheme.titleMedium),
          if (_productos.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
          ..._productos.map((p) {
            final c = _cantidades[p.id] ?? 0;
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: FotoProducto(url: p.imagenUrl, width: 48, height: 48, radius: 10),
              title: Text(p.nombre),
              subtitle: Text('${dinero(p.precio)} · stock ${p.inventario?.cantidad ?? '-'}'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(onPressed: c > 0 ? () => setState(() => _cantidades[p.id] = c - 1) : null, icon: const Icon(Icons.remove_circle_outline)),
                Text('$c'),
                IconButton(onPressed: () => setState(() => _cantidades[p.id] = c + 1), icon: const Icon(Icons.add_circle_outline)),
              ]),
            );
          }),
        ]),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _guardando ? null : _guardar,
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
            child: Text('Registrar domicilio · ${dinero(_total)}'),
          ),
        ),
      ),
    );
  }
}
