import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../models/inventory_model.dart';
import '../models/inventory_transaction_model.dart';

class InventoryRepository {
  final ApiClient _apiClient;

  InventoryRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  Future<List<InventoryModel>> getInventory({String? branchId}) async {
    final endpoint = (branchId != null && branchId.isNotEmpty && branchId != 'all')
        ? '${ApiEndpoints.inventory}/branch/$branchId'
        : ApiEndpoints.inventory;

    final response = await _apiClient.get(endpoint);

    List<dynamic> list;
    if (response is List) {
      list = response;
    } else if (response is Map && response['data'] is List) {
      list = response['data'] as List;
    } else {
      list = [];
    }

    return list
        .map((e) => InventoryModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<InventoryTransactionModel>> getTransactions({
    String? branchId,
    String? productId,
  }) async {
    String endpoint = ApiEndpoints.inventoryTransactions;
    if (productId != null && productId.isNotEmpty) {
      endpoint = '${ApiEndpoints.inventoryTransactions}/product/$productId';
    } else if (branchId != null && branchId.isNotEmpty && branchId != 'all') {
      endpoint = '${ApiEndpoints.inventoryTransactions}/branch/$branchId';
    }

    final response = await _apiClient.get(endpoint);

    List<dynamic> list;
    if (response is List) {
      list = response;
    } else if (response is Map && response['data'] is List) {
      list = response['data'] as List;
    } else {
      list = [];
    }

    return list
        .map((e) => InventoryTransactionModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
