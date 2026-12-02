import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/config.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/otros.dart';
import '../../models/pedido.dart';
import '../../services/admin_service.dart';
import '../../services/cliente_service.dart';
import '../../widgets/estado_conexion.dart';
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
  final _busqueda = TextEditingController();

  String _estado = 'todos';
  String _search = '';
  Map<String, dynamic> _resumen = {};
  List<Opcion> _estados = [];
  late final ApiClient _api = context.read<ApiClient>();
  late final AppConfig _config = context.read<AppConfig>();
  bool _estabaEnLinea = true;

  bool get _esDomicilio => widget.modulo == 'domicilios';

  @override
  void initState() {
    super.initState();
    _estabaEnLinea = _api.enLinea.value;
    _api.enLinea.addListener(_onLineaCambio);
    _config.baseUrlNotifier.addListener(_cargarCatalogos);
    _cargarCatalogos();
  }

  void _onLineaCambio() {
    final enLinea = _api.enLinea.value;
    if (enLinea && !_estabaEnLinea && _estados.isEmpty) {
      _cargarCatalogos();
    }
    _estabaEnLinea = enLinea;
  }

  void _cargarCatalogos() {
    context.read<ClienteService>().catalogos().then((catalogos) {
      if (mounted) {
        setState(() => _estados = catalogos.estadosPedido);
      }
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _api.enLinea.removeListener(_onLineaCambio);
    _config.baseUrlNotifier.removeListener(_cargarCatalogos);
    _busqueda.dispose();
    super.dispose();
  }

  Future<void> _abrirDetalle(Pedido p) {
    final service = context.read<AdminService>();

    return mostrarDetallePedido(
      context,
      () => service.pedido(widget.modulo, p.id),
      acciones: (ctx, pedido) => [
        if (!pedido.cancelado) ...[
          Text(
            'Cambiar estado',
            style: Theme.of(ctx).textTheme.titleSmall,
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _estados
                .where((e) => !e.nombre.toLowerCase().contains('cancel'))
                .map(
                  (e) => ChoiceChip(
                    label: Text(e.nombre),
                    selected: e.id == pedido.estadoPedidoId,
                    onSelected: e.id == pedido.estadoPedidoId
                        ? null
                        : (_) async {
                            if (await ejecutar(
                                  ctx,
                                  () => service.cambiarEstadoPedido(
                                    widget.modulo,
                                    pedido.id,
                                    e.id,
                                  ),
                                ) &&
                                ctx.mounted) {
                              Navigator.pop(ctx);
                              _lista.reload();
                            }
                          },
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFE17D78),
              side: const BorderSide(color: Color(0x66E17D78)),
            ),
            icon: const Icon(Icons.cancel_outlined),
            label: Text(
              _esDomicilio ? 'Cancelar domicilio' : 'Cancelar pedido',
            ),
            onPressed: () async {
              if (!await confirmar(
                ctx,
                'Cancelar ${pedido.codigo}',
                'El stock de los productos se reintegrará al inventario.',
                accion: 'Cancelar pedido',
                peligro: true,
              )) {
                return;
              }

              if (!ctx.mounted) return;

              if (await ejecutar(
                    ctx,
                    () => service.cancelarPedido(widget.modulo, pedido.id),
                  ) &&
                  ctx.mounted) {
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

    const filtros = [
      ('todos', 'Todos'),
      ('pendiente', 'Pendientes'),
      ('en_preparacion', 'En preparación'),
      ('listo', 'Listos'),
      ('entregado', 'Entregados'),
      ('cancelado', 'Cancelados'),
    ];

    return Scaffold(
      appBar: AppBar(
        leading: const MenuButton(),
        title: Text(_esDomicilio ? 'Domicilios' : 'Pedidos'),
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
                      hintText: 'Buscar por código, cliente o teléfono',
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
                            selected: _estado == f.$1,
                            onSelected: (_) {
                              setState(() => _estado = f.$1);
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
      floatingActionButton: _esDomicilio
          ? FloatingActionButton.extended(
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nuevo domicilio'),
              onPressed: () async {
                final ok = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const DomicilioFormScreen(),
                  ),
                );
                if (ok == true) _lista.reload();
              },
            )
          : null,
      body: PaginatedList<Pedido>(
        controller: _lista,
        emptyIcon: _esDomicilio
            ? Icons.delivery_dining_rounded
            : Icons.receipt_long_rounded,
        emptyText:
            'No hay ${_esDomicilio ? 'domicilios' : 'pedidos'} con este filtro.',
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
                      'Hoy',
                      '${_resumen['hoy'] ?? 0}',
                      Icons.today_rounded,
                      const Color(0xFF83A9D5),
                    ),
                    _metricBox(
                      'Pendientes',
                      '${_resumen['pendientes'] ?? 0}',
                      Icons.hourglass_top_rounded,
                      const Color(0xFFE7A84B),
                    ),
                    _metricBox(
                      'En preparación',
                      '${_resumen['en_preparacion'] ?? 0}',
                      Icons.soup_kitchen_rounded,
                      const Color(0xFFB79ACF),
                      width: 190,
                    ),
                    _metricBox(
                      'Listos',
                      '${_resumen['listos'] ?? 0}',
                      Icons.check_circle_outline_rounded,
                      const Color(0xFF65B9A3),
                    ),
                    _metricBox(
                      'Entregados',
                      '${_resumen['entregados'] ?? 0}',
                      Icons.done_all_rounded,
                      const Color(0xFF78B985),
                    ),
                    _metricBox(
                      'Cancelados',
                      '${_resumen['cancelados'] ?? 0}',
                      Icons.cancel_outlined,
                      const Color(0xFFE17D78),
                    ),
                  ],
                ),
              ),
        fetch: (page) => service.pedidos(
          widget.modulo,
          page: page,
          estado: _estado,
          search: _search,
        ),
        itemBuilder: (ctx, p) => Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _abrirDetalle(p),
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FotoProducto(
                        url: p.detalles.isNotEmpty
                            ? p.detalles.first.imagenUrl
                            : null,
                        width: 62,
                        height: 66,
                        radius: 13,
                        icono: Icons.receipt_long_rounded,
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.codigo,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                                    color: RetroColors.goldLight,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              p.clienteNombre ?? 'Cliente',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              p.direccion ??
                                  p.observaciones ??
                                  p.tipo ??
                                  'Pedido en restaurante',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                                    color: Theme.of(ctx)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.56),
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 7),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: Theme.of(ctx)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.38),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Divider(
                    height: 1,
                    color: RetroColors.gold.withValues(alpha: 0.12),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.createdAt != null
                                  ? fechaHora(p.createdAt)
                                  : 'Fecha no disponible',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                                    color: Theme.of(ctx)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.54),
                                  ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '${p.detalles.length} ${p.detalles.length == 1 ? 'producto' : 'productos'}',
                              style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          EstadoChip(p.estado),
                          const SizedBox(height: 6),
                          Text(
                            dinero(p.total),
                            style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                                  color: RetroColors.goldLight,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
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
