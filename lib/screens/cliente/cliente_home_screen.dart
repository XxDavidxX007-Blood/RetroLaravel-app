import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/config.dart';
import '../../services/cliente_service.dart';
import '../../services/realtime_service.dart';
import '../../widgets/paginated_list.dart';
import 'catalogo_screen.dart';
import 'mis_pedidos_screen.dart';
import 'mis_reservas_screen.dart';
import 'notificaciones_screen.dart';
import 'perfil_screen.dart';

class ClienteHomeScreen extends StatefulWidget {
  const ClienteHomeScreen({super.key});

  @override
  State<ClienteHomeScreen> createState() => _ClienteHomeScreenState();
}

class _ClienteHomeScreenState extends State<ClienteHomeScreen> {
  int _tab = 0;
  int _noLeidas = 0;
  StreamSubscription? _sync;
  late final ApiClient _api = context.read<ApiClient>();
  late final AppConfig _config = context.read<AppConfig>();
  bool _estabaEnLinea = true;

  @override
  void initState() {
    super.initState();
    _estabaEnLinea = _api.enLinea.value;
    _api.enLinea.addListener(_onConexionCambio);
    _config.baseUrlNotifier.addListener(_contarNoLeidas);
    _contarNoLeidas();
    _sync = context.read<RealtimeService>().events.listen((_) => _contarNoLeidas());
  }

  void _onConexionCambio() {
    final enLinea = _api.enLinea.value;
    if (enLinea && !_estabaEnLinea) _contarNoLeidas();
    _estabaEnLinea = enLinea;
  }

  @override
  void dispose() {
    _api.enLinea.removeListener(_onConexionCambio);
    _config.baseUrlNotifier.removeListener(_contarNoLeidas);
    _sync?.cancel();
    super.dispose();
  }

  Future<void> _contarNoLeidas() async {
    try {
      final n = await context.read<ClienteService>().noLeidas();
      if (mounted) setState(() => _noLeidas = n);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final paginas = [
      VisibilidadTab(
        activa: _tab == 0,
        child: CatalogoScreen(onPedidoCreado: () => setState(() => _tab = 1)),
      ),
      VisibilidadTab(
        activa: _tab == 1,
        child: const MisPedidosScreen(),
      ),
      VisibilidadTab(
        activa: _tab == 2,
        child: const MisReservasScreen(),
      ),
      VisibilidadTab(
        activa: _tab == 3,
        child: NotificacionesScreen(onCambio: _contarNoLeidas),
      ),
      VisibilidadTab(
        activa: _tab == 4,
        child: const PerfilScreen(),
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _tab, children: paginas),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.restaurant_menu_outlined), selectedIcon: Icon(Icons.restaurant_menu), label: 'Menú'),
          const NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Pedidos'),
          const NavigationDestination(icon: Icon(Icons.event_seat_outlined), selectedIcon: Icon(Icons.event_seat), label: 'Reservas'),
          NavigationDestination(
            icon: Badge(isLabelVisible: _noLeidas > 0, label: Text('$_noLeidas'), child: const Icon(Icons.notifications_outlined)),
            selectedIcon: const Icon(Icons.notifications),
            label: 'Avisos',
          ),
          const NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Perfil'),
        ],
      ),
    );
  }
}
