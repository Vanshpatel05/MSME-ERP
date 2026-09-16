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
}