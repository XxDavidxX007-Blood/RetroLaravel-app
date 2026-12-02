import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../models/pedido.dart';
import '../../services/cliente_service.dart';
import '../../widgets/paginated_list.dart';
import '../../widgets/brand.dart';
import '../../widgets/estado_conexion.dart';
import '../../widgets/ui.dart';
import '../comun/pedido_detalle.dart';

/// "Mis pedidos" (mesa y para llevar) y "Domicilios" del cliente.
class MisPedidosScreen extends StatelessWidget {
  const MisPedidosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mis pedidos'),
          actions: const [ServerConfigButton()],
          bottom: const TabBar(tabs: [
            Tab(icon: Icon(Icons.table_restaurant), text: 'Restaurante'),
            Tab(icon: Icon(Icons.delivery_dining), text: 'Domicilios'),
          ]),
        ),
        body: const TabBarView(children: [_ListaPedidos(tipo: 'local'), _ListaPedidos(tipo: 'domicilio')]),
      ),
    );
  }
}

class _ListaPedidos extends StatefulWidget {
  const _ListaPedidos({required this.tipo});
  final String tipo;

  @override
  State<_ListaPedidos> createState() => _ListaPedidosState();
}

class _ListaPedidosState extends State<_ListaPedidos> with AutomaticKeepAliveClientMixin {
  final _lista = PaginatedListController();

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final service = context.read<ClienteService>();

    return PaginatedList<Pedido>(
      controller: _lista,
      emptyIcon: widget.tipo == 'domicilio' ? Icons.delivery_dining : Icons.receipt_long,
      emptyText: widget.tipo == 'domicilio' ? 'Aún no has pedido a domicilio.' : 'Aún no tienes pedidos en el restaurante.',
      fetch: (page) => service.misPedidos(page: page, tipo: widget.tipo),
      itemBuilder: (ctx, p) => Card(
        child: ListTile(
          onTap: () => mostrarDetallePedido(
            context,
            () => service.pedido(p.id),
            acciones: (ctx, pedido) => [
              if (pedido.pendiente)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                  icon: const Icon(Icons.cancel_outlined),
                  label: const Text('Cancelar pedido'),
                  onPressed: () async {
                    if (!await confirmar(ctx, 'Cancelar pedido', '¿Seguro que quieres cancelar ${pedido.codigo}?', accion: 'Sí, cancelar', peligro: true)) return;
                    if (!ctx.mounted) return;
                    final ok = await ejecutar(ctx, () => service.cancelarPedido(pedido.id));
                    if (ok && ctx.mounted) {
                      Navigator.pop(ctx);
                      _lista.reload();
                    }
                  },
                ),
            ],
          ),
          leading: FotoProducto(url: p.detalles.isNotEmpty ? p.detalles.first.imagenUrl : null, width: 52, height: 52, radius: 12, icono: Icons.receipt_long),
          title: Text(p.codigo, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text('${p.tipo ?? ''} · ${fechaHora(p.createdAt)}\n${p.detalles.length} producto(s)'),
          isThreeLine: true,
          trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
            EstadoChip(p.estado),
            const SizedBox(height: 4),
            Text(dinero(p.total), style: const TextStyle(fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }
}
