import '../core/network/api_client.dart';

class PaymentService {
  final ApiClient _apiClient = ApiClient();

  Future<List<Map<String, dynamic>>> getPayments() async {
    final response = await _apiClient.get('/payments');
    final data = response['data'];
    if (data is! List) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid payments response from server.',
      );
    }

    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getPaymentsByCustomer(
    String customerId,
  ) async {
    final response = await _apiClient.get('/payments/customer/$customerId');
    final data = response['data'];
    if (data is! List) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid customer payment response from server.',
      );
    }

    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<Map<String, dynamic>> receivePayment({
    required String saleId,
    required double amount,
    required String paymentMode,
    required DateTime paymentDate,
    required String branchId,
  }) async {
    final response = await _apiClient.post(
      '/payments/receive',
      body: {
        'saleId': saleId,
        'amount': amount,
        'paymentMode': paymentMode,
        'paymentDate': paymentDate.toIso8601String(),
        'branchId': branchId,
      },
    );

    final data = response['data'];
    if (data is! Map) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid payment response from server.',
      );
    }

    return Map<String, dynamic>.from(data);
  }
}
