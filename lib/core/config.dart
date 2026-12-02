import 'package:flutter/foundation.dart' show ValueNotifier;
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

  /// Otras direcciones donde puede estar el servidor (separadas por coma). La app las prueba
  /// sola si la principal no responde, p. ej. cuando el PC cambia de red o de IP.
  static const String _candidatosCompilados = String.fromEnvironment(
    'API_CANDIDATES',
    defaultValue: 'http://192.168.12.1:8001/api/v1,http://10.3.241.73:8001/api/v1,http://10.0.2.2:8001/api/v1,http://10.0.2.2:8000/api/v1,http://127.0.0.1:8001/api/v1,http://127.0.0.1:8000/api/v1',
  );

  /// Direcciones a probar, sin repetir, empezando por la configurada.
  List<String> get candidatos {
    final lista = <String>[baseUrl, defaultBaseUrl, ..._candidatosCompilados.split(',')];
    final vistos = <String>{};
    return [
      for (final u in lista)
        if (u.trim().isNotEmpty && vistos.add(normalizar(u))) normalizar(u),
    ];
  }

  /// Clave pública de Reverb (REVERB_APP_KEY del .env de Laravel).
  /// Vacía = sin WebSocket, solo sincronización por consulta periódica.
  static const String defaultReverbKey = String.fromEnvironment('REVERB_APP_KEY', defaultValue: '');
  static const int defaultReverbPort = int.fromEnvironment('REVERB_PORT', defaultValue: 8080);

  /// Cada cuánto se refrescan los datos cuando no hay WebSocket.
  static const Duration pollingInterval = Duration(seconds: 15);

  static const _kBaseUrl = 'api_base_url';
  static const _kReverbKey = 'reverb_app_key';
  static const _kReverbPort = 'reverb_port';

  /// Notifica cada vez que cambia la URL base de la API (manual o por autodescubrimiento).
  final ValueNotifier<String> baseUrlNotifier = ValueNotifier<String>(defaultBaseUrl);

  /// Notifica cada vez que se guarda la configuración (incluidos ajustes de Reverb).
  final ValueNotifier<int> configVersion = ValueNotifier<int>(0);

  String get baseUrl => baseUrlNotifier.value;
  set baseUrl(String value) => baseUrlNotifier.value = value;

  String reverbKey = defaultReverbKey;
  int reverbPort = defaultReverbPort;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    baseUrlNotifier.value = prefs.getString(_kBaseUrl) ?? defaultBaseUrl;
    reverbKey = prefs.getString(_kReverbKey) ?? defaultReverbKey;
    reverbPort = prefs.getInt(_kReverbPort) ?? defaultReverbPort;
  }

  /// Guarda solo la URL (cuando la app encuentra el servidor por su cuenta).
  Future<void> saveBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    final normalizada = normalizar(url);
    await prefs.setString(_kBaseUrl, normalizada);
    baseUrlNotifier.value = normalizada;
  }

  /// Host:puerto legible para mostrar en pantalla.
  String get servidorLegible {
    final u = Uri.tryParse(baseUrl);
    if (u == null) return baseUrl;
    return u.hasPort ? '${u.host}:${u.port}' : u.host;
  }

  Future<void> save({required String baseUrl, required String reverbKey, required int reverbPort}) async {
    final prefs = await SharedPreferences.getInstance();
    final normalizada = normalizar(baseUrl);
    this.reverbKey = reverbKey.trim();
    this.reverbPort = reverbPort;
    await prefs.setString(_kBaseUrl, normalizada);
    await prefs.setString(_kReverbKey, this.reverbKey);
    await prefs.setInt(_kReverbPort, reverbPort);
    baseUrlNotifier.value = normalizada;
    configVersion.value++;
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
