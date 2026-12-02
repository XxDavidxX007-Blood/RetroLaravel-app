import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/otros.dart';
import '../../models/reserva.dart';
import '../../models/user.dart';
import '../../services/admin_service.dart';
import '../../services/cliente_service.dart';
import '../../widgets/estado_conexion.dart';
import '../../widgets/paginated_list.dart';
import '../../widgets/ui.dart';
import 'admin_home_screen.dart';

class ReservasAdminScreen extends StatefulWidget {
  const ReservasAdminScreen({super.key});

  @override
  State<ReservasAdminScreen> createState() => _ReservasAdminScreenState();
}

class _ReservasAdminScreenState extends State<ReservasAdminScreen> {
  final _lista = PaginatedListController();
  String _tab = 'todas';
  Map<String, dynamic> _resumen = {};

  Future<void> _form([Reserva? r]) async {
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => ReservaAdminForm(reserva: r)));
    if (ok == true) _lista.reload();
  }

  @override
  Widget build(BuildContext context) {
    final service = context.read<AdminService>();
    const tabs = [('todas', 'Todas'), ('hoy', 'Hoy'), ('manana', 'Mañana'), ('semana', 'Semana')];

    return Scaffold(
      appBar: AppBar(
        leading: const MenuButton(),
        title: const Text('Reservas'),
        actions: const [ServerConfigButton()],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (final t in tabs)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                  label: Text(t.$2),
                  selected: _tab == t.$1,
                  onSelected: (_) {
                    setState(() => _tab = t.$1);
                    _lista.reload();
                  },
                ),
              ),
          ]),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(onPressed: _form, icon: const Icon(Icons.add), label: const Text('Nueva reserva')),
      body: PaginatedList<Reserva>(
        controller: _lista,
        emptyIcon: Icons.event_seat,
        emptyText: 'No hay reservas para este filtro.',
        onPageLoaded: (p) {
          final r = (p.extra['resumen'] as Map?)?.cast<String, dynamic>() ?? {};
          if (mounted) setState(() => _resumen = r);
        },
        header: _resumen.isEmpty
            ? null
            : SizedBox(
                height: 92,
                child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.all(4), children: [
                  for (final (k, label, icon, color) in [
                    ('hoy', 'Hoy', Icons.today, Colors.blue),
                    ('manana', 'Mañana', Icons.event, Colors.indigo),
                    ('confirmadas_hoy', 'Confirmadas hoy', Icons.check_circle_outline, Colors.teal),
                    ('pendientes_hoy', 'Pendientes hoy', Icons.hourglass_top, Colors.orange),
                    ('canceladas_hoy', 'Canceladas hoy', Icons.cancel_outlined, Colors.red),
                  ])
                    SizedBox(width: 170, child: MetricCard(titulo: label, valor: '${_resumen[k] ?? 0}', icono: icon, color: color)),
                ]),
              ),
        fetch: (page) => service.reservas(page: page, tab: _tab),
        itemBuilder: (ctx, r) => Card(
          child: ListTile(
            leading: CircleAvatar(child: Text('${r.mesa?.numero ?? '-'}')),
            title: Text('${r.clienteNombre ?? 'Sin cliente'} · ${r.personas} pers.'),
            subtitle: Text('${r.fecha} ${r.hora}${r.clienteTelefono != null ? '\n${r.clienteTelefono}' : ''}'),
            isThreeLine: r.clienteTelefono != null,
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              EstadoChip(r.estado),
              PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == 'editar') return _form(r);
                  if (await confirmar(context, 'Eliminar reserva', '¿Eliminar la reserva de ${r.clienteNombre ?? 'este cliente'}?', accion: 'Eliminar', peligro: true) && context.mounted) {
                    if (await ejecutar(context, () => service.eliminarReserva(r.id))) _lista.reload();
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'editar', child: Text('Editar')),
                  PopupMenuItem(value: 'eliminar', child: Text('Eliminar')),
                ],
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class ReservaAdminForm extends StatefulWidget {
  const ReservaAdminForm({super.key, this.reserva});
  final Reserva? reserva;

  @override
  State<ReservaAdminForm> createState() => _ReservaAdminFormState();
}

