import '../core/network/api_client.dart';

class ProductService {
  final ApiClient _apiClient = ApiClient();

  Future<List<Map<String, dynamic>>> getProducts() async {
    final response = await _apiClient.get('/products');

    print('PRODUCT API RESPONSE: $response');
    print('PRODUCT API DATA: ${response['data']}');
    print('PRODUCT API DATA TYPE: ${response['data'].runtimeType}');

    final data = response['data'];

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

    final data = response['data'];

    if (data is! Map) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid product response from server.',
      );
    }

    return Map<String, dynamic>.from(data);
  }
}