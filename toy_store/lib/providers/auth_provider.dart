import 'package:flutter/foundation.dart';

import '../core/services/api_client.dart';
import '../core/services/token_storage.dart';
import '../models/user.dart';
import '../repositories/auth_repository.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._api, this._storage, this._repository);

  final ApiClient _api;
  final TokenStorage _storage;
  final AuthRepository _repository;

  User? _user;
  String? _token;
  bool _initialized = false;
  bool _busy = false;
  bool _connectionFailed = false;
  String? _error;

  User? get user => _user;
  bool get initialized => _initialized;
  bool get busy => _busy;
  String? get error => _error;

  /// Login terakhir gagal karena server tidak terjangkau (bukan karena
  /// email/password salah), sehingga alamat API perlu diperbaiki.
  bool get connectionFailed => _connectionFailed;
  bool get isLoggedIn => _token != null && _user != null;
  String get baseUrl => _api.baseUrl;

  UserRole get role => _user?.role ?? UserRole.kasir;
  bool get isOwner => _user?.isOwner ?? false;
  bool get isAdmin => _user?.isAdmin ?? false;
  bool get isKasir => _user?.isKasir ?? false;
  bool get canManageMasterData => _user?.canManageMasterData ?? false;
  bool get canViewStock => _user?.canViewStock ?? false;
  bool get canManagePurchases => _user?.canManagePurchases ?? false;

  /// Pulihkan sesi dari penyimpanan aman saat aplikasi dibuka kembali.
  Future<void> bootstrap() async {
    final savedUrl = await _storage.readBaseUrl();
    if (savedUrl != null && savedUrl.trim().isNotEmpty) {
      final normalized = _normalizeBaseUrl(savedUrl);
      if (!isEmulatorAliasUsable && normalized.contains('10.0.2.2')) {
        // Alamat emulator yang tersimpan tidak berlaku di web/desktop,
        // jadi diganti default platform agar tidak terjebak "koneksi gagal".
        _api.baseUrl = kDefaultApiBaseUrl;
        await _storage.saveBaseUrl(kDefaultApiBaseUrl);
      } else {
        _api.baseUrl = normalized;
      }
    }

    final token = await _storage.readToken();

    if (token != null && token.isNotEmpty) {
      _api.token = token;
      _token = token;

      try {
        _user = await _repository.me();
      } on ApiException catch (error) {
        // Token kedaluwarsa atau server tidak terjangkau: sesi lokal dibersihkan
        // agar pengguna diminta login kembali.
        if (error.isUnauthorized || error.statusCode != null) {
          await _clearSession();
        }
      }
    }

    _initialized = true;
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _busy = true;
    _error = null;
    _connectionFailed = false;
    notifyListeners();

    try {
      final result = await _repository.login(email, password);
      _api.token = result.token;
      _token = result.token;
      _user = result.user;
      await _storage.saveToken(result.token);
      return true;
    } on ApiException catch (error) {
      _error = error.detail;
      // statusCode null berarti permintaan tidak pernah sampai ke Laravel.
      _connectionFailed = error.statusCode == null;
      _api.token = null;
      _token = null;
      _user = null;
      return false;
    } catch (error) {
      // Kegagalan tak terduga (mis. penyimpanan aman perangkat menolak token)
      // tidak boleh membuat tombol Masuk diam tanpa pesan apa pun.
      _error = 'Login gagal diproses di perangkat ini: $error';
      _api.token = null;
      _token = null;
      _user = null;
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _busy = true;
    notifyListeners();

    try {
      await _repository.logout();
    } on ApiException {
      // Token mungkin sudah tidak valid di server; sesi lokal tetap dibersihkan.
    } finally {
      await _clearSession();
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> updateBaseUrl(String value) async {
    final normalized = _normalizeBaseUrl(value);
    _api.baseUrl = normalized;
    await _storage.saveBaseUrl(normalized);
    notifyListeners();
  }

  Future<void> _clearSession() async {
    _api.token = null;
    _token = null;
    _user = null;
    await _storage.clearToken();
  }

  String _normalizeBaseUrl(String value) {
    var url = value.trim();
    if (url.isEmpty) return kDefaultApiBaseUrl;
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'http://$url';
    }
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    if (!url.endsWith('/api')) {
      url = '$url/api';
    }
    return url;
  }
}
