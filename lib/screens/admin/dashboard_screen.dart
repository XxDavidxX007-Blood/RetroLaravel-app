import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/config.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../services/admin_service.dart';
import '../../services/realtime_service.dart';
import '../../widgets/estado_conexion.dart';
import '../../widgets/ui.dart';
import 'admin_home_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? _m;
  String? _error;
  StreamSubscription? _sync;
  late final ApiClient _api = context.read<ApiClient>();
  late final AppConfig _config = context.read<AppConfig>();
  bool _estabaEnLinea = true;

  @override
  void initState() {
    super.initState();
    _estabaEnLinea = _api.enLinea.value;
    _api.enLinea.addListener(_onLineaCambio);
    _config.baseUrlNotifier.addListener(_cargar);
    _cargar();
    _sync = context.read<RealtimeService>().events.listen((_) => _cargar());
  }

  void _onLineaCambio() {
    final enLinea = _api.enLinea.value;
    if (enLinea && !_estabaEnLinea && (_error != null || _m == null)) {
      _cargar();
    }
    _estabaEnLinea = enLinea;
  }

  @override
  void dispose() {
    _api.enLinea.removeListener(_onLineaCambio);
    _config.baseUrlNotifier.removeListener(_cargar);
    _sync?.cancel();
    super.dispose();
  }

  Future<void> _cargar() async {
    try {
      final m = await context.read<AdminService>().metricas();
      if (mounted) {
        setState(() {
          _m = m;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = mensajeDeError(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const MenuButton(),
        title: const Text('Dashboard'),
        actions: [
          const ServerConfigButton(),
          IconButton(
            tooltip: 'Actualizar información',
            onPressed: _cargar,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _cargar,
        child: _m == null
            ? _estadoInicial()
            : _contenido(_m!),
      ),
    );
  }

  Widget _estadoInicial() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: 380,
          child: _error != null
              ? ErrorView(
                  mensaje: _error!,
                  onRetry: _cargar,
                )
              : const Center(
                  child: CircularProgressIndicator(),
                ),
        ),
      ],
    );
  }

  Widget _contenido(Map<String, dynamic> m) {
    final stock =
        (m['estado_stock'] as Map?)?.cast<String, dynamic>() ??
            <String, dynamic>{};

    final categorias =
        (m['valor_por_categoria'] as List?)?.cast<Map>() ??
            <Map>[];

    final maxValor = categorias.fold<double>(
      1,
      (maximo, categoria) {
        final valor = toDouble(categoria['valor']);
        return valor > maximo ? valor : maximo;
      },
    );

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
      children: [
        Text(
          'RESUMEN DEL NEGOCIO',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: RetroColors.goldLight,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.8,
              ),
        ),
        const SizedBox(height: 7),
        Text(
          'Tu operación, de un vistazo',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 5),
        Text(
          'Indicadores generales de tu restaurante.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.58),
              ),
        ),
        const SizedBox(height: 20),

        _ventasDestacadas(m['ventas_hoy']),

        const SizedBox(height: 25),
        _tituloSeccion('Actividad de hoy'),
        const SizedBox(height: 12),

        LayoutBuilder(
          builder: (context, constraints) {
            final ancho = constraints.maxWidth;
            final columnas = ancho >= 720 ? 3 : 2;
            final proporcion = ancho < 370 ? 1.22 : 1.48;

            return GridView.count(
              crossAxisCount: columnas,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 11,
              mainAxisSpacing: 11,
              childAspectRatio: proporcion,
              children: [
                MetricCard(
                  titulo: 'Pedidos de hoy',
                  valor: '${m['pedidos_hoy'] ?? 0}',
                  icono: Icons.receipt_long_rounded,
                  color: const Color(0xFF83A9D5),
                ),
                MetricCard(
                  titulo: 'Reservas de hoy',
                  valor: '${m['reservas_hoy'] ?? 0}',
                  icono: Icons.event_seat_rounded,
                  color: const Color(0xFFB79ACF),
                ),
                MetricCard(
                  titulo: 'Productos activos',
                  valor: '${m['total_productos'] ?? 0}',
                  icono: Icons.restaurant_menu_rounded,
                  color: RetroColors.goldLight,
                ),
                MetricCard(
                  titulo: 'Valor del inventario',
                  valor: dinero(toDouble(m['valor_total_inventario'])),
                  icono: Icons.inventory_2_rounded,
                  color: const Color(0xFF79B9A5),
                ),
                MetricCard(
                  titulo: 'Usuarios registrados',
                  valor: '${m['usuarios_registrados'] ?? 0}',
                  icono: Icons.people_alt_rounded,
                  color: const Color(0xFFD19B91),
                ),
              ],
            );
          },
        ),

        const SizedBox(height: 26),
        _tituloSeccion('Estado del inventario'),
        const SizedBox(height: 12),
        _panel(
          child: Row(
            children: [
              Expanded(
                child: _stockItem(
                  'En stock',
                  stock['en_stock'] ?? 0,
                  const Color(0xFF78B985),
                ),
              ),
              _separadorVertical(),
              Expanded(
                child: _stockItem(
                  'Stock bajo',
                  stock['stock_bajo'] ?? 0,
                  const Color(0xFFE7A84B),
                ),
              ),
              _separadorVertical(),
              Expanded(
                child: _stockItem(
                  'Sin stock',
                  stock['sin_stock'] ?? 0,
                  const Color(0xFFE17D78),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 25),
        _tituloSeccion('Valor por categoría'),
        const SizedBox(height: 12),
        _panel(
          child: categorias.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: Center(
                    child: Text(
                      'Todavía no hay datos para mostrar.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.58),
                          ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < categorias.length; i++) ...[
                      _categoriaItem(categorias[i], maxValor),
                      if (i != categorias.length - 1)
                        const SizedBox(height: 19),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _ventasDestacadas(dynamic valor) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF302719),
            Color(0xFF1B1812),
            Color(0xFF151515),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(23),
        border: Border.all(
          color: RetroColors.gold.withValues(alpha: 0.34),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.20),
            blurRadius: 20,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: RetroColors.goldLight,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'VENTAS DE HOY',
                      style: TextStyle(
                        color: RetroColors.goldLight,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.6,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    dinero(toDouble(valor)),
                    maxLines: 1,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.8,
                        ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Total registrado durante el día',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.62),
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: RetroColors.gold.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(
                color: RetroColors.gold.withValues(alpha: 0.23),
              ),
            ),
            child: const Icon(
              Icons.trending_up_rounded,
              color: RetroColors.goldLight,
              size: 27,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tituloSeccion(String titulo) {
    return Text(
      titulo,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
    );
  }

  Widget _panel({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: RetroColors.gold.withValues(alpha: 0.14),
        ),
      ),
      child: child,
    );
  }

  Widget _stockItem(String label, dynamic valor, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$valor',
          maxLines: 1,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 10,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.62),
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }

  Widget _separadorVertical() {
    return Container(
      width: 1,
      height: 48,
      margin: const EdgeInsets.symmetric(horizontal: 7),
      color: RetroColors.gold.withValues(alpha: 0.16),
    );
  }

  Widget _categoriaItem(Map categoria, double maxValor) {
    final valor = toDouble(categoria['valor']);
    final progreso = (valor / maxValor).clamp(0.0, 1.0).toDouble();
    final nombre = '${categoria['categoria'] ?? 'Sin categoría'}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                nombre,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              dinero(valor),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: RetroColors.goldLight,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: LinearProgressIndicator(
            value: progreso,
            minHeight: 7,
            backgroundColor: RetroColors.gold.withValues(alpha: 0.10),
            valueColor: const AlwaysStoppedAnimation<Color>(
              RetroColors.gold,
            ),
          ),
        ),
      ],
    );
  }
}
