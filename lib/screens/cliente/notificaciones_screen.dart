import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../models/otros.dart';
import '../../services/cliente_service.dart';
import '../../widgets/estado_conexion.dart';
import '../../widgets/paginated_list.dart';
import '../../services/admin_service.dart';
import '../../state/auth_provider.dart';
import '../../widgets/ui.dart';
import '../admin/admin_home_screen.dart';
import '../comun/pedido_detalle.dart';

class NotificacionesScreen extends StatefulWidget {
  const NotificacionesScreen({super.key, this.onCambio});
  final VoidCallback? onCambio;

  @override
  State<NotificacionesScreen> createState() => _NotificacionesScreenState();
}

class _NotificacionesScreenState extends State<NotificacionesScreen> {
  final _lista = PaginatedListController();
  String? _filtro;

  IconData _icono(String tipo) => switch (tipo) {
        'domicilio' => Icons.delivery_dining,
        'reserva' => Icons.event_seat,
        'inventario' || 'stock' => Icons.inventory_2,
        _ => Icons.receipt_long,
      };

  bool _abrePedido(Notificacion n) => n.referenciaId != null && (n.tipo == 'pedido' || n.tipo == 'domicilio');

  void _cambio() {
    _lista.reload();
    widget.onCambio?.call();
  }

  @override
  Widget build(BuildContext context) {
    final service = context.read<ClienteService>();

    return Scaffold(
      appBar: AppBar(
        leading: MenuButton.si(context),
        title: const Text('Notificaciones'),
        actions: [
          const ServerConfigButton(),
          IconButton(
            tooltip: 'Marcar todas como leídas',
            icon: const Icon(Icons.done_all),
            onPressed: () async {
              if (await ejecutar(context, () async {
                await service.marcarTodasLeidas();
                return null;
              })) {
                _cambio();
              }
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (final (label, valor) in [('Todas', null), ('No leídas', 'no_leidas'), ('Leídas', 'leidas')])
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                  label: Text(label),
                  selected: _filtro == valor,
                  onSelected: (_) {
                    setState(() => _filtro = valor);
                    _lista.reload();
                  },
                ),
              ),
          ]),
        ),
      ),
      body: PaginatedList<Notificacion>(
        controller: _lista,
        emptyIcon: Icons.notifications_none,
        emptyText: 'No tienes notificaciones.',
        fetch: (page) => service.notificaciones(page: page, filtro: _filtro),
        itemBuilder: (ctx, n) => Dismissible(
          key: ValueKey(n.id),
          direction: DismissDirection.endToStart,
          background: Container(color: Colors.red, alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 24), child: const Icon(Icons.delete, color: Colors.white)),
          onDismissed: (_) async {
            await ejecutar(context, () async {
              await service.eliminarNotificacion(n.id);
              return 'Notificación eliminada.';
            });
            _cambio();
          },
          child: Card(
            color: n.leida ? null : Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.35),
            child: ListTile(
              leading: Icon(_icono(n.tipo)),
              title: Text(n.titulo, style: TextStyle(fontWeight: n.leida ? FontWeight.normal : FontWeight.bold)),
              subtitle: Text('${n.mensaje}\n${fechaHora(n.createdAt)}'),
              isThreeLine: true,
              trailing: _abrePedido(n) ? const Icon(Icons.chevron_right) : null,
              onTap: () async {
                if (!n.leida) {
                  try {
                    await service.marcarLeida(n.id);
                    _cambio();
                  } catch (e) {
                    if (context.mounted) mostrarMensaje(context, mensajeDeError(e), error: true);
                    return;
                  }
                }
                if (_abrePedido(n) && context.mounted) {
                  final esPersonal = context.read<AuthProvider>().user?.isStaff ?? false;
                  final admin = context.read<AdminService>();
                  mostrarDetallePedido(
                    context,
                    () => esPersonal ? admin.pedido('pedidos', n.referenciaId!) : service.pedido(n.referenciaId!),
                  );
                }
              },
            ),
          ),
        ),
      ),
    );
  }
}
