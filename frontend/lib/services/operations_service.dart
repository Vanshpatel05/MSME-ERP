import '../core/network/api_client.dart';

class OperationsService {
  final ApiClient _apiClient = ApiClient();

  Future<List<Map<String, dynamic>>> _list(String endpoint) async {
    final response = await _apiClient.get(endpoint);
    final data = response['data'];
    if (data is! List) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid response from $endpoint.',
      );
    }
    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<Map<String, dynamic>> _create(
    String endpoint,
    Map<String, dynamic> body,
  ) async {
    return _apiClient.post(endpoint, body: body);
  }

  Future<Map<String, dynamic>> _update(
    String endpoint,
    Map<String, dynamic> body,
  ) async {
    return _apiClient.put(endpoint, body: body);
  }

  Future<Map<String, dynamic>> _delete(String endpoint) async {
    return _apiClient.delete(endpoint);
  }

  Future<List<Map<String, dynamic>>> getSuppliers() => _list('/suppliers');
  Future<List<Map<String, dynamic>>> getPurchases() => _list('/purchases');
  Future<List<Map<String, dynamic>>> getStockReceipts() =>
      _list('/stock-receipts');
  Future<List<Map<String, dynamic>>> getStockTransfers() =>
      _list('/stock-transfers');
  Future<List<Map<String, dynamic>>> getExpenses() => _list('/expenses');
  Future<List<Map<String, dynamic>>> getLabour() => _list('/labour');
  Future<List<Map<String, dynamic>>> getLabourTransactions() =>
      _list('/labour-transactions');
  Future<List<Map<String, dynamic>>> getDailyBooks() => _list('/daily-books');
  Future<List<Map<String, dynamic>>> getSalesReturns() =>
      _list('/sales-returns');

  Future<List<Map<String, dynamic>>> getPurchasesBySupplier(
    String supplierId,
  ) => _list('/purchases/supplier/$supplierId');

  Future<List<Map<String, dynamic>>> getPurchaseItems(String purchaseId) =>
      _list('/purchase-items/purchase/$purchaseId');

  Future<List<Map<String, dynamic>>> getStockReceiptItems(String receiptId) =>
      _list('/stock-receipt-items/receipt/$receiptId');

  Future<List<Map<String, dynamic>>> getStockReceiptsByPurchase(
    String purchaseId,
  ) => _list('/stock-receipts/purchase/$purchaseId');

  Future<List<Map<String, dynamic>>> getStockTransferItems(String transferId) =>
      _list('/stock-transfer-items/transfer/$transferId');

  Future<List<Map<String, dynamic>>> getReturnsByCustomer(String customerId) =>
      _list('/sales-returns/customer/$customerId');

  Future<Map<String, dynamic>> getSalesReturnById(String returnId) async {
    final response = await _apiClient.get('/sales-returns/$returnId');
    final data = response['data'];
    if (data is! Map) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid sales return response.',
      );
    }
    return Map<String, dynamic>.from(data);
  }

  Future<Map<String, dynamic>> getReturnableSale(String saleId) async {
    final response = await _apiClient.get(
      '/sales-returns/sale/$saleId/returnable',
    );
    final data = response['data'];
    if (data is! Map) {
      throw ApiException(
        statusCode: 500,
        message: 'Invalid returnable sale response.',
      );
    }
    return Map<String, dynamic>.from(data);
  }

  Future<Map<String, dynamic>> createSupplier(Map<String, dynamic> data) =>
      _create('/suppliers', data);

  Future<Map<String, dynamic>> updateSupplier(
    String id,
    Map<String, dynamic> data,
  ) => _update('/suppliers/$id', data);

  Future<Map<String, dynamic>> deleteSupplier(String id) =>
      _delete('/suppliers/$id');

  Future<Map<String, dynamic>> createPurchase({
    required Map<String, dynamic> purchaseData,
    required List<Map<String, dynamic>> items,
  }) => _create('/purchases', {'purchaseData': purchaseData, 'items': items});

  Future<Map<String, dynamic>> createStockReceipt({
    required Map<String, dynamic> receiptData,
    required List<Map<String, dynamic>> items,
  }) =>
      _create('/stock-receipts', {'receiptData': receiptData, 'items': items});

  Future<Map<String, dynamic>> createStockTransfer({
    required Map<String, dynamic> transferData,
    required List<Map<String, dynamic>> items,
  }) => _create('/stock-transfers', {
    'transferData': transferData,
    'items': items,
  });

  Future<Map<String, dynamic>> createExpense(Map<String, dynamic> data) =>
      _create('/expenses', data);

  Future<Map<String, dynamic>> updateExpense(
    String id,
    Map<String, dynamic> data,
  ) => _update('/expenses/$id', data);

  Future<Map<String, dynamic>> deleteExpense(String id) =>
      _delete('/expenses/$id');

  Future<Map<String, dynamic>> createLabour(Map<String, dynamic> data) =>
      _create('/labour', data);

  Future<Map<String, dynamic>> createLabourTransaction(
    Map<String, dynamic> data,
  ) => _create('/labour-transactions', {'transactionData': data});

  Future<Map<String, dynamic>> updateLabour(
    String id,
    Map<String, dynamic> data,
  ) => _update('/labour/$id', data);

  Future<Map<String, dynamic>> deleteLabour(String id) =>
      _delete('/labour/$id');

  Future<Map<String, dynamic>> createSalesReturn(Map<String, dynamic> data) =>
      _create('/sales-returns', data);
}
