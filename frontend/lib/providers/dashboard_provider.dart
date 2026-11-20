import 'package:flutter/foundation.dart';
import '../models/customer_model.dart';
import '../models/daily_book_model.dart';
import '../models/expense_model.dart';
import '../models/inventory_model.dart';
import '../models/sale_model.dart';
import '../repositories/customer_repository.dart';
import '../repositories/inventory_repository.dart';
import '../repositories/operations_repository.dart';
import '../repositories/sale_repository.dart';

class DashboardMetrics {
  final double totalSales;
  final double cashSales;
  final double upiSales;
  final double creditSales;
  final double totalCollections;
  final double cashReceived;
  final double upiReceived;
  final double bankReceived;
  final double otherReceived;
  final double totalExpenses;
  final double totalOutstanding;
  final int totalCustomers;
  final int lowStockCount;
  final int negativeStockCount;

  // Today's live metrics
  final double todaySales;
  final double todayCashSales;
  final double todayUpiSales;
  final double todayCreditSales;
  final int todaySalesCount;
  final double todayCollections;
  final double todayCashReceived;
  final double todayUpiReceived;
  final double todayBankReceived;
  final double todayOtherReceived;
  final double todayExpenses;

  DashboardMetrics({
    required this.totalSales,
    required this.cashSales,
    required this.upiSales,
    required this.creditSales,
    required this.totalCollections,
    required this.cashReceived,
    required this.upiReceived,
    required this.bankReceived,
    required this.otherReceived,
    required this.totalExpenses,
    required this.totalOutstanding,
    required this.totalCustomers,
    required this.lowStockCount,
    required this.negativeStockCount,
    required this.todaySales,
    required this.todayCashSales,
    required this.todayUpiSales,
    required this.todayCreditSales,
    required this.todaySalesCount,
    required this.todayCollections,
    required this.todayCashReceived,
    required this.todayUpiReceived,
    required this.todayBankReceived,
    required this.todayOtherReceived,
    required this.todayExpenses,
  });

  factory DashboardMetrics.empty() {
    return DashboardMetrics(
      totalSales: 0.0,
      cashSales: 0.0,
      upiSales: 0.0,
      creditSales: 0.0,
      totalCollections: 0.0,
      cashReceived: 0.0,
      upiReceived: 0.0,
      bankReceived: 0.0,
      otherReceived: 0.0,
      totalExpenses: 0.0,
      totalOutstanding: 0.0,
      totalCustomers: 0,
      lowStockCount: 0,
      negativeStockCount: 0,
      todaySales: 0.0,
      todayCashSales: 0.0,
      todayUpiSales: 0.0,
      todayCreditSales: 0.0,
      todaySalesCount: 0,
      todayCollections: 0.0,
      todayCashReceived: 0.0,
      todayUpiReceived: 0.0,
      todayBankReceived: 0.0,
      todayOtherReceived: 0.0,
      todayExpenses: 0.0,
    );
  }
}

class DashboardProvider extends ChangeNotifier {
  final OperationsRepository _operationsRepository;
  final CustomerRepository _customerRepository;
  final SaleRepository _saleRepository;
  final InventoryRepository _inventoryRepository;

  bool _isLoading = false;
  String? _errorMessage;
  DashboardMetrics _metrics = DashboardMetrics.empty();
  List<SaleModel> _recentSales = [];
  List<InventoryModel> _stockAlerts = [];
  List<DailyBookModel> _dailyBooks = [];

  DashboardProvider({
    required OperationsRepository operationsRepository,
    required CustomerRepository customerRepository,
    required SaleRepository saleRepository,
    required InventoryRepository inventoryRepository,
  })  : _operationsRepository = operationsRepository,
        _customerRepository = customerRepository,
        _saleRepository = saleRepository,
        _inventoryRepository = inventoryRepository;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  DashboardMetrics get metrics => _metrics;
  List<SaleModel> get recentSales => _recentSales;
  List<InventoryModel> get stockAlerts => _stockAlerts;
  List<DailyBookModel> get dailyBooks => _dailyBooks;

