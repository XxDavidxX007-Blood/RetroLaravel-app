import '../core/api_client.dart';
import '../models/user.dart';

class AuthResult {
  AuthResult(this.token, this.user);
  final String token;
  final User user;
}

class AuthService {
  AuthService(this.api);
  final ApiClient api;

  Future<AuthResult> login(String email, String password) async {
    final r = await api.post('/auth/login', {'email': email, 'password': password, 'device_name': 'app-flutter'});
    return AuthResult(r.dataMap['token'] as String, User.fromJson((r.dataMap['user'] as Map).cast()));
  }

  Future<AuthResult> register({
    required String name,
    required String apellidos,
    required String email,
    String? telefono,
    required String password,
  }) async {
    final r = await api.post('/auth/register', {
      'name': name,
      'apellidos': apellidos,
      'email': email,
      'telefono': telefono,
      'password': password,
      'password_confirmation': password,
      'device_name': 'app-flutter',
    });
    return AuthResult(r.dataMap['token'] as String, User.fromJson((r.dataMap['user'] as Map).cast()));
  }

  Future<User> me() async => User.fromJson((await api.get('/auth/me')).dataMap);

  Future<void> logout() => api.post('/auth/logout');

  Future<User> actualizarPerfil({required String name, String? apellidos, String? telefono, String? password, List<int>? foto, String? nombreFoto}) async {
    final fields = <String, String>{
      'name': name,
      'apellidos': apellidos ?? '',
      'telefono': telefono ?? '',
      if (password != null && password.isNotEmpty) ...{'password': password, 'password_confirmation': password},
    };
    final r = foto != null
        ? await api.multipart('/perfil', fields, fileField: 'foto', bytes: foto, filename: nombreFoto)
        : await api.put('/perfil', fields);
    return User.fromJson(r.dataMap);
  }
}
