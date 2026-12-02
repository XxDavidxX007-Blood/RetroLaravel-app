import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/config.dart';
import 'core/theme.dart';
import 'screens/admin/admin_home_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/cliente/cliente_home_screen.dart';
import 'state/auth_provider.dart';
import 'state/cart_provider.dart';
import 'widgets/brand.dart';
import 'widgets/estado_conexion.dart';
import 'widgets/ui.dart';

class RetroRestauranteApp extends StatelessWidget {
  const RetroRestauranteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Retro Restaurant',
      debugShowCheckedModeBanner: false,
      theme: RetroTheme.claro,
      darkTheme: RetroTheme.oscuro,
      // La marca es dorado sobre negro: la app arranca en modo oscuro, como la web.
      themeMode: ThemeMode.dark,
      home: const _RootGate(),
    );
  }
}

/// Decide la pantalla inicial según la sesión y el rol.
class _RootGate extends StatelessWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    final Widget pantalla = switch (auth.status) {
      AuthStatus.cargando => const Scaffold(body: FondoRetro(child: Center(child: RetroLogo(size: 120, latido: true)))),
      AuthStatus.invitado => const LoginScreen(),
      AuthStatus.sinConexion => _SinConexionInicialScreen(
          mensaje: auth.errorConexion ?? 'No se pudo conectar con ${context.read<AppConfig>().servidorLegible}.',
        ),
      AuthStatus.autenticado => AvisoSinConexion(
          child: auth.user!.isStaff
              ? const AdminHomeScreen()
              : ChangeNotifierProvider.value(value: context.read<CartProvider>(), child: const ClienteHomeScreen()),
        ),
    };

    // Transición suave entre carga, login y la app.
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      switchInCurve: Curves.easeOutCubic,
      child: KeyedSubtree(key: ValueKey('${auth.status}-${auth.user?.id}'), child: pantalla),
    );
  }
}

/// Pantalla de recuperación cuando hay sesión guardada pero el servidor no responde al abrir.
class _SinConexionInicialScreen extends StatelessWidget {
  const _SinConexionInicialScreen({required this.mensaje});

  final String mensaje;

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Sin conexión'),
        actions: const [ServerConfigButton()],
      ),
      body: FondoRetro(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ErrorView(
                  mensaje: mensaje,
                  onRetry: auth.iniciar,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: TextButton(
                  onPressed: auth.usarOtraCuenta,
                  child: const Text('Cambiar de cuenta / Ir al inicio de sesión'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
