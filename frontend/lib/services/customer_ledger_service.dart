import '../core/network/api_client.dart';

class CustomerLedgerService {
  final ApiClient _apiClient = ApiClient();

  Future<List<Map<String, dynamic>>> getCustomerLedger(
    String customerId,
  ) async {
    if (customerId.trim().isEmpty) {
      throw ApiException(statusCode: 400, message: 'Customer ID is required.');
    }

    final response = await _apiClient.get(
      '/customer-ledger/customer/$customerId',
    );
    final rawData = response.containsKey('data') ? response['data'] : response;

    if (rawData is! List) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid customer ledger response from server.',
      );
    }

    return rawData
        .whereType<Map>()
        .map((entry) => Map<String, dynamic>.from(entry))
        .toList();
  }
}
