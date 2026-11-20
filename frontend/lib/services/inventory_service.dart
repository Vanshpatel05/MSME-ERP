import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';

class InventoryService {
  final ApiClient _apiClient = ApiClient();

  Future<List<Map<String, dynamic>>> getInventory() async {
    final response = await _apiClient.get('/inventory');
    final rawData = response is List ? response : (response is Map && response.containsKey('data') ? response['data'] : response);

    if (rawData is! List) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid inventory response from server.',
      );
    }

    return rawData
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getInventoryByBranch(
    String branchId,
  ) async {
    if (branchId.trim().isEmpty) {
      throw ApiException(statusCode: 400, message: 'Branch ID is required.');
    }

    final response = await _apiClient.get('/inventory/branch/$branchId');
    final rawData = response is List ? response : (response is Map && response.containsKey('data') ? response['data'] : response);

    if (rawData is! List) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid branch inventory response from server.',
      );
    }

    return rawData
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }
}
