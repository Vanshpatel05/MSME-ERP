import '../core/network/api_client.dart';

class BranchService {
  final ApiClient _apiClient = ApiClient();

  Future<List<Map<String, dynamic>>> getBranches() async {
    final response = await _apiClient.get('/branches');
    final data = response['data'];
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
