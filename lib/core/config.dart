import 'package:shared_preferences/shared_preferences.dart';

/// Configuración de conexión con el backend Laravel.
///
/// La URL base se puede fijar al compilar:
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.50:8000/api/v1
/// o cambiarse desde la pantalla "Servidor" (se guarda en el dispositivo).
class AppConfig {
  AppConfig._();
  static final AppConfig instance = AppConfig._();

  /// 10.0.2.2 es el "localhost" del PC visto desde el emulador de Android.
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api/v1',
  );

  /// Clave pública de Reverb (REVERB_APP_KEY del .env de Laravel).
  /// Vacía = sin WebSocket, solo sincronización por consulta periódica.
  static const String defaultReverbKey = String.fromEnvironment('REVERB_APP_KEY', defaultValue: '');
  static const int defaultReverbPort = int.fromEnvironment('REVERB_PORT', defaultValue: 8080);

  /// Cada cuánto se refrescan los datos cuando no hay WebSocket.
  static const Duration pollingInterval = Duration(seconds: 15);

  static const _kBaseUrl = 'api_base_url';
  static const _kReverbKey = 'reverb_app_key';
  static const _kReverbPort = 'reverb_port';

  String baseUrl = defaultBaseUrl;
  String reverbKey = defaultReverbKey;
  int reverbPort = defaultReverbPort;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    baseUrl = prefs.getString(_kBaseUrl) ?? defaultBaseUrl;
    reverbKey = prefs.getString(_kReverbKey) ?? defaultReverbKey;
    reverbPort = prefs.getInt(_kReverbPort) ?? defaultReverbPort;
  }

  Future<void> save({required String baseUrl, required String reverbKey, required int reverbPort}) async {
    final prefs = await SharedPreferences.getInstance();
    this.baseUrl = normalizar(baseUrl);
    this.reverbKey = reverbKey.trim();
    this.reverbPort = reverbPort;
    await prefs.setString(_kBaseUrl, this.baseUrl);
    await prefs.setString(_kReverbKey, this.reverbKey);
    await prefs.setInt(_kReverbPort, reverbPort);
  }

  /// Quita la barra final y agrega /api/v1 si el usuario solo escribió el host.
  static String normalizar(String url) {
    var u = url.trim();
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    if (!u.startsWith('http')) u = 'http://$u';
    if (!u.contains('/api/')) u = '$u/api/v1';
    return u;
  }

  Uri get _base => Uri.parse(baseUrl);

  /// Endpoint de autorización de canales privados: /api/broadcasting/auth
  Uri get broadcastingAuthUri => _base.replace(path: '/api/broadcasting/auth', query: null);

  String get reverbHost => _base.host;
  String get reverbScheme => _base.scheme == 'https' ? 'wss' : 'ws';
  bool get realtimeEnabled => reverbKey.isNotEmpty;
}
