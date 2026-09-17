import '../core/network/api_client.dart';

class CustomerService {
  final ApiClient _apiClient = ApiClient();

  Future<List<Map<String, dynamic>>> getCustomers() async {
    final response = await _apiClient.get('/customers');

    final data = response['data'];

    if (data is! List) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid customer list response from server.',
      );
    }

    return data
        .whereType<Map>()
        .map(
          (customer) => Map<String, dynamic>.from(customer),
        )
        .toList();
  }

  Future<Map<String, dynamic>> getCustomerById(
    String customerId,
  ) async {
    if (customerId.trim().isEmpty) {
      throw ApiException(
        statusCode: 400,
        message: 'Customer ID is required.',
      );
    }

    final response = await _apiClient.get(
      '/customers/$customerId',
    );

    final data = response['data'];

    if (data is! Map) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid customer response from server.',
      );
    }

    return Map<String, dynamic>.from(data);
  }
}