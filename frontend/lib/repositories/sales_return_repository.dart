import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../models/sales_return_model.dart';

class SalesReturnRepository {
  final ApiClient _apiClient;

  SalesReturnRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  Future<List<SalesReturnModel>> getSalesReturns() async {
    final response = await _apiClient.get(ApiEndpoints.salesReturns);

    List<dynamic> list;
    if (response is List) {
      list = response;
    } else if (response is Map && response['data'] is List) {
      list = response['data'] as List;
    } else {
      list = [];
    }

    return list
        .map((e) => SalesReturnModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ReturnableSaleModel> getReturnableSale(String saleId) async {
    final response = await _apiClient.get(
      '${ApiEndpoints.salesReturns}/sale/$saleId/returnable',
    );

    if (response is Map<String, dynamic> && response['success'] == true) {
      final data = response['data'] as Map<String, dynamic>;
      return ReturnableSaleModel.fromJson(data);
    }

    throw ApiException(
      message: response?['message']?.toString() ?? 'Failed to get returnable sale details',
    );
  }

  Future<SalesReturnModel> createSalesReturn({
    required String originalSaleId,
    required String returnBranchId,
    required DateTime returnDate,
    required List<Map<String, dynamic>> items,
    String refundMode = 'none',
    String? notes,
  }) async {
    final payload = <String, dynamic>{
      'originalSaleId': originalSaleId,
      'returnBranchId': returnBranchId,
      'returnDate': returnDate.toIso8601String(),
      'items': items,
      'refundMode': refundMode,
    };

    if (notes != null && notes.trim().isNotEmpty) {
      payload['notes'] = notes.trim();
    }

    final response = await _apiClient.post(
      ApiEndpoints.salesReturns,
      body: payload,
    );

    if (response is Map<String, dynamic> && response['success'] == true) {
      final data = response['data'] as Map<String, dynamic>;
      final returnJson = data['salesReturn'] is Map
          ? data['salesReturn'] as Map<String, dynamic>
          : data;
      return SalesReturnModel.fromJson(returnJson);
    }

    throw ApiException(
      message: response?['message']?.toString() ?? 'Failed to process sales return',
    );
  }
}
