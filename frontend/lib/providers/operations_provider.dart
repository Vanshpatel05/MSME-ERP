import 'package:flutter/foundation.dart';
import '../models/daily_book_model.dart';
import '../models/expense_model.dart';
import '../models/labour_model.dart';
import '../models/labour_transaction_model.dart';
import '../models/order_model.dart';
import '../models/purchase_model.dart';
import '../models/stock_receipt_model.dart';
import '../models/stock_transfer_model.dart';
import '../models/supplier_model.dart';
import '../repositories/operations_repository.dart';
import '../repositories/order_repository.dart';

class OperationsProvider extends ChangeNotifier {
  final OperationsRepository _operationsRepository;
  final OrderRepository _orderRepository;

  bool _isLoading = false;
  String? _errorMessage;

  // Data lists
  List<SupplierModel> _suppliers = [];
  List<PurchaseModel> _purchases = [];
  List<StockReceiptModel> _stockReceipts = [];
  List<StockTransferModel> _stockTransfers = [];
  List<ExpenseModel> _expenses = [];
  List<LabourModel> _labours = [];
  List<LabourTransactionModel> _labourTransactions = [];
  List<DailyBookModel> _dailyBooks = [];
  List<OrderModel> _orders = [];

  OperationsProvider({
    required OperationsRepository operationsRepository,
    required OrderRepository orderRepository,
  })  : _operationsRepository = operationsRepository,
        _orderRepository = orderRepository;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<SupplierModel> get suppliers => _suppliers;
  List<PurchaseModel> get purchases => _purchases;
  List<StockReceiptModel> get stockReceipts => _stockReceipts;
  List<StockTransferModel> get stockTransfers => _stockTransfers;
  List<ExpenseModel> get expenses => _expenses;
  List<LabourModel> get labours => _labours;
  List<LabourTransactionModel> get labourTransactions => _labourTransactions;
  List<DailyBookModel> get dailyBooks => _dailyBooks;
  List<OrderModel> get orders => _orders;

