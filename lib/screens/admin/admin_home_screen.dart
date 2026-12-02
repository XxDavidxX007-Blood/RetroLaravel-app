import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/auth_provider.dart';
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

  static final _todos = <_Modulo>[
    _Modulo('Dashboard', Icons.dashboard_outlined, () => const DashboardScreen(), soloAdmin: true),
    _Modulo('Pedidos', Icons.receipt_long_outlined, () => const PedidosAdminScreen(modulo: 'pedidos')),
    _Modulo('Domicilios', Icons.delivery_dining_outlined, () => const PedidosAdminScreen(modulo: 'domicilios')),
    _Modulo('Reservas', Icons.event_seat_outlined, () => const ReservasAdminScreen()),
    _Modulo('Inventario', Icons.inventory_2_outlined, () => const InventarioScreen()),
    _Modulo('Menú', Icons.restaurant_menu_outlined, () => const MenuAdminScreen(), soloAdmin: true),
    _Modulo('Usuarios', Icons.people_outline, () => const UsuariosScreen(), soloAdmin: true),
    _Modulo('Reportes', Icons.bar_chart_outlined, () => const ReportesScreen(), soloAdmin: true),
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
              Icon(Icons.restaurant, size: 40, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 8),
              Text(user.nombreCompleto, style: Theme.of(context).textTheme.titleMedium),
              Text(user.rol ?? '', style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
          ...modulos.map((m) => NavigationDrawerDestination(icon: Icon(m.icono), label: Text(m.titulo))),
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
