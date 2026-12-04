import '../core/services/api_client.dart';
import '../models/user.dart';

class LoginResult {
  const LoginResult({required this.token, required this.user});

  final String token;
  final User user;
}

class AuthRepository {
  AuthRepository(this._api);

  final ApiClient _api;

  Future<LoginResult> login(String email, String password) async {
    final response = await _api.post('/login', body: {
      'email': email,
      'password': password,
      'device_name': 'Toy Store Android',
    });

    final map = (response as Map).cast<String, dynamic>();

    return LoginResult(
      token: map['token'] as String,
      user: User.fromJson((map['user'] as Map).cast<String, dynamic>()),
    );
  }

  Future<User> me() async {
    final response = await _api.get('/me');
    final map = (response as Map).cast<String, dynamic>();
    return User.fromJson((map['user'] as Map).cast<String, dynamic>());
  }

  Future<void> logout() async {
    await _api.post('/logout');
  }
}