  // ----------------------------------------------------
  // LOADERS
  // ----------------------------------------------------
  Future<void> loadSuppliers() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _suppliers = await _operationsRepository.getSuppliers();
      _isLoading = false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  Future<void> loadPurchases({String? branchId}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _purchases = await _operationsRepository.getPurchases(branchId: branchId);
      _isLoading = false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  Future<void> loadStockReceipts({String? branchId}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _stockReceipts = await _operationsRepository.getStockReceipts(branchId: branchId);
      _isLoading = false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  Future<void> loadStockTransfers({String? branchId}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _stockTransfers = await _operationsRepository.getStockTransfers(branchId: branchId);
      _isLoading = false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  Future<void> loadExpenses({String? branchId}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _expenses = await _operationsRepository.getExpenses(branchId: branchId);
      _isLoading = false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  Future<void> loadLabours({String? branchId}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _labours = await _operationsRepository.getLabours(branchId: branchId);
      _isLoading = false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  Future<void> loadLabourTransactions({String? labourId}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _labourTransactions = await _operationsRepository.getLabourTransactions(labourId: labourId);
      _isLoading = false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  Future<void> loadDailyBooks({String? branchId, DateTime? date}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _dailyBooks = await _operationsRepository.getDailyBooks(
        branchId: branchId,
        date: date,
      );
      _isLoading = false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  Future<void> loadOrders({String? branchId}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      if (branchId != null && branchId.isNotEmpty && branchId != 'all') {
        _orders = await _orderRepository.getOrdersByBranch(branchId);
      } else {
        _orders = await _orderRepository.getOrders();
      }
      _isLoading = false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  Future<OrderModel> markOrderDelivered(
    String orderId, {
    DateTime? actualDeliveryDate,
    String? notes,
  }) async {
    try {
      final updated = await _orderRepository.markAsDelivered(
        orderId,
        actualDeliveryDate: actualDeliveryDate,
        notes: notes,
      );
      final index = _orders.indexWhere((o) => o.id == orderId);
      if (index != -1) {
        _orders[index] = updated;
        notifyListeners();
      }
      return updated;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<OrderModel> updateOrderStatus(
    String orderId, {
    required String status,
    DateTime? actualDeliveryDate,
    String? notes,
  }) async {
    try {
      final updated = await _orderRepository.updateStatus(
        orderId,
        status: status,
        actualDeliveryDate: actualDeliveryDate,
        notes: notes,
      );
      final index = _orders.indexWhere((o) => o.id == orderId);
      if (index != -1) {
        _orders[index] = updated;
        notifyListeners();
      }
      return updated;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  // ----------------------------------------------------
  // MUTATIONS
  // ----------------------------------------------------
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
    final s = await _operationsRepository.createSupplier(
      name: name,
      supplierCode: supplierCode,
      phone: phone,
      address: address,
      email: email,
      gstNumber: gstNumber,
      pan: pan,
      openingBalance: openingBalance,
      notes: notes,
    );
    _suppliers.insert(0, s);
    notifyListeners();
    return s;
  }

  Future<PurchaseModel> createPurchase({
    required Map<String, dynamic> purchaseData,
    required List<Map<String, dynamic>> items,
  }) async {
    final p = await _operationsRepository.createPurchase(
      purchaseData: purchaseData,
      items: items,
    );
    _purchases.insert(0, p);
    notifyListeners();
    return p;
  }

  Future<StockTransferModel> createStockTransfer({
    required String sourceBranchId,
    required String destinationBranchId,
    required DateTime transferDate,
    required List<Map<String, dynamic>> items,
  }) async {
    final st = await _operationsRepository.createStockTransfer(
      sourceBranchId: sourceBranchId,
      destinationBranchId: destinationBranchId,
      transferDate: transferDate,
      items: items,
    );
    _stockTransfers.insert(0, st);
    notifyListeners();
    return st;
  }

  // ----------------------------------------------------
  // ACCEPT STOCK TRANSFER
  // ----------------------------------------------------
  Future<StockTransferModel> acceptStockTransfer(String transferId) async {
    final st = await _operationsRepository.acceptStockTransfer(transferId);
    final index = _stockTransfers.indexWhere((t) => t.id == transferId);
    if (index != -1) {
      _stockTransfers[index] = st;
    } else {
      _stockTransfers.insert(0, st);
    }
    notifyListeners();
    return st;
  }

  Future<ExpenseModel> createExpense({
    required String branchId,
    required DateTime expenseDate,
    required String expenseCategory,
    required double amount,
    required String paymentMode,
  }) async {
    final exp = await _operationsRepository.createExpense(
      branchId: branchId,
      expenseDate: expenseDate,
      expenseCategory: expenseCategory,
      amount: amount,
      paymentMode: paymentMode,
    );
    _expenses.insert(0, exp);
    notifyListeners();
    return exp;
  }

  Future<void> deleteExpense(String expenseId) async {
    try {
      await _operationsRepository.deleteExpense(expenseId);
      _expenses.removeWhere((e) => e.id == expenseId);
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<LabourModel> createLabour({
    required String branchId,
    required String name,
    String? phone,
    String labourType = 'General',
    double dailyRate = 0.0,
    String? notes,
  }) async {
    final lab = await _operationsRepository.createLabour(
      branchId: branchId,
      name: name,
      phone: phone,
      labourType: labourType,
      dailyRate: dailyRate,
      notes: notes,
    );
    _labours.insert(0, lab);
    notifyListeners();
    return lab;
  }

  Future<LabourTransactionModel> createLabourTransaction({
    required String labourId,
    required DateTime transactionDate,
    required String transactionType,
    required double amount,
    String? notes,
  }) async {
    final tx = await _operationsRepository.createLabourTransaction(
      labourId: labourId,
      transactionDate: transactionDate,
      transactionType: transactionType,
      amount: amount,
      notes: notes,
    );
    _labourTransactions.insert(0, tx);
    notifyListeners();
    return tx;
  }

  Future<void> deleteLabourTransaction(String transactionId) async {
    try {
      await _operationsRepository.deleteLabourTransaction(transactionId);
      _labourTransactions.removeWhere((t) => t.id == transactionId);
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      rethrow;
    }
  }
}
