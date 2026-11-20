import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';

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

    final data = response is List ? response : (response is Map && response.containsKey('data') ? response['data'] : response);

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

    final data = (response is Map && response.containsKey('data')) ? response['data'] : response;

    if (data is! Map) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid customer site response from server.',
      );
    }

    return Map<String, dynamic>.from(data);
  }

  Future<Map<String, dynamic>> createCustomerSite({
    String? siteCode,
    required String customerId,
    required String siteName,
    required String siteAddress,
    String? contactPerson,
    String? contactPhone,
    String? notes,
  }) async {
    final payload = <String, dynamic>{
      'customerId': customerId,
      'siteName': siteName,
      'siteAddress': siteAddress,
    };
    if (siteCode != null && siteCode.trim().isNotEmpty) {
      payload['siteCode'] = siteCode.trim();
    }
    if (contactPerson != null && contactPerson.trim().isNotEmpty) {
      payload['contactPerson'] = contactPerson.trim();
    }
    if (contactPhone != null && contactPhone.trim().isNotEmpty) {
      payload['contactPhone'] = contactPhone.trim();
    }
    if (notes != null && notes.trim().isNotEmpty) {
      payload['notes'] = notes.trim();
    }

    final response = await _apiClient.post(
      '/customer-sites',
      body: payload,
    );

    final data = (response is Map && response.containsKey('data')) ? response['data'] : response;

    if (data is! Map) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid customer site creation response from server.',
      );
    }

    return Map<String, dynamic>.from(data);
  }
}
