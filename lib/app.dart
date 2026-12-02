import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'screens/admin/admin_home_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/cliente/cliente_home_screen.dart';
import 'state/auth_provider.dart';
import 'state/cart_provider.dart';

class RetroRestauranteApp extends StatelessWidget {
  const RetroRestauranteApp({super.key});

  static const _seed = Color(0xFFC0392B); // rojo "retro"

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Retro Restaurant',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: _seed),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
        cardTheme: const CardThemeData(margin: EdgeInsets.symmetric(horizontal: 12, vertical: 6)),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: _seed, brightness: Brightness.dark),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
        cardTheme: const CardThemeData(margin: EdgeInsets.symmetric(horizontal: 12, vertical: 6)),
      ),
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

    return switch (auth.status) {
      AuthStatus.cargando => const Scaffold(body: Center(child: CircularProgressIndicator())),
      AuthStatus.invitado => const LoginScreen(),
      AuthStatus.autenticado => auth.user!.isStaff
          ? const AdminHomeScreen()
          : ChangeNotifierProvider.value(value: context.read<CartProvider>(), child: const ClienteHomeScreen()),
    };
  }
}
