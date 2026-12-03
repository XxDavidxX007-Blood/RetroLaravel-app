import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/reserva.dart';
import '../../services/cliente_service.dart';
import '../../widgets/estado_conexion.dart';
import '../../widgets/paginated_list.dart';
import '../../widgets/ui.dart';

class MisReservasScreen extends StatefulWidget {
  const MisReservasScreen({super.key});

  @override
  State<MisReservasScreen> createState() => _MisReservasScreenState();
}

class _MisReservasScreenState extends State<MisReservasScreen> {
  final _lista = PaginatedListController();

  Future<void> _abrirFormulario([Reserva? reserva]) async {
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => ReservaClienteForm(reserva: reserva)));
    if (ok == true) _lista.reload();
  }

  @override
  Widget build(BuildContext context) {
    final service = context.read<ClienteService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis reservas'),
        actions: const [ServerConfigButton()],
      ),
      floatingActionButton: FloatingActionButton.extended(onPressed: _abrirFormulario, icon: const Icon(Icons.add), label: const Text('Reservar')),
      body: PaginatedList<Reserva>(
        controller: _lista,
        emptyIcon: Icons.event_seat,
        emptyText: 'No tienes reservas. ¡Aparta tu mesa!',
        fetch: (page) => service.misReservas(page: page),
        itemBuilder: (ctx, r) => Card(
          child: ListTile(
            leading: CircleAvatar(child: Text('${r.mesa?.numero ?? '-'}')),
            title: Text('${r.fecha} · ${r.hora}'),
            subtitle: Text('${r.mesa?.etiqueta ?? 'Mesa'}\n${r.personas} persona(s)'),
            isThreeLine: true,
            trailing: EstadoChip(r.estado),
            onTap: () => showModalBottomSheet(
              context: context,
              showDragHandle: true,
              builder: (sheet) => SafeArea(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  if (r.estado == 'Pendiente' || r.estado == 'Confirmada')
                    ListTile(
                      leading: const Icon(Icons.event_busy, color: Colors.orange),
                      title: const Text('Cancelar reserva'),
                      subtitle: const Text('Queda en tu historial y la mesa se libera'),
                      onTap: () async {
                        Navigator.pop(sheet);
                        if (!await confirmar(context, 'Cancelar reserva', '¿Cancelar tu reserva del ${r.fecha} a las ${r.hora}?', accion: 'Sí, cancelar', peligro: true)) return;
                        if (!context.mounted) return;
                        if (await ejecutar(context, () => service.cancelarReserva(r.id))) _lista.reload();
                      },
                    ),
                  if (r.estado == 'Pendiente' || r.estado == 'Confirmada')
                  ListTile(
                    leading: const Icon(Icons.edit),
                    title: const Text('Modificar reserva'),
                    onTap: () {
                      Navigator.pop(sheet);
                      _abrirFormulario(r);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.delete_outline, color: Colors.red),
                    title: const Text('Eliminar reserva', style: TextStyle(color: Colors.red)),
                    onTap: () async {
                      Navigator.pop(sheet);
                      if (!await confirmar(context, 'Eliminar reserva', 'La mesa quedará libre para otros clientes.', accion: 'Eliminar', peligro: true)) return;
                      if (!context.mounted) return;
                      if (await ejecutar(context, () => service.eliminarReserva(r.id))) _lista.reload();
                    },
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ReservaClienteForm extends StatefulWidget {
  const ReservaClienteForm({super.key, this.reserva});
  final Reserva? reserva;

  @override
  State<ReservaClienteForm> createState() => _ReservaClienteFormState();
}

class _ReservaClienteFormState extends State<ReservaClienteForm> {
  final _form = GlobalKey<FormState>();
  List<Mesa> _mesas = [];
  int? _mesaId;
  DateTime _fecha = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _hora = const TimeOfDay(hour: 19, minute: 0);
  int _personas = 2;
  final _obs = TextEditingController();
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    final r = widget.reserva;
    if (r != null) {
      _mesaId = r.mesaId;
      _fecha = DateTime.tryParse(r.fecha) ?? _fecha;
      final partes = r.hora.split(':');
      if (partes.length >= 2) _hora = TimeOfDay(hour: int.parse(partes[0]), minute: int.parse(partes[1]));
      _personas = r.personas;
      _obs.text = r.observaciones ?? '';
    }
    context.read<ClienteService>().mesas().then((m) {
      if (mounted) setState(() => _mesas = m);
    }).catchError((_) {});
  }

  String _dos(int n) => n.toString().padLeft(2, '0');

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _guardando = true);
    final ok = await ejecutar(
      context,
      () => context.read<ClienteService>().guardarReserva(
            id: widget.reserva?.id,
            mesaId: _mesaId!,
            fecha: '${_fecha.year}-${_dos(_fecha.month)}-${_dos(_fecha.day)}',
            hora: '${_dos(_hora.hour)}:${_dos(_hora.minute)}',
            personas: _personas,
            observaciones: _obs.text.trim().isEmpty ? null : _obs.text.trim(),
          ),
    );
    if (mounted) setState(() => _guardando = false);
    if (ok && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.reserva == null ? 'Nueva reserva' : 'Modificar reserva')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          DropdownButtonFormField<int>(
            initialValue: _mesaId,
            decoration: const InputDecoration(labelText: 'Mesa'),
            items: _mesas
                .map((m) => DropdownMenuItem(
                      value: m.id,
                      child: Text('${m.etiqueta}${m.estado != null && m.estado != 'Disponible' ? ' (${m.estado})' : ''}'),
                    ))
                .toList(),
            onChanged: (v) => setState(() => _mesaId = v),
            validator: (v) => v == null ? 'Selecciona una mesa' : null,
          ),
          const SizedBox(height: 12),
          ListTile(
            shape: RoundedRectangleBorder(side: BorderSide(color: Theme.of(context).colorScheme.outline), borderRadius: BorderRadius.circular(4)),
            leading: const Icon(Icons.calendar_today),
            title: Text('${_dos(_fecha.day)}/${_dos(_fecha.month)}/${_fecha.year}'),
            subtitle: const Text('Fecha'),
            onTap: () async {
              final hoy = DateTime.now();
              final f = await showDatePicker(context: context, initialDate: _fecha.isBefore(hoy) ? hoy : _fecha, firstDate: DateTime(hoy.year, hoy.month, hoy.day), lastDate: hoy.add(const Duration(days: 90)));
              if (f != null) setState(() => _fecha = f);
            },
          ),
          const SizedBox(height: 12),
          ListTile(
            shape: RoundedRectangleBorder(side: BorderSide(color: Theme.of(context).colorScheme.outline), borderRadius: BorderRadius.circular(4)),
            leading: const Icon(Icons.schedule),
            title: Text(_hora.format(context)),
            subtitle: const Text('Hora'),
            onTap: () async {
              final h = await showTimePicker(context: context, initialTime: _hora);
              if (h != null) setState(() => _hora = h);
            },
          ),
          const SizedBox(height: 12),
          Row(children: [
            const Expanded(child: Text('Personas')),
            IconButton(onPressed: _personas > 1 ? () => setState(() => _personas--) : null, icon: const Icon(Icons.remove_circle_outline)),
            Text('$_personas', style: Theme.of(context).textTheme.titleLarge),
            IconButton(onPressed: _personas < 20 ? () => setState(() => _personas++) : null, icon: const Icon(Icons.add_circle_outline)),
          ]),
          const SizedBox(height: 12),
          TextFormField(controller: _obs, maxLines: 3, decoration: const InputDecoration(labelText: 'Observaciones (opcional)')),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _guardando ? null : _guardar,
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
            child: const Text('Guardar reserva'),
          ),
        ]),
      ),
    );
  }
}