  Future<void> loadDashboard({String? branchId}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _operationsRepository.getDailyBooks(branchId: branchId),
        _customerRepository.getCustomers(),
        _saleRepository.getSales(),
        _inventoryRepository.getInventory(branchId: branchId),
        _operationsRepository.getExpenses(branchId: branchId),
      ]);

      final dailyBooksList = results[0] as List<DailyBookModel>;
      final customersList = results[1] as List<CustomerModel>;
      final salesList = results[2] as List<SaleModel>;
      final inventoryList = results[3] as List<InventoryModel>;
      final expensesList = results[4] as List<ExpenseModel>;

      _dailyBooks = dailyBooksList;

      // Filter sales by branch if specific branch selected
      var filteredSales = salesList;
      if (branchId != null && branchId.isNotEmpty && branchId != 'all') {
        filteredSales = salesList
            .where((s) => s.sellingBranchId == branchId || s.fulfillmentBranchId == branchId)
            .toList();
      }

      filteredSales.sort((a, b) => b.saleDate.compareTo(a.saleDate));
      _recentSales = filteredSales.take(6).toList();

      // Stock alerts: negative stock or stock <= 5
      _stockAlerts = inventoryList
          .where((i) => i.availableQuantity <= 5)
          .toList()
        ..sort((a, b) => a.availableQuantity.compareTo(b.availableQuantity));

      // Metrics calculation from authoritative real backend data
      double totalSales = 0.0;
      double cashSales = 0.0;
      double upiSales = 0.0;
      double creditSales = 0.0;
      double totalCollections = 0.0;
      double cashReceived = 0.0;
      double upiReceived = 0.0;
      double bankReceived = 0.0;
      double otherReceived = 0.0;
      double totalExpenses = 0.0;

      for (final book in dailyBooksList) {
        totalSales += book.totalSales;
        cashSales += book.effectiveCashSales;
        upiSales += book.effectiveUpiSales;
        creditSales += book.effectiveCreditSales;
        totalCollections += book.totalCollections;
        cashReceived += book.cashReceived;
        upiReceived += book.upiReceived;
        bankReceived += book.bankReceived;
        otherReceived += book.otherReceived;
        totalExpenses += book.totalExpenses;
      }

      // Customer outstanding is common across all branches
      double totalOutstanding = 0.0;
      for (final cust in customersList) {
        totalOutstanding += cust.outstanding;
      }

      final lowStockCount = inventoryList.where((i) => i.availableQuantity >= 0 && i.availableQuantity <= 5).length;
      final negativeStockCount = inventoryList.where((i) => i.availableQuantity < 0).length;

      // Today's metrics (branch-scoped, from authoritative sales + daily books)
      bool isSameDay(DateTime d) {
        final ld = d.toLocal();
        final localNow = DateTime.now();
        return ld.year == localNow.year &&
            ld.month == localNow.month &&
            ld.day == localNow.day;
      }

      double todaySales = 0.0;
      double todayCashSales = 0.0;
      double todayUpiSales = 0.0;
      double todayCreditSales = 0.0;
      int todaySalesCount = 0;

      for (final sale in filteredSales) {
        if (!isSameDay(sale.saleDate)) continue;
        todaySales += sale.totalAmount;
        todaySalesCount++;
        switch (sale.paymentType.toLowerCase()) {
          case 'upi':
            todayUpiSales += sale.totalAmount;
            break;
          case 'credit':
          case 'cod':
            todayCreditSales += sale.totalAmount;
            break;
          default:
            // cash and anything else count as cash
            todayCashSales += sale.totalAmount;
        }
      }

      double todayCashReceived = 0.0;
      double todayUpiReceived = 0.0;
      double todayBankReceived = 0.0;
      double todayOtherReceived = 0.0;
      double todayExpenses = 0.0;

      for (final exp in expensesList) {
        if (!isSameDay(exp.expenseDate)) continue;
        todayExpenses += exp.amount;
      }

      for (final book in dailyBooksList) {
        if (!isSameDay(book.bookDate)) continue;
        todayCashReceived += book.cashReceived;
        todayUpiReceived += book.upiReceived;
        todayBankReceived += book.bankReceived;
        todayOtherReceived += book.otherReceived;
        if (todayExpenses == 0.0) {
          todayExpenses += book.totalExpenses;
        }
      }

      if (totalExpenses == 0.0 && expensesList.isNotEmpty) {
        totalExpenses = expensesList.fold<double>(0.0, (sum, e) => sum + e.amount);
      }

      final todayCollections =
          todayCashReceived + todayUpiReceived + todayBankReceived + todayOtherReceived;

      _metrics = DashboardMetrics(
        totalSales: totalSales,
        cashSales: cashSales,
        upiSales: upiSales,
        creditSales: creditSales,
        totalCollections: totalCollections,
        cashReceived: cashReceived,
        upiReceived: upiReceived,
        bankReceived: bankReceived,
        otherReceived: otherReceived,
        totalExpenses: totalExpenses,
        totalOutstanding: totalOutstanding,
        totalCustomers: customersList.length,
        lowStockCount: lowStockCount,
        negativeStockCount: negativeStockCount,
        todaySales: todaySales,
        todayCashSales: todayCashSales,
        todayUpiSales: todayUpiSales,
        todayCreditSales: todayCreditSales,
        todaySalesCount: todaySalesCount,
        todayCollections: todayCollections,
        todayCashReceived: todayCashReceived,
        todayUpiReceived: todayUpiReceived,
        todayBankReceived: todayBankReceived,
        todayOtherReceived: todayOtherReceived,
        todayExpenses: todayExpenses,
      );

      _isLoading = false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
    }

    notifyListeners();
  }
}
