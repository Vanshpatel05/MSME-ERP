import '../core/network/api_client.dart';

class CustomerSiteService {
  final ApiClient _apiClient = ApiClient();

  Future<List<Map<String, dynamic>>> getCustomerSites(
    String customerId,
  ) async {
    if (customerId.trim().isEmpty) {
      throw ApiException(
        statusCode: 400,
        message: 'Customer ID is required.',
      );
    }

    final response = await _apiClient.get(
      '/customer-sites/customer/$customerId',
    );

    final data = response['data'];

    if (data is! List) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid customer sites response from server.',
      );
    }

    return data
        .whereType<Map>()
        .map(
          (site) => Map<String, dynamic>.from(site),
        )
        .toList();
  }

  Future<Map<String, dynamic>> getCustomerSiteById(
    String siteId,
  ) async {
    if (siteId.trim().isEmpty) {
      throw ApiException(
        statusCode: 400,
        message: 'Customer site ID is required.',
      );
    }

    final response = await _apiClient.get(
      '/customer-sites/$siteId',
    );

    final data = response['data'];

    if (data is! Map) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid customer site response from server.',
      );
    }

    return Map<String, dynamic>.from(data);
  }

    Future<Map<String, dynamic>> createCustomerSite({
    required String siteCode,
    required String customerId,
    required String siteName,
    required String siteAddress,
    String? contactPerson,
    String? contactPhone,
    String? notes,
  }) async {
    final response = await _apiClient.post(
      '/customer-sites',
      body: {
        'siteCode': siteCode,
        'customerId': customerId,
        'siteName': siteName,
        'siteAddress': siteAddress,
        'contactPerson': contactPerson,
        'contactPhone': contactPhone,
        'notes': notes,
      },
    );

    final data = response['data'];

    if (data is! Map) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid customer site creation response from server.',
      );
    }

    return Map<String, dynamic>.from(data);
  }
}