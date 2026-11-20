import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';

class ProductService {
  final ApiClient _apiClient = ApiClient();

  Future<List<Map<String, dynamic>>> getProducts() async {
    final response = await _apiClient.get('/products');

    final data = response is List ? response : (response is Map && response.containsKey('data') ? response['data'] : response);

    if (data is! List) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid product response from server.',
      );
    }

    return data
        .whereType<Map>()
        .map(
          (product) => Map<String, dynamic>.from(product),
        )
        .toList();
  }

  Future<Map<String, dynamic>> getProductById(
    String productId,
  ) async {
    if (productId.trim().isEmpty) {
      throw ApiException(
        statusCode: 400,
        message: 'Product ID is required.',
      );
    }

    final response = await _apiClient.get(
      '/products/$productId',
    );

    final data = (response is Map && response.containsKey('data')) ? response['data'] : response;

    if (data is! Map) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid product response from server.',
      );
    }

    return Map<String, dynamic>.from(data);
  }
}
