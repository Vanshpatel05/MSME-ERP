import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../models/product_model.dart';

class ProductRepository {
  final ApiClient _apiClient;

  ProductRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  Future<List<ProductModel>> getProducts() async {
    final response = await _apiClient.get(ApiEndpoints.products);

    List<dynamic> list;
    if (response is List) {
      list = response;
    } else if (response is Map && response['data'] is List) {
      list = response['data'] as List;
    } else {
      list = [];
    }

    return list
        .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ProductModel> getProductById(String id) async {
    final response = await _apiClient.get('${ApiEndpoints.products}/$id');

    if (response is Map<String, dynamic>) {
      final data = response['data'] ?? response;
      return ProductModel.fromJson(data as Map<String, dynamic>);
    }

    throw ApiException(message: 'Product not found');
  }

  Future<ProductModel> createProduct({
    required String name,
    required String productCode,
    required String unit,
    required double sellingPrice,
    String? stockGroup,
    String status = 'active',
  }) async {
    final payload = {
      'name': name.trim(),
      'productCode': productCode.trim(),
      'unit': unit.trim(),
      'sellingPrice': sellingPrice,
      'stockGroup': stockGroup?.trim(),
      'status': status,
    };

    final response = await _apiClient.post(
      ApiEndpoints.products,
      body: payload,
    );

    if (response is Map<String, dynamic>) {
      final data = response['data'] ?? response;
      return ProductModel.fromJson(data as Map<String, dynamic>);
    }

    throw ApiException(message: 'Failed to create product');
  }

  Future<ProductModel> updateProduct(
    String id,
    Map<String, dynamic> updates,
  ) async {
    final response = await _apiClient.put(
      '${ApiEndpoints.products}/$id',
      body: updates,
    );

    if (response is Map<String, dynamic>) {
      final data = response['data'] ?? response;
      return ProductModel.fromJson(data as Map<String, dynamic>);
    }

    throw ApiException(message: 'Failed to update product');
  }

  Future<void> deleteProduct(String id) async {
    await _apiClient.delete('${ApiEndpoints.products}/$id');
  }
}
