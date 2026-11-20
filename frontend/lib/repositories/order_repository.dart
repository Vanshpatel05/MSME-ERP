import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../models/order_model.dart';

class OrderRepository {
  final ApiClient _apiClient;

  OrderRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  Future<List<OrderModel>> getOrders() async {
    final response = await _apiClient.get(ApiEndpoints.orders);

    List<dynamic> list;
    if (response is List) {
      list = response;
    } else if (response is Map && response['data'] is List) {
      list = response['data'] as List;
    } else {
      list = [];
    }

    return list
        .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<OrderModel>> getOrdersByBranch(String branchId) async {
    final response = await _apiClient.get('${ApiEndpoints.orders}/branch/$branchId');

    List<dynamic> list;
    if (response is List) {
      list = response;
    } else if (response is Map && response['data'] is List) {
      list = response['data'] as List;
    } else {
      list = [];
    }

    return list
        .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<OrderModel> markAsDelivered(
    String orderId, {
    DateTime? actualDeliveryDate,
    String? notes,
  }) async {
    final body = <String, dynamic>{
      if (actualDeliveryDate != null)
        'actualDeliveryDate': actualDeliveryDate.toIso8601String(),
      if (notes != null) 'notes': notes,
    };

    final response = await _apiClient.put(
      ApiEndpoints.deliverOrder(orderId),
      body: body,
    );

    final data = response is Map && response['order'] != null
        ? response['order']
        : response;
    return OrderModel.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<OrderModel> updateStatus(
    String orderId, {
    required String status,
    DateTime? actualDeliveryDate,
    String? notes,
  }) async {
    final body = <String, dynamic>{
      'status': status,
      if (actualDeliveryDate != null)
        'actualDeliveryDate': actualDeliveryDate.toIso8601String(),
      if (notes != null) 'notes': notes,
    };

    final response = await _apiClient.put(
      ApiEndpoints.updateOrderStatus(orderId),
      body: body,
    );

    final data = response is Map && response['order'] != null
        ? response['order']
        : response;
    return OrderModel.fromJson(Map<String, dynamic>.from(data as Map));
  }
}
