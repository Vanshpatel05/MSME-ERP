import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';

class CustomerService {
  final ApiClient _apiClient = ApiClient();

  Future<List<Map<String, dynamic>>> getCustomers() async {
    final response = await _apiClient.get('/customers');

    final data = response is List ? response : (response is Map && response.containsKey('data') ? response['data'] : response);

    if (data is! List) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid customer list response from server.',
      );
    }

    final seen = <String>{};
    return data
        .whereType<Map>()
        .map(
          (customer) => Map<String, dynamic>.from(customer),
        )
        .where((c) {
          final id = (c['_id'] ?? c['id'])?.toString() ?? '';
          return id.isEmpty || seen.add(id);
        })
        .toList();
  }

  Future<Map<String, dynamic>> createCustomer({
    required String name,
    String? phone,
    String customerType = 'Retailer',
    String? customerCode,
  }) async {
    final trimmedName = name.trim();

    if (trimmedName.isEmpty) {
      throw ApiException(
        statusCode: 400,
        message: 'Customer name is required.',
      );
    }

    final normalizedCustomerType =
        customerType.trim().isEmpty
            ? 'Retailer'
            : customerType.trim();

    final payload = <String, dynamic>{
      'customerCode': customerCode != null &&
              customerCode.trim().isNotEmpty
          ? customerCode.trim()
          : 'DCD-CUST-${DateTime.now().millisecondsSinceEpoch}',
      'name': trimmedName,
      'customerType': normalizedCustomerType,
      'status': 'active',
    };

    final cleanedPhone = phone?.trim() ?? '';
    if (cleanedPhone.isNotEmpty) {
      payload['phone'] = cleanedPhone;
    }

    final response = await _apiClient.post(
      '/customers',
      body: payload,
    );

    return Map<String, dynamic>.from(response);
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

    final data = (response is Map && response.containsKey('data')) ? response['data'] : response;

    if (data is! Map) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid customer response from server.',
      );
    }

    return Map<String, dynamic>.from(data);
  }
}
