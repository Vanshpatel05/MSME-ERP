import '../core/constants/app_constants.dart';
import '../core/network/api_client.dart';
import '../core/storage/token_storage.dart';

class AuthService {
  final ApiClient _apiClient = ApiClient();
  final TokenStorage _tokenStorage = TokenStorage();

  Future<Map<String, dynamic>> login({
    required String login,
    required String password,
  }) async {
    final response = await _apiClient.post(
      AppConstants.loginEndpoint,
      body: {
        'login': login,
        'password': password,
      },
    );

    final data = response['data'];

    if (data is! Map<String, dynamic>) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid login response from server.',
      );
    }

    final token = data['token'];

    if (token == null || token.toString().isEmpty) {
      throw ApiException(
        statusCode: 500,
        message: 'Login succeeded but no authentication token was received.',
      );
    }

    await _tokenStorage.saveToken(token.toString());

    return response;
  }

  Future<void> logout() async {
    await _tokenStorage.clearToken();
  }

  Future<bool> isLoggedIn() async {
    return _tokenStorage.hasToken();
  }

  Future<String?> getToken() async {
    return _tokenStorage.getToken();
  }
}