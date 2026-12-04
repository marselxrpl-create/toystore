import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Menyimpan token autentikasi pada penyimpanan aman perangkat
/// (Android Keystore lewat flutter_secure_storage), bukan di SharedPreferences biasa.
class TokenStorage {
  TokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const String tokenKey = 'toy_store_token';
  static const String baseUrlKey = 'toy_store_base_url';

  final FlutterSecureStorage _storage;

  Future<String?> readToken() async {
    try {
      return await _storage.read(key: tokenKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveToken(String token) => _storage.write(key: tokenKey, value: token);

  Future<void> clearToken() => _storage.delete(key: tokenKey);

  Future<String?> readBaseUrl() async {
    try {
      return await _storage.read(key: baseUrlKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveBaseUrl(String baseUrl) =>
      _storage.write(key: baseUrlKey, value: baseUrl);
}
