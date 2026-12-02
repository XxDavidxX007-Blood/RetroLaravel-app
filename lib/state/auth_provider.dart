import 'package:material_ui/material_ui.dart';

import '../core/api_client.dart';
import '../core/token_storage.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../services/realtime_service.dart';

enum AuthStatus { cargando, autenticado, invitado }

class AuthProvider extends ChangeNotifier {
  AuthProvider({required this.api, required this.authService, required this.realtime, required this.storage}) {
    api.onUnauthorized = () => _cerrarLocal(mensaje: 'Tu sesión venció. Ingresa de nuevo.');
  }

  final ApiClient api;
  final AuthService authService;
  final RealtimeService realtime;
  final TokenStorage storage;

  AuthStatus status = AuthStatus.cargando;
  User? user;

  /// Mensaje para mostrar en el login (sesión vencida, cuenta desactivada…).
  String? avisoLogin;

  /// Restaura la sesión guardada en el almacenamiento seguro.
  Future<void> iniciar() async {
    final token = await storage.read();
    if (token == null) {
      status = AuthStatus.invitado;
      notifyListeners();
      return;
    }
    api.token = token;
    try {
      // Si la dirección guardada ya no responde (cambió la IP del PC), busca el servidor.
      if (!await api.descubrirServidor()) {
        throw ApiException('No se encontró el servidor en la red.');
      }
      user = await authService.me();
      _entrar(token);
    } on ApiException catch (e) {
      if (e.isUnauthorized || e.status == 403) {
        await _cerrarLocal(mensaje: e.status == 403 ? e.message : null);
      } else {
        // Sin conexión: se deja entrar al login para poder cambiar el servidor.
        api.token = null;
        status = AuthStatus.invitado;
        avisoLogin = e.message;
        notifyListeners();
      }
    }
  }

  Future<void> login(String email, String password) async {
    AuthResult r;
    try {
      r = await authService.login(email, password);
    } on ApiException catch (e) {
      // Sin respuesta: busca el servidor en las otras direcciones y vuelve a intentar una vez.
      if (!e.sinConexion || !await api.descubrirServidor()) rethrow;
      r = await authService.login(email, password);
    }
    await storage.write(r.token);
    api.token = r.token;
    user = r.user;
    _entrar(r.token);
  }

  Future<void> register({required String name, required String apellidos, required String email, String? telefono, required String password}) async {
    final r = await authService.register(name: name, apellidos: apellidos, email: email, telefono: telefono, password: password);
    await storage.write(r.token);
    api.token = r.token;
    user = r.user;
    _entrar(r.token);
  }

  Future<void> refrescarUsuario() async {
    user = await authService.me();
    notifyListeners();
  }

  void actualizarUsuario(User u) {
    user = u;
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await authService.logout();
    } catch (_) {
      // Aunque falle la red, se cierra la sesión localmente.
    }
    await _cerrarLocal();
  }

  void _entrar(String token) {
    avisoLogin = null;
    status = AuthStatus.autenticado;
    realtime.start(user!, token);
    notifyListeners();
  }

  Future<void> _cerrarLocal({String? mensaje}) async {
    realtime.stop();
    await storage.delete();
    api.token = null;
    user = null;
    avisoLogin = mensaje;
    status = AuthStatus.invitado;
    notifyListeners();
  }
}
