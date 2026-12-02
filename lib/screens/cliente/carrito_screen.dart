import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../models/reserva.dart';
import '../../services/cliente_service.dart';
import '../../services/realtime_service.dart';
import '../../state/auth_provider.dart';
import '../../state/cart_provider.dart';
import '../../widgets/brand.dart';
import '../../widgets/ui.dart';

/// Carrito + checkout: en mesa, a domicilio o para llevar.
class CarritoScreen extends StatefulWidget {
  const CarritoScreen({super.key});

  @override
  State<CarritoScreen> createState() => _CarritoScreenState();
}

class _CarritoScreenState extends State<CarritoScreen> {
  final _form = GlobalKey<FormState>();
  String _tipo = 'mesa';
  List<Mesa> _mesas = [];
  Mesa? _mesa;
  final _direccion = TextEditingController();
  final _barrio = TextEditingController();
  late final _telefono = TextEditingController(text: context.read<AuthProvider>().user?.telefono ?? '');
  late final _recoge = TextEditingController(text: context.read<AuthProvider>().user?.nombreCompleto ?? '');
  final _hora = TextEditingController();
  bool _enviando = false;

  @override
  void initState() {
    super.initState();
    context.read<ClienteService>().mesas().then((m) {
      if (mounted) setState(() => _mesas = m);
    }).catchError((_) {});
  }

  Future<void> _confirmar() async {
    if (!_form.currentState!.validate()) return;
    final cart = context.read<CartProvider>();
    final datos = <String, dynamic>{
      'tipo_pedido': _tipo,
      'items': cart.toItemsJson(),
      if (_tipo == 'mesa') ...{'mesa_numero': _mesa?.numero, 'mesa_capacidad': _mesa?.capacidad},
      if (_tipo == 'domicilio') ...{'direccion': _direccion.text.trim(), 'barrio': _barrio.text.trim(), 'telefono': _telefono.text.trim()},
      if (_tipo == 'llevar') ...{'nombre_recoge': _recoge.text.trim(), 'hora_recogida': _hora.text.trim()},
    };

    setState(() => _enviando = true);
    try {
      final (_, mensaje) = await context.read<ClienteService>().crearPedido(datos);
      if (!mounted) return;
      cart.vaciar();
      context.read<RealtimeService>().notificarCambioLocal('pedido');
      mostrarMensaje(context, mensaje);
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) mostrarMensaje(context, mensajeDeError(e), error: true);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    String? requerido(String? v) => v == null || v.trim().isEmpty ? 'Campo obligatorio' : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Tu pedido')),
      body: cart.vacio
          ? const EmptyState(icono: Icons.shopping_cart_outlined, texto: 'Tu carrito está vacío.')
          : Form(
              key: _form,
              child: ListView(padding: const EdgeInsets.only(bottom: 120), children: [
                ...cart.items.map((i) => Card(
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(children: [
                          ListTile(
                            leading: Hero(tag: 'foto-${i.producto.id}', child: FotoProducto(url: i.producto.imagenUrl, width: 56, height: 56, radius: 12)),
                            title: Text(i.producto.nombre),
                            subtitle: Text('${dinero(i.producto.precio)} c/u'),
                            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                              IconButton(onPressed: () => cart.quitar(i.producto), icon: const Icon(Icons.remove_circle_outline)),
                              Text('${i.cantidad}', style: const TextStyle(fontWeight: FontWeight.bold)),
                              IconButton(onPressed: () => cart.agregar(i.producto), icon: const Icon(Icons.add_circle_outline)),
                            ]),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: TextFormField(
                              initialValue: i.observacion,
                              decoration: const InputDecoration(hintText: 'Nota para cocina (opcional)', isDense: true),
                              onChanged: (v) => cart.nota(i.producto.id, v),
                            ),
                          ),
                        ]),
                      ),
                    )),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text('¿Cómo quieres tu pedido?', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'mesa', label: Text('En mesa'), icon: Icon(Icons.table_restaurant)),
                        ButtonSegment(value: 'domicilio', label: Text('Domicilio'), icon: Icon(Icons.delivery_dining)),
                        ButtonSegment(value: 'llevar', label: Text('Llevar'), icon: Icon(Icons.shopping_bag)),
                      ],
                      selected: {_tipo},
                      onSelectionChanged: (s) => setState(() => _tipo = s.first),
                    ),
                    const SizedBox(height: 16),
                    if (_tipo == 'mesa')
                      DropdownButtonFormField<Mesa>(
                        initialValue: _mesa,
                        decoration: const InputDecoration(labelText: 'Mesa'),
                        items: _mesas.map((m) => DropdownMenuItem(value: m, child: Text(m.etiqueta))).toList(),
                        onChanged: (m) => setState(() => _mesa = m),
                        validator: (m) => m == null ? 'Selecciona tu mesa' : null,
                      ),
                    if (_tipo == 'domicilio') ...[
                      TextFormField(controller: _direccion, decoration: const InputDecoration(labelText: 'Dirección'), validator: requerido),
                      const SizedBox(height: 12),
                      TextFormField(controller: _barrio, decoration: const InputDecoration(labelText: 'Barrio (opcional)')),
                      const SizedBox(height: 12),
                      TextFormField(controller: _telefono, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Teléfono'), validator: requerido),
                    ],
                    if (_tipo == 'llevar') ...[
                      TextFormField(controller: _recoge, decoration: const InputDecoration(labelText: '¿Quién recoge?'), validator: requerido),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _hora,
                        readOnly: true,
                        decoration: const InputDecoration(labelText: 'Hora de recogida (opcional)', suffixIcon: Icon(Icons.schedule)),
                        onTap: () async {
                          final t = await showTimePicker(context: context, initialTime: TimeOfDay.now());
                          if (t != null && context.mounted) _hora.text = t.format(context);
                        },
                      ),
                    ],
                  ]),
                ),
              ]),
            ),
      bottomNavigationBar: cart.vacio
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                  onPressed: _enviando ? null : _confirmar,
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                  child: _enviando
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : ContadorAnimado('Confirmar pedido · ${dinero(cart.total)}'),
                ),
              ),
            ),
    );
  }
}
