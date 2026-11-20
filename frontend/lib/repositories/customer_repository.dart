import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../models/customer_ledger_model.dart';
import '../models/customer_model.dart';
import '../models/customer_site_model.dart';

class CustomerRepository {
  final ApiClient _apiClient;

  CustomerRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  Future<List<CustomerModel>> getCustomers() async {
    final response = await _apiClient.get(ApiEndpoints.customers);

    List<dynamic> list;
    if (response is List) {
      list = response;
    } else if (response is Map && response['data'] is List) {
      list = response['data'] as List;
    } else {
      list = [];
    }

    final seen = <String>{};
    return list
        .map((e) => CustomerModel.fromJson(e as Map<String, dynamic>))
        .where((c) => c.id.isNotEmpty && seen.add(c.id))
        .toList();
  }

  Future<CustomerModel> getCustomerById(String customerId) async {
    final response = await _apiClient.get('${ApiEndpoints.customers}/$customerId');

    if (response is Map<String, dynamic>) {
      final data = response['data'] ?? response;
      return CustomerModel.fromJson(data as Map<String, dynamic>);
    }

    throw ApiException(message: 'Invalid customer response from server');
  }

  Future<CustomerModel> createCustomer({
    required String name,
    required String customerType,
    String? phone,
    String? address,
    String? customerCode,
    double creditLimit = 0.0,
    double openingBalance = 0.0,
    String openingBalanceType = 'debit',
    String? notes,
  }) async {
    final code = customerCode != null && customerCode.trim().isNotEmpty
        ? customerCode.trim()
        : 'DCD-CUST-${DateTime.now().millisecondsSinceEpoch}';

    final payload = <String, dynamic>{
      'customerCode': code,
      'name': name.trim(),
      'customerType': customerType.trim(),
      'status': 'active',
      'creditLimit': creditLimit,
      'openingBalance': openingBalance,
      'openingBalanceType': openingBalanceType,
    };

    if (phone != null && phone.trim().isNotEmpty) {
      payload['phone'] = phone.trim();
    }
    if (address != null && address.trim().isNotEmpty) {
      payload['address'] = address.trim();
    }
    if (notes != null && notes.trim().isNotEmpty) {
      payload['notes'] = notes.trim();
    }

    final response = await _apiClient.post(
      ApiEndpoints.customers,
      body: payload,
    );

    if (response is Map<String, dynamic>) {
      final data = response['data'] ?? response;
      return CustomerModel.fromJson(data as Map<String, dynamic>);
    }

    throw ApiException(message: 'Failed to parse created customer');
  }

  Future<CustomerModel> updateCustomer(
    String customerId,
    Map<String, dynamic> updates,
  ) async {
    final response = await _apiClient.put(
      '${ApiEndpoints.customers}/$customerId',
      body: updates,
    );

    if (response is Map<String, dynamic>) {
      final data = response['data'] ?? response;
      return CustomerModel.fromJson(data as Map<String, dynamic>);
    }

    throw ApiException(message: 'Failed to update customer');
  }

  Future<List<CustomerLedgerModel>> getCustomerLedger(String customerId) async {
    final response = await _apiClient.get(
      '${ApiEndpoints.customerLedger}/customer/$customerId',
    );

    List<dynamic> list;
    if (response is List) {
      list = response;
    } else if (response is Map && response['data'] is List) {
      list = response['data'] as List;
    } else {
      list = [];
    }

    final entries = list
        .map((e) => CustomerLedgerModel.fromJson(e as Map<String, dynamic>))
        .toList();

    // Sort chronologically ascending to calculate running balance accurately
    entries.sort((a, b) => a.transactionDate.compareTo(b.transactionDate));
    double balance = 0.0;
    for (final entry in entries) {
      balance += (entry.debit - entry.credit);
      entry.runningBalance = balance;
    }

    return entries;
  }

  Future<List<CustomerSiteModel>> getCustomerSites(String customerId) async {
    final response = await _apiClient.get(
      '${ApiEndpoints.customerSites}/customer/$customerId',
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
        .map((e) => CustomerSiteModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<CustomerSiteModel>> getAllCustomerSites() async {
    final response = await _apiClient.get(ApiEndpoints.customerSites);

    List<dynamic> list;
    if (response is List) {
      list = response;
    } else if (response is Map && response['data'] is List) {
      list = response['data'] as List;
    } else {
      list = [];
    }

    return list
        .map((e) => CustomerSiteModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<CustomerSiteModel> createCustomerSite({
    required String customerId,
    required String siteName,
    required String siteAddress,
    String? siteCode,
    String? contactPerson,
    String? contactPhone,
    String? notes,
  }) async {
    final code = siteCode != null && siteCode.trim().isNotEmpty
        ? siteCode.trim()
        : 'SITE-${DateTime.now().millisecondsSinceEpoch}';

    final payload = <String, dynamic>{
      'siteCode': code,
      'customerId': customerId,
      'siteName': siteName.trim(),
      'siteAddress': siteAddress.trim(),
      'status': 'active',
    };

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
      ApiEndpoints.customerSites,
      body: payload,
    );

    if (response is Map<String, dynamic>) {
      final data = response['data'] ?? response;
      return CustomerSiteModel.fromJson(data as Map<String, dynamic>);
    }

    throw ApiException(message: 'Failed to create customer site');
  }

  Future<void> deleteCustomerSite(String siteId) async {
    await _apiClient.delete('${ApiEndpoints.customerSites}/$siteId');
  }
}