class _ReservaAdminFormState extends State<ReservaAdminForm> {
  final _form = GlobalKey<FormState>();
  List<Mesa> _mesas = [];
  List<Opcion> _estados = [];
  List<User> _clientes = [];
  int? _clienteId, _mesaId, _estadoId;
  late DateTime _fecha;
  TimeOfDay _hora = const TimeOfDay(hour: 19, minute: 0);
  int _personas = 2;
  final _obs = TextEditingController();
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    final r = widget.reserva;
    _fecha = DateTime.tryParse(r?.fecha ?? '') ?? DateTime.now();
    if (r != null) {
      _clienteId = r.clienteId;
      _mesaId = r.mesaId;
      _estadoId = r.estadoReservaId;
      _personas = r.personas;
      _obs.text = r.observaciones ?? '';
      final h = r.hora.split(':');
      if (h.length >= 2) _hora = TimeOfDay(hour: int.parse(h[0]), minute: int.parse(h[1]));
    }
    _cargar();
  }

  Future<void> _cargar() async {
    final cs = context.read<ClienteService>();
    final as = context.read<AdminService>();
    try {
      final res = await Future.wait([cs.mesas(), cs.catalogos(), as.usuarios(roleId: 3)]);
      if (!mounted) return;
      setState(() {
        _mesas = res[0] as List<Mesa>;
        _estados = (res[1] as Catalogos).estadosReserva;
        _clientes = (res[2] as dynamic).items as List<User>;
        _estadoId ??= _estados.isNotEmpty ? _estados.first.id : null;
      });
    } catch (e) {
      if (mounted) mostrarMensaje(context, mensajeDeError(e), error: true);
    }
  }

  String _dos(int n) => n.toString().padLeft(2, '0');

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _guardando = true);
    final ok = await ejecutar(
      context,
      () => context.read<AdminService>().guardarReserva(widget.reserva?.id, {
        'cliente_id': _clienteId,
        'mesa_id': _mesaId,
        'fecha_reserva': '${_fecha.year}-${_dos(_fecha.month)}-${_dos(_fecha.day)}',
        'hora_reserva': '${_dos(_hora.hour)}:${_dos(_hora.minute)}',
        'cantidad_personas': _personas,
        'observaciones': _obs.text.trim(),
        'estado_reserva_id': _estadoId,
      }),
    );
    if (mounted) setState(() => _guardando = false);
    if (ok && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final clientesConPerfil = _clientes.where((u) => u.clienteId != null).toList();
    return Scaffold(
      appBar: AppBar(title: Text(widget.reserva == null ? 'Nueva reserva' : 'Editar reserva')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          DropdownButtonFormField<int?>(
            initialValue: clientesConPerfil.any((u) => u.clienteId == _clienteId) ? _clienteId : null,
            decoration: const InputDecoration(labelText: 'Cliente (opcional)'),
            items: [
              const DropdownMenuItem<int?>(value: null, child: Text('Sin cliente registrado')),
              ...clientesConPerfil.map((u) => DropdownMenuItem<int?>(value: u.clienteId, child: Text(u.nombreCompleto))),
            ],
            onChanged: (v) => setState(() => _clienteId = v),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            initialValue: _mesas.any((m) => m.id == _mesaId) ? _mesaId : null,
            decoration: const InputDecoration(labelText: 'Mesa'),
            items: _mesas.map((m) => DropdownMenuItem(value: m.id, child: Text('${m.etiqueta} (${m.estado ?? ''})'))).toList(),
            onChanged: (v) => setState(() => _mesaId = v),
            validator: (v) => v == null ? 'Selecciona una mesa' : null,
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.calendar_today),
                label: Text('${_dos(_fecha.day)}/${_dos(_fecha.month)}/${_fecha.year}'),
                onPressed: () async {
                  final f = await showDatePicker(context: context, initialDate: _fecha, firstDate: DateTime(2024), lastDate: DateTime.now().add(const Duration(days: 365)));
                  if (f != null) setState(() => _fecha = f);
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.schedule),
                label: Text(_hora.format(context)),
                onPressed: () async {
                  final h = await showTimePicker(context: context, initialTime: _hora);
                  if (h != null) setState(() => _hora = h);
                },
              ),
            ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            const Expanded(child: Text('Personas')),
            IconButton(onPressed: _personas > 1 ? () => setState(() => _personas--) : null, icon: const Icon(Icons.remove_circle_outline)),
            Text('$_personas', style: Theme.of(context).textTheme.titleLarge),
            IconButton(onPressed: _personas < 20 ? () => setState(() => _personas++) : null, icon: const Icon(Icons.add_circle_outline)),
          ]),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            initialValue: _estados.any((e) => e.id == _estadoId) ? _estadoId : null,
            decoration: const InputDecoration(labelText: 'Estado'),
            items: _estados.map((e) => DropdownMenuItem(value: e.id, child: Text(e.nombre))).toList(),
            onChanged: (v) => setState(() => _estadoId = v),
            validator: (v) => v == null ? 'Selecciona un estado' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(controller: _obs, maxLines: 2, decoration: const InputDecoration(labelText: 'Observaciones')),
          const SizedBox(height: 20),
          FilledButton(onPressed: _guardando ? null : _guardar, child: const Text('Guardar')),
        ]),
      ),
    );
  }
}
