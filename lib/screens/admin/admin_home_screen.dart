import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../services/cliente_service.dart';
import '../../services/realtime_service.dart';
import '../../state/auth_provider.dart';
import '../../widgets/brand.dart';
import '../cliente/notificaciones_screen.dart';
import '../cliente/perfil_screen.dart';
import 'dashboard_screen.dart';
import 'inventario_screen.dart';
import 'menu_admin_screen.dart';
import 'pedidos_admin_screen.dart';
import 'reportes_screen.dart';
import 'reservas_admin_screen.dart';
import 'usuarios_screen.dart';

class _Modulo {
  const _Modulo(this.titulo, this.icono, this.builder, {this.soloAdmin = false});
  final String titulo;
  final IconData icono;
  final Widget Function() builder;
  final bool soloAdmin;
}

/// Panel del personal (Administrador y Empleado) con menú lateral.
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _actual = 0;
  int _noLeidas = 0;
  StreamSubscription? _sync;

  @override
  void initState() {
    super.initState();
    _contar();
    _sync = context.read<RealtimeService>().events.listen((e) {
      _contar();
      // Aviso inmediato al personal cuando entra un pedido nuevo.
      if (e.tipo == 'pedido' && e.data['accion'] == 'creado' && mounted) {
        final esDomicilio = e.data['tipo_pedido_id'] == 2;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 6),
            content: Row(children: [
              Icon(esDomicilio ? Icons.delivery_dining : Icons.receipt_long, color: Colors.amber),
              const SizedBox(width: 10),
              Expanded(child: Text(esDomicilio ? '¡Nuevo domicilio #${e.data['pedido_id']}!' : '¡Nuevo pedido #${e.data['pedido_id']}!')),
            ]),
            action: SnackBarAction(label: 'Ver', onPressed: () => _irA(esDomicilio ? 'Domicilios' : 'Pedidos')),
          ));
      }
    });
  }

  @override
  void dispose() {
    _sync?.cancel();
    super.dispose();
  }

  Future<void> _contar() async {
    try {
      final n = await context.read<ClienteService>().noLeidas();
      if (mounted) setState(() => _noLeidas = n);
    } catch (_) {}
  }

  void _irA(String titulo) {
    final user = context.read<AuthProvider>().user!;
    final i = _todos.where((m) => !m.soloAdmin || user.isAdmin).toList().indexWhere((m) => m.titulo == titulo);
    if (i >= 0) setState(() => _actual = i);
  }

  static final _todos = <_Modulo>[
    _Modulo('Dashboard', Icons.dashboard_outlined, () => const DashboardScreen(), soloAdmin: true),
    _Modulo('Pedidos', Icons.receipt_long_outlined, () => const PedidosAdminScreen(modulo: 'pedidos')),
    _Modulo('Domicilios', Icons.delivery_dining_outlined, () => const PedidosAdminScreen(modulo: 'domicilios')),
    _Modulo('Reservas', Icons.event_seat_outlined, () => const ReservasAdminScreen()),
    _Modulo('Inventario', Icons.inventory_2_outlined, () => const InventarioScreen()),
    _Modulo('Menú', Icons.restaurant_menu_outlined, () => const MenuAdminScreen(), soloAdmin: true),
    _Modulo('Usuarios', Icons.people_outline, () => const UsuariosScreen(), soloAdmin: true),
    _Modulo('Reportes', Icons.bar_chart_outlined, () => const ReportesScreen(), soloAdmin: true),
    _Modulo('Notificaciones', Icons.notifications_outlined, () => const NotificacionesScreen()),
    _Modulo('Mi perfil', Icons.person_outline, () => const PerfilScreen()),
  ];

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user!;
    final modulos = _todos.where((m) => !m.soloAdmin || user.isAdmin).toList();
    final actual = modulos[_actual.clamp(0, modulos.length - 1)];

    return Scaffold(
      drawer: NavigationDrawer(
        selectedIndex: _actual,
        onDestinationSelected: (i) {
          setState(() => _actual = i);
          Navigator.pop(context);
        },
        children: [
          DrawerHeader(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.end, children: [
              const RetroLogo(size: 48, conTexto: false),
              const SizedBox(height: 8),
              Text(user.nombreCompleto, style: Theme.of(context).textTheme.titleMedium),
              Text(user.rol ?? '', style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
          ...modulos.map((m) => NavigationDrawerDestination(
                icon: m.titulo == 'Notificaciones'
                    ? Badge(isLabelVisible: _noLeidas > 0, label: Text('$_noLeidas'), child: Icon(m.icono))
                    : Icon(m.icono),
                label: Text(m.titulo),
              )),
        ],
      ),
      // Cada módulo trae su propio Scaffold/AppBar; el botón de menú abre este drawer.
      body: _DrawerScope(child: KeyedSubtree(key: ValueKey(actual.titulo), child: actual.builder())),
    );
  }
}

/// Expone a los módulos la acción de abrir el drawer del panel.
class _DrawerScope extends StatelessWidget {
  const _DrawerScope({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => _AbrirDrawer(abrir: Scaffold.of(context).openDrawer, child: child);
}

class _AbrirDrawer extends InheritedWidget {
  const _AbrirDrawer({required this.abrir, required super.child});
  final VoidCallback abrir;

  @override
  bool updateShouldNotify(_AbrirDrawer old) => false;
}

/// Botón de menú para los AppBar de los módulos del panel.
class MenuButton extends StatelessWidget {
  const MenuButton({super.key});

  /// Devuelve el botón solo si la pantalla está dentro del panel del personal.
  static Widget? si(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_AbrirDrawer>() == null ? null : const MenuButton();

  @override
  Widget build(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<_AbrirDrawer>();
    if (scope == null) return const SizedBox.shrink();
    return IconButton(icon: const Icon(Icons.menu), tooltip: 'Menú', onPressed: scope.abrir);
  }
}
