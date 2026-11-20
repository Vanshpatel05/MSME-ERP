import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../models/daily_book_model.dart';
import '../models/expense_model.dart';
import '../models/labour_model.dart';
import '../models/labour_transaction_model.dart';
import '../models/purchase_model.dart';
import '../models/stock_receipt_model.dart';
import '../models/stock_transfer_model.dart';
import '../models/supplier_model.dart';

class OperationsRepository {
  final ApiClient _apiClient;

  OperationsRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  // ----------------------------------------------------
  // SUPPLIERS
  // ----------------------------------------------------
  Future<List<SupplierModel>> getSuppliers() async {
    final response = await _apiClient.get(ApiEndpoints.suppliers);

    List<dynamic> list;
    if (response is List) {
      list = response;
    } else if (response is Map && response['data'] is List) {
      list = response['data'] as List;
    } else {
      list = [];
    }

    return list
        .map((e) => SupplierModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<SupplierModel> createSupplier({
    required String name,
    String? supplierCode,
    String? phone,
    String? address,
    String? email,
    String? gstNumber,
    String? pan,
    double openingBalance = 0.0,
    String? notes,
  }) async {
    final code = supplierCode != null && supplierCode.trim().isNotEmpty
        ? supplierCode.trim()
        : 'SUP-${DateTime.now().millisecondsSinceEpoch}';

    final payload = <String, dynamic>{
      'supplierCode': code,
      'name': name.trim(),
      'status': 'active',
      'openingBalance': openingBalance,
    };

    if (phone != null && phone.trim().isNotEmpty) payload['phone'] = phone.trim();
    if (address != null && address.trim().isNotEmpty) payload['address'] = address.trim();
    if (email != null && email.trim().isNotEmpty) payload['email'] = email.trim();
    if (gstNumber != null && gstNumber.trim().isNotEmpty) payload['gstNumber'] = gstNumber.trim();
    if (pan != null && pan.trim().isNotEmpty) payload['pan'] = pan.trim();
    if (notes != null && notes.trim().isNotEmpty) payload['notes'] = notes.trim();

    final response = await _apiClient.post(ApiEndpoints.suppliers, body: payload);

    if (response is Map<String, dynamic>) {
      final data = response['data'] ?? response;
      return SupplierModel.fromJson(data as Map<String, dynamic>);
    }

    throw ApiException(message: 'Failed to create supplier');
  }

  // ----------------------------------------------------
  // PURCHASES
  // ----------------------------------------------------
  Future<List<PurchaseModel>> getPurchases({String? branchId}) async {
    final endpoint = (branchId != null && branchId.isNotEmpty && branchId != 'all')
        ? '${ApiEndpoints.purchases}/branch/$branchId'
        : ApiEndpoints.purchases;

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
        .map((e) => PurchaseModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<PurchaseModel> createPurchase({
    required Map<String, dynamic> purchaseData,
    required List<Map<String, dynamic>> items,
  }) async {
    final payload = {
      'purchaseData': purchaseData,
      'items': items,
    };

    final response = await _apiClient.post(ApiEndpoints.purchases, body: payload);

    if (response is Map<String, dynamic> && response['success'] == true) {
      final data = response['data'] as Map<String, dynamic>;
      final purchaseJson = data['purchase'] as Map<String, dynamic>;
      return PurchaseModel.fromJson(purchaseJson);
    }

    throw ApiException(
      message: response?['message']?.toString() ?? 'Failed to create purchase',
    );
  }

  // ----------------------------------------------------
  // STOCK RECEIPTS
  // ----------------------------------------------------
  Future<List<StockReceiptModel>> getStockReceipts({String? branchId}) async {
    final endpoint = (branchId != null && branchId.isNotEmpty && branchId != 'all')
        ? '${ApiEndpoints.stockReceipts}/branch/$branchId'
        : ApiEndpoints.stockReceipts;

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
        .map((e) => StockReceiptModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ----------------------------------------------------
  // STOCK TRANSFERS
  // ----------------------------------------------------
  Future<List<StockTransferModel>> getStockTransfers({String? branchId}) async {
    final endpoint = (branchId != null && branchId.isNotEmpty && branchId != 'all')
        ? '${ApiEndpoints.stockTransfers}/branch/$branchId'
        : ApiEndpoints.stockTransfers;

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
        .map((e) => StockTransferModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<StockTransferModel> createStockTransfer({
    required String sourceBranchId,
    required String destinationBranchId,
    required DateTime transferDate,
    required List<Map<String, dynamic>> items,
  }) async {
    final payload = {
      'transferData': {
        'sourceBranchId': sourceBranchId,
        'destinationBranchId': destinationBranchId,
        'transferDate': transferDate.toIso8601String(),
      },
      'items': items,
    };

    final response = await _apiClient.post(ApiEndpoints.stockTransfers, body: payload);

    if (response is Map<String, dynamic> && response['success'] == true) {
      final data = response['data'] as Map<String, dynamic>;
      final transferJson = data['stockTransfer'] is Map
          ? data['stockTransfer'] as Map<String, dynamic>
          : data;
      return StockTransferModel.fromJson(transferJson);
    }

    throw ApiException(
      message: response?['message']?.toString() ?? 'Failed to execute stock transfer',
    );
  }

  // ----------------------------------------------------
  // ACCEPT STOCK TRANSFER
  // ----------------------------------------------------
  Future<StockTransferModel> acceptStockTransfer(String transferId) async {
    final response = await _apiClient.post('${ApiEndpoints.stockTransfers}/$transferId/accept');

    if (response is Map<String, dynamic> && response['success'] == true) {
      final data = response['data'] as Map<String, dynamic>;
      final transferJson = data['stockTransfer'] is Map
          ? data['stockTransfer'] as Map<String, dynamic>
          : data;
      return StockTransferModel.fromJson(transferJson);
    }

    throw ApiException(
      message: response?['message']?.toString() ?? 'Failed to accept stock transfer',
    );
  }

  // ----------------------------------------------------
  // EXPENSES
  // ----------------------------------------------------
  Future<List<ExpenseModel>> getExpenses({String? branchId}) async {
    final endpoint = (branchId != null && branchId.isNotEmpty && branchId != 'all')
        ? '${ApiEndpoints.expenses}/branch/$branchId'
        : ApiEndpoints.expenses;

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
        .map((e) => ExpenseModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ExpenseModel> createExpense({
    required String branchId,
    required DateTime expenseDate,
    required String expenseCategory,
    required double amount,
    required String paymentMode,
  }) async {
    final payload = {
      'branchId': branchId,
      'expenseDate': expenseDate.toIso8601String(),
      'expenseCategory': expenseCategory.trim(),
      'amount': amount,
      'paymentMode': paymentMode,
    };

    final response = await _apiClient.post(ApiEndpoints.expenses, body: payload);

    if (response is Map<String, dynamic> && response['success'] == true) {
      final data = response['data'] as Map<String, dynamic>;
      return ExpenseModel.fromJson(data);
    }

    throw ApiException(
      message: response?['message']?.toString() ?? 'Failed to create expense',
    );
  }

  Future<void> deleteExpense(String expenseId) async {
    final response = await _apiClient.delete(
      '${ApiEndpoints.expenses}/$expenseId',
    );

    if (response is Map<String, dynamic> && response['success'] == true) {
      return;
    }

    throw ApiException(
      message: response?['message']?.toString() ?? 'Failed to delete expense',
    );
  }

  // ----------------------------------------------------
  // LABOUR & LABOUR TRANSACTIONS
  // ----------------------------------------------------
  Future<List<LabourModel>> getLabours({String? branchId}) async {
    final endpoint = (branchId != null && branchId.isNotEmpty && branchId != 'all')
        ? '${ApiEndpoints.labour}/branch/$branchId'
        : ApiEndpoints.labour;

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
        .map((e) => LabourModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<LabourModel> createLabour({
    required String branchId,
    required String name,
    String? phone,
    String labourType = 'General',
    double dailyRate = 0.0,
    String? notes,
  }) async {
    final payload = {
      'branchId': branchId,
      'name': name.trim(),
      'labourType': labourType.trim(),
      'status': 'active',
      'dailyRate': dailyRate,
    };
    if (phone != null && phone.trim().isNotEmpty) payload['phone'] = phone.trim();
    if (notes != null && notes.trim().isNotEmpty) payload['notes'] = notes.trim();

    final response = await _apiClient.post(ApiEndpoints.labour, body: payload);

    if (response is Map<String, dynamic>) {
      final data = response['data'] ?? response;
      return LabourModel.fromJson(data as Map<String, dynamic>);
    }

    throw ApiException(message: 'Failed to create labour record');
  }

  Future<List<LabourTransactionModel>> getLabourTransactions({String? labourId}) async {
    final endpoint = (labourId != null && labourId.isNotEmpty)
        ? '${ApiEndpoints.labourTransactions}/labour/$labourId'
        : ApiEndpoints.labourTransactions;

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
        .map((e) => LabourTransactionModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<LabourTransactionModel> createLabourTransaction({
    required String labourId,
    required DateTime transactionDate,
    required String transactionType, // 'earning' or 'withdrawal'
    required double amount,
    String? notes,
  }) async {
    final payload = {
      'labourId': labourId,
      'transactionDate': transactionDate.toIso8601String(),
      'transactionType': transactionType,
      'amount': amount,
    };
    if (notes != null && notes.trim().isNotEmpty) {
      payload['notes'] = notes.trim();
    }

    final response = await _apiClient.post(
      ApiEndpoints.labourTransactions,
      body: payload,
    );

    if (response is Map<String, dynamic> && response['success'] == true) {
      final data = response['data'] as Map<String, dynamic>;
      final txJson = data['labourTransaction'] is Map
          ? data['labourTransaction'] as Map<String, dynamic>
          : data;
      return LabourTransactionModel.fromJson(txJson);
    }

    throw ApiException(
      message: response?['message']?.toString() ?? 'Failed to create labour transaction',
    );
  }

  Future<void> deleteLabourTransaction(String transactionId) async {
    final response = await _apiClient.delete(
      '${ApiEndpoints.labourTransactions}/$transactionId',
    );

    if (response is Map<String, dynamic> && response['success'] == true) {
      return;
    }

    throw ApiException(
      message: response?['message']?.toString() ??
          'Failed to delete labour transaction',
    );
  }

  Future<List<DailyBookModel>> getDailyBooks({
    String? branchId,
    DateTime? date,
  }) async {
    final queryParams = <String, String>{};
    if (branchId != null && branchId.isNotEmpty && branchId != 'all') {
      queryParams['branchId'] = branchId;
    }
    if (date != null) {
      queryParams['date'] = date.toIso8601String();
    }

    final response = await _apiClient.get(
      ApiEndpoints.dailyBooks,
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
        .map((e) => DailyBookModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
