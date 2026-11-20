import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../models/payment_model.dart';

class PaymentRepository {
  final ApiClient _apiClient;

  PaymentRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  Future<List<PaymentModel>> getPayments() async {
    final response = await _apiClient.get(ApiEndpoints.payments);

    List<dynamic> list;
    if (response is List) {
      list = response;
    } else if (response is Map && response['data'] is List) {
      list = response['data'] as List;
    } else {
      list = [];
    }

    return list
        .map((e) => PaymentModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<PaymentModel>> getPaymentsByCustomer(String customerId) async {
    final response = await _apiClient.get(
      '${ApiEndpoints.payments}/customer/$customerId',
    );

    List<dynamic> list;
    if (response is List) {
      list = response;
    } else if (response is Map && response['data'] is List) {
      list = response['data'] as List;
    } else {
      list = [];
    }

    return list
        .map((e) => PaymentModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<PaymentModel>> getPaymentsBySale(String saleId) async {
    final response = await _apiClient.get(
      '${ApiEndpoints.payments}/sale/$saleId',
    );

    List<dynamic> list;
    if (response is List) {
      list = response;
    } else if (response is Map && response['data'] is List) {
      list = response['data'] as List;
    } else {
      list = [];
    }

    return list
        .map((e) => PaymentModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<PaymentModel> receivePayment({
    required String saleId,
    required double amount,
    required String paymentMode,
    required DateTime paymentDate,
    required String branchId,
    String? referenceNumber,
    String? notes,
  }) async {
    final payload = <String, dynamic>{
      'saleId': saleId,
      'amount': amount,
      'paymentMode': paymentMode,
      'paymentDate': paymentDate.toIso8601String(),
      'branchId': branchId,
    };

    if (referenceNumber != null && referenceNumber.trim().isNotEmpty) {
      payload['referenceNumber'] = referenceNumber.trim();
    }
    if (notes != null && notes.trim().isNotEmpty) {
      payload['notes'] = notes.trim();
    }

    final response = await _apiClient.post(
      ApiEndpoints.receivePayment,
      body: payload,
    );

    if (response is Map<String, dynamic> && response['success'] == true) {
      final data = response['data'] as Map<String, dynamic>;
      final paymentJson = data['payment'] is Map
          ? data['payment'] as Map<String, dynamic>
          : data;
      return PaymentModel.fromJson(paymentJson);
    }

    throw ApiException(
      message: response?['message']?.toString() ?? 'Failed to receive payment',
    );
  }

  Future<PaymentModel> createPayment({
    String? customerId,
    String? siteId,
    String? saleId,
    required String branchId,
    required double amount,
    required String paymentMode,
    required DateTime paymentDate,
    String? referenceNumber,
    String? notes,
  }) async {
    final payload = <String, dynamic>{
      'branchId': branchId,
      'amount': amount,
      'paymentMode': paymentMode.toLowerCase().trim(),
      'paymentDate': paymentDate.toIso8601String(),
    };

    if (customerId != null && customerId.isNotEmpty) {
      payload['customerId'] = customerId;
    }
    if (siteId != null && siteId.isNotEmpty) {
      payload['siteId'] = siteId;
    }
    if (saleId != null && saleId.isNotEmpty) {
      payload['saleId'] = saleId;
    }
    if (referenceNumber != null && referenceNumber.trim().isNotEmpty) {
      payload['referenceNumber'] = referenceNumber.trim();
    }
    if (notes != null && notes.trim().isNotEmpty) {
      payload['notes'] = notes.trim();
    }

    final response = await _apiClient.post(
      ApiEndpoints.payments,
      body: payload,
    );

    if (response is Map<String, dynamic> && response['success'] == true) {
      final data = response['data'] as Map<String, dynamic>;
      final paymentJson = data['payment'] is Map
          ? data['payment'] as Map<String, dynamic>
          : data;
      return PaymentModel.fromJson(paymentJson);
    }

    throw ApiException(
      message: response?['message']?.toString() ?? 'Failed to record payment',
    );
  }
}
