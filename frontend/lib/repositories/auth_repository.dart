import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../core/storage/local_storage.dart';
import '../models/user_model.dart';

class AuthRepository {
  final ApiClient _apiClient;
  final LocalStorage _storage;

  AuthRepository({required ApiClient apiClient, required LocalStorage storage})
      : _apiClient = apiClient,
        _storage = storage;

  Future<UserModel> login({required String login, required String password}) async {
    final response = await _apiClient.post(
      ApiEndpoints.login,
      body: {
        'login': login.trim(),
        'password': password,
      },
    );

    if (response is Map<String, dynamic> && response['success'] == true) {
      final data = response['data'] as Map<String, dynamic>;
      final token = data['token']?.toString() ?? '';
      final userData = data['user'] as Map<String, dynamic>;

      await _storage.setToken(token);
      await _storage.setUser(userData);

      return UserModel.fromJson(userData);
    }

    throw ApiException(message: response?['message']?.toString() ?? 'Login failed');
  }

  UserModel? getCurrentUser() {
    final userData = _storage.getUser();
    if (userData != null) {
      return UserModel.fromJson(userData);
    }
    return null;
  }

  bool isAuthenticated() {
    final token = _storage.getToken();
    return token != null && token.isNotEmpty;
  }

  Future<void> logout() async {
    await _storage.clearSession();
  }
}
