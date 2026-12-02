import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../models/otros.dart';
import '../../models/pedido.dart';
import '../../services/admin_service.dart';
import '../../services/cliente_service.dart';
import '../../widgets/paginated_list.dart';
import '../../widgets/brand.dart';
import '../../widgets/ui.dart';
import '../comun/pedido_detalle.dart';
import 'admin_home_screen.dart';
import 'domicilio_form_screen.dart';

/// Gestión de pedidos (mesa / para llevar) o domicilios según [modulo].
class PedidosAdminScreen extends StatefulWidget {
  const PedidosAdminScreen({super.key, required this.modulo});
  final String modulo; // 'pedidos' | 'domicilios'

  @override
  State<PedidosAdminScreen> createState() => _PedidosAdminScreenState();
}

class _PedidosAdminScreenState extends State<PedidosAdminScreen> {
  final _lista = PaginatedListController();
  String _estado = 'todos';
  String _search = '';
  Map<String, dynamic> _resumen = {};
  List<Opcion> _estados = [];

  bool get _esDomicilio => widget.modulo == 'domicilios';

  @override
  void initState() {
    super.initState();
    context.read<ClienteService>().catalogos().then((c) {
      if (mounted) setState(() => _estados = c.estadosPedido);
    }).catchError((_) {});
  }

  Future<void> _abrirDetalle(Pedido p) {
    final service = context.read<AdminService>();
    return mostrarDetallePedido(
      context,
      () => service.pedido(widget.modulo, p.id),
      acciones: (ctx, pedido) => [
        if (!pedido.cancelado) ...[
          Text('Cambiar estado', style: Theme.of(ctx).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _estados
                .where((e) => !e.nombre.toLowerCase().contains('cancel'))
                .map((e) => ChoiceChip(
                      label: Text(e.nombre),
                      selected: e.id == pedido.estadoPedidoId,
                      onSelected: e.id == pedido.estadoPedidoId
                          ? null
                          : (_) async {
                              if (await ejecutar(ctx, () => service.cambiarEstadoPedido(widget.modulo, pedido.id, e.id)) && ctx.mounted) {
                                Navigator.pop(ctx);
                                _lista.reload();
                              }
                            },
                    ))
                .toList(),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
            icon: const Icon(Icons.cancel_outlined),
            label: Text(_esDomicilio ? 'Cancelar domicilio' : 'Cancelar pedido'),
            onPressed: () async {
              if (!await confirmar(ctx, 'Cancelar ${pedido.codigo}', 'El stock de los productos se reintegrará al inventario.', accion: 'Cancelar pedido', peligro: true)) return;
              if (!ctx.mounted) return;
              if (await ejecutar(ctx, () => service.cancelarPedido(widget.modulo, pedido.id)) && ctx.mounted) {
                Navigator.pop(ctx);
                _lista.reload();
              }
            },
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = context.read<AdminService>();
    const filtros = [('todos', 'Todos'), ('pendiente', 'Pendientes'), ('en_preparacion', 'En preparación'), ('listo', 'Listos'), ('entregado', 'Entregados'), ('cancelado', 'Cancelados')];

    return Scaffold(
      appBar: AppBar(
        leading: const MenuButton(),
        title: Text(_esDomicilio ? 'Domicilios' : 'Pedidos'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(104),
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: TextField(
                decoration: const InputDecoration(hintText: 'Buscar por #, cliente o teléfono', prefixIcon: Icon(Icons.search), isDense: true),
                onSubmitted: (v) {
                  _search = v.trim();
                  _lista.reload();
                },
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: filtros
                    .map((f) => Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: ChoiceChip(
                            label: Text(f.$2),
                            selected: _estado == f.$1,
                            onSelected: (_) {
                              setState(() => _estado = f.$1);
                              _lista.reload();
                            },
                          ),
                        ))
                    .toList(),
              ),
            ),
          ]),
        ),
      ),
      floatingActionButton: _esDomicilio
          ? FloatingActionButton.extended(
              icon: const Icon(Icons.add),
              label: const Text('Nuevo domicilio'),
              onPressed: () async {
                final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const DomicilioFormScreen()));
                if (ok == true) _lista.reload();
              },
            )
          : null,
      body: PaginatedList<Pedido>(
        controller: _lista,
        emptyIcon: _esDomicilio ? Icons.delivery_dining : Icons.receipt_long,
        emptyText: 'No hay ${_esDomicilio ? 'domicilios' : 'pedidos'} con este filtro.',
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
                    ('pendientes', 'Pendientes', Icons.hourglass_top, Colors.orange),
                    ('en_preparacion', 'En preparación', Icons.soup_kitchen, Colors.indigo),
                    ('listos', 'Listos', Icons.check_circle_outline, Colors.teal),
                    ('entregados', 'Entregados', Icons.done_all, Colors.green),
                    ('cancelados', 'Cancelados', Icons.cancel_outlined, Colors.red),
                  ])
                    SizedBox(width: 170, child: MetricCard(titulo: label, valor: '${_resumen[k] ?? 0}', icono: icon, color: color)),
                ]),
              ),
        fetch: (page) => service.pedidos(widget.modulo, page: page, estado: _estado, search: _search),
        itemBuilder: (ctx, p) => Card(
          child: ListTile(
            onTap: () => _abrirDetalle(p),
            leading: FotoProducto(url: p.detalles.isNotEmpty ? p.detalles.first.imagenUrl : null, width: 52, height: 52, radius: 12, icono: Icons.receipt_long),
            title: Text('${p.codigo} · ${p.clienteNombre ?? 'Cliente'}', style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('${p.direccion ?? p.observaciones ?? p.tipo ?? ''}\n${fechaHora(p.createdAt)}', maxLines: 2, overflow: TextOverflow.ellipsis),
            isThreeLine: true,
            trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
              EstadoChip(p.estado),
              const SizedBox(height: 4),
              Text(dinero(p.total), style: const TextStyle(fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      ),
    );
  }
}
