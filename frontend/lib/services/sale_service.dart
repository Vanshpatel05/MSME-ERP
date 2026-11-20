import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';

class SaleService {
  final ApiClient _apiClient = ApiClient();

  // --------------------------------------------------
  // Get all sales
  // --------------------------------------------------

  Future<List<Map<String, dynamic>>> getSales() async {
    final response = await _apiClient.get('/sales');

    final data = response is List
        ? response
        : (response is Map && response.containsKey('data')
              ? response['data']
              : response);

    if (data is! List) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid sales response from server.',
      );
    }

    return data
        .whereType<Map>()
        .map((sale) => Map<String, dynamic>.from(sale))
        .toList();
  }

  // --------------------------------------------------
  // Get sale by ID
  // --------------------------------------------------

  Future<Map<String, dynamic>> getSaleById(String saleId) async {
    if (saleId.trim().isEmpty) {
      throw ApiException(statusCode: 400, message: 'Sale ID is required.');
    }

    final response = await _apiClient.get('/sales/$saleId');

    final data = (response is Map && response.containsKey('data'))
        ? response['data']
        : response;

    if (data is! Map) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid sale response from server.',
      );
    }

    return Map<String, dynamic>.from(data);
  }

  // --------------------------------------------------
  // Get sales by customer
  // --------------------------------------------------

  Future<List<Map<String, dynamic>>> getSalesByCustomer(
    String customerId,
  ) async {
    if (customerId.trim().isEmpty) {
      throw ApiException(statusCode: 400, message: 'Customer ID is required.');
    }

    final response = await _apiClient.get('/sales/customer/$customerId');

    final data = response is List
        ? response
        : (response is Map && response.containsKey('data')
              ? response['data']
              : response);

    if (data is! List) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid customer sales response from server.',
      );
    }

    return data
        .whereType<Map>()
        .map((sale) => Map<String, dynamic>.from(sale))
        .toList();
  }

  // --------------------------------------------------
  // Get sales by selling branch
  // --------------------------------------------------

  Future<List<Map<String, dynamic>>> getSalesByBranch(String branchId) async {
    if (branchId.trim().isEmpty) {
      throw ApiException(statusCode: 400, message: 'Branch ID is required.');
    }

    final response = await _apiClient.get('/sales/branch/$branchId');

    final data = response is List
        ? response
        : (response is Map && response.containsKey('data')
              ? response['data']
              : response);

    if (data is! List) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid branch sales response from server.',
      );
    }

    return data
        .whereType<Map>()
        .map((sale) => Map<String, dynamic>.from(sale))
        .toList();
  }

  // --------------------------------------------------
  // Search sales
  // --------------------------------------------------

  Future<List<Map<String, dynamic>>> searchSales(String query) async {
    if (query.trim().isEmpty) {
      throw ApiException(statusCode: 400, message: 'Search query is required.');
    }

    final encodedQuery = Uri.encodeQueryComponent(query.trim());

    final response = await _apiClient.get('/sales/search?q=$encodedQuery');

    final data = response is List
        ? response
        : (response is Map && response.containsKey('data')
              ? response['data']
              : response);

    if (data is! List) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid sale search response from server.',
      );
    }

    return data
        .whereType<Map>()
        .map((sale) => Map<String, dynamic>.from(sale))
        .toList();
  }

  // --------------------------------------------------
  // Create complete sale
  // --------------------------------------------------

  Future<Map<String, dynamic>> createSale({
    required Map<String, dynamic> saleData,
    required List<Map<String, dynamic>> items,
    Map<String, dynamic>? paymentData,
    Map<String, dynamic>? deliveryData,
  }) async {
    if (saleData.isEmpty) {
      throw ApiException(statusCode: 400, message: 'Sale data is required.');
    }

    if (items.isEmpty) {
      throw ApiException(
        statusCode: 400,
        message: 'Sale must contain at least one item.',
      );
    }

    final response = await _apiClient.post(
      '/sales',
      body: {
        'saleData': saleData,
        'items': items,
        'paymentData': paymentData,
        'deliveryData': deliveryData,
      },
    );

    final data = (response is Map && response.containsKey('data'))
        ? response['data']
        : response;

    if (data is! Map) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid sale creation response from server.',
      );
    }

    return Map<String, dynamic>.from(data);
  }
}
