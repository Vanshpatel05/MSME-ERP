import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../models/payment_model.dart';
import '../models/sale_item_model.dart';
import '../models/sale_model.dart';

class SaleRepository {
  final ApiClient _apiClient;

  SaleRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  Future<List<SaleModel>> getSales() async {
    final response = await _apiClient.get(ApiEndpoints.sales);

    List<dynamic> list;
    if (response is List) {
      list = response;
    } else if (response is Map && response['data'] is List) {
      list = response['data'] as List;
    } else {
      list = [];
    }

    return list
        .map((e) => SaleModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<SaleModel> getSaleById(String saleId) async {
    final response = await _apiClient.get('${ApiEndpoints.sales}/$saleId');

    if (response is Map<String, dynamic>) {
      final data = response['data'] is Map ? response['data'] as Map<String, dynamic> : response;

      final saleJson = data['sale'] is Map ? data['sale'] as Map<String, dynamic> : data;
      final baseSale = SaleModel.fromJson(saleJson);

      final itemsList = (data['saleItems'] as List<dynamic>?)
              ?.map((e) => SaleItemModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [];

      final paymentsList = (data['payments'] as List<dynamic>?)
              ?.map((e) => PaymentModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [];

      final paid = data['paidAmount'] != null ? double.tryParse(data['paidAmount'].toString()) : null;
      final outstanding = data['outstandingAmount'] != null
          ? double.tryParse(data['outstandingAmount'].toString())
          : null;

      return baseSale.copyWithDetails(
        items: itemsList,
        payments: paymentsList,
        paidAmount: paid,
        outstandingAmount: outstanding,
      );
    }

    throw ApiException(message: 'Sale not found');
  }

  Future<List<SaleModel>> searchSales(
    String query, {
    DateTime? date,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final queryParams = <String, String>{};
    if (query.trim().isNotEmpty) {
      queryParams['q'] = query.trim();
    }
    if (date != null) {
      queryParams['date'] = date.toIso8601String();
    }
    if (startDate != null) {
      queryParams['startDate'] = startDate.toIso8601String();
    }
    if (endDate != null) {
      queryParams['endDate'] = endDate.toIso8601String();
    }

    final response = await _apiClient.get(
      ApiEndpoints.searchSales,
      queryParams: queryParams.isNotEmpty ? queryParams : null,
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
        .map((e) => SaleModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<SaleModel> createSale({
    required Map<String, dynamic> saleData,
    required List<Map<String, dynamic>> items,
    Map<String, dynamic>? paymentData,
  }) async {
    final payload = <String, dynamic>{
      'saleData': saleData,
      'items': items,
    };

    if (paymentData != null) {
      payload['paymentData'] = paymentData;
    }

    final response = await _apiClient.post(
      ApiEndpoints.sales,
      body: payload,
    );

    if (response is Map<String, dynamic> && response['success'] == true) {
      final data = response['data'] as Map<String, dynamic>;
      final createdSaleJson = data['sale'] as Map<String, dynamic>;
      final baseSale = SaleModel.fromJson(createdSaleJson);

      final itemsList = (data['saleItems'] as List<dynamic>?)
              ?.map((e) => SaleItemModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [];

      final paid = data['paidAmount'] != null ? double.tryParse(data['paidAmount'].toString()) : null;
      final outstanding = data['outstandingAmount'] != null
          ? double.tryParse(data['outstandingAmount'].toString())
          : null;

      return baseSale.copyWithDetails(
        items: itemsList,
        paidAmount: paid,
        outstandingAmount: outstanding,
      );
    }

    throw ApiException(message: response?['message']?.toString() ?? 'Failed to create sale');
  }

  Future<SaleModel> updateSale({
    required String saleId,
    required Map<String, dynamic> saleData,
    required List<Map<String, dynamic>> items,
    Map<String, dynamic>? paymentData,
    Map<String, dynamic>? deliveryData,
  }) async {
    final payload = <String, dynamic>{
      'saleData': saleData,
      'items': items,
    };
    if (paymentData != null) payload['paymentData'] = paymentData;
    if (deliveryData != null) payload['deliveryData'] = deliveryData;

    final response = await _apiClient.put(
      '${ApiEndpoints.sales}/$saleId',
      body: payload,
    );

    if (response is Map<String, dynamic> && response['success'] == true) {
      final data = response['data'] ?? response;
      final saleJson = data['sale'] is Map
          ? data['sale'] as Map<String, dynamic>
          : data;
      return SaleModel.fromJson(saleJson);
    }

    throw ApiException(
      message: response?['message']?.toString() ?? 'Failed to update sale',
    );
  }
  Future<void> deleteSale(String saleId) async {
    final response = await _apiClient.delete('${ApiEndpoints.sales}/$saleId');

    if (response is Map<String, dynamic> && response['success'] == true) {
      return;
    }

    throw ApiException(
      message: response?['message']?.toString() ?? 'Failed to delete sale',
    );
  }

  Future<List<SaleModel>> getSalesByCustomer(String customerId) async {
    final response = await _apiClient.get('${ApiEndpoints.sales}/customer/$customerId');

    List<dynamic> list;
    if (response is List) {
      list = response;
    } else if (response is Map && response['data'] is List) {
      list = response['data'] as List;
    } else {
      list = [];
    }

    return list
        .map((e) => SaleModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
