import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Guarda el token de Sanctum en el almacenamiento seguro del sistema
/// (Keystore en Android, Keychain en iOS).
class TokenStorage {
  static const _key = 'auth_token';
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Future<String?> read() => _storage.read(key: _key);
  Future<void> write(String token) => _storage.write(key: _key, value: token);
  Future<void> delete() => _storage.delete(key: _key);
}
