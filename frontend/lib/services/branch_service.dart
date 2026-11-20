import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';

class BranchService {
  final ApiClient _apiClient = ApiClient();

  Future<List<Map<String, dynamic>>> getBranches() async {
    final response = await _apiClient.get('/branches');
    final data = (response is List) ? response : (response is Map && response.containsKey('data') ? response['data'] : response);
    if (data is! List) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid branch response from server.',
      );
    }

    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }
}
