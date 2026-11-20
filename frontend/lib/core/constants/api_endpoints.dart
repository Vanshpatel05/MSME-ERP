import 'package:flutter/foundation.dart';

class ApiEndpoints {
  // Base URL: defaults to 127.0.0.1:5000 on desktop/web,
  // 10.0.2.2:5000 on Android emulator, or can be overridden.
  static String get baseUrl {
    const customUrl = String.fromEnvironment('API_BASE_URL');
    if (customUrl.isNotEmpty) return customUrl;

    if (kIsWeb) return 'http://127.0.0.1:5000/api';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'http://10.0.2.2:5000/api';
      default:
        return 'http://127.0.0.1:5000/api';
    }
  }

  // Auth
  static const String login = '/auth/login';

  // Branches
  static const String branches = '/branches';

  // Customers
  static const String customers = '/customers';
  static const String customerLedger = '/customer-ledger';
  static const String customerSites = '/customer-sites';

  // Products
  static const String products = '/products';

  // Sales & Orders
  static const String sales = '/sales';
  static const String searchSales = '/sales/search';
  static const String salesReturns = '/sales-returns';
  static const String orders = '/orders';
  static String deliverOrder(String id) => '/orders/$id/deliver';
  static String updateOrderStatus(String id) => '/orders/$id/status';

  // Payments
  static const String payments = '/payments';
  static const String receivePayment = '/payments/receive';

  // Inventory
  static const String inventory = '/inventory';
  static const String inventoryTransactions = '/inventory-transactions';

  // Purchases & Receipts & Transfers
  static const String purchases = '/purchases';
  static const String suppliers = '/suppliers';
  static const String stockReceipts = '/stock-receipts';
  static const String stockTransfers = '/stock-transfers';

  // Operations
  static const String expenses = '/expenses';
  static const String labour = '/labour';
  static const String labourTransactions = '/labour-transactions';
  static const String dailyBooks = '/daily-books';
  static const String users = '/users';
}
