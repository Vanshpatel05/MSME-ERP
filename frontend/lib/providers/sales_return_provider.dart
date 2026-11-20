import 'package:flutter/foundation.dart';
import '../models/sale_model.dart';
import '../models/sales_return_model.dart';
import '../repositories/sale_repository.dart';
import '../repositories/sales_return_repository.dart';

class SalesReturnProvider extends ChangeNotifier {
  final SalesReturnRepository _salesReturnRepository;
  final SaleRepository _saleRepository;

  List<SalesReturnModel> _returnsHistory = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<SaleModel> _searchResults = [];
  bool _isSearching = false;

  ReturnableSaleModel? _currentReturnableSale;
  bool _isLoadingReturnable = false;
  bool _isSubmitting = false;

  SalesReturnProvider({
    required SalesReturnRepository salesReturnRepository,
    required SaleRepository saleRepository,
  })  : _salesReturnRepository = salesReturnRepository,
        _saleRepository = saleRepository;

  List<SalesReturnModel> get returnsHistory => _returnsHistory;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<SaleModel> get searchResults => _searchResults;
  bool get isSearching => _isSearching;

  ReturnableSaleModel? get currentReturnableSale => _currentReturnableSale;
  bool get isLoadingReturnable => _isLoadingReturnable;
  bool get isSubmitting => _isSubmitting;

  Future<void> loadReturnsHistory() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _returnsHistory = await _salesReturnRepository.getSalesReturns();
      _isLoading = false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  Future<void> searchSalesForReturn(
    String query, {
    DateTime? date,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    _isSearching = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _searchResults = await _saleRepository.searchSales(
        query,
        date: date,
        startDate: startDate,
        endDate: endDate,
      );
      _isSearching = false;
    } catch (e) {
      _isSearching = false;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  Future<void> loadRecentSales() async {
    _isSearching = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _searchResults = await _saleRepository.searchSales('');
      _isSearching = false;
    } catch (e) {
      _isSearching = false;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  void clearSelectedSale() {
    _currentReturnableSale = null;
    _errorMessage = null;
    notifyListeners();
  }

  void clearSearchResults() {
    _searchResults = [];
    notifyListeners();
  }

  Future<void> loadReturnableSale(String saleId) async {
    _isLoadingReturnable = true;
    _errorMessage = null;
    _currentReturnableSale = null;
    notifyListeners();

    try {
      _currentReturnableSale = await _salesReturnRepository.getReturnableSale(saleId);
      _isLoadingReturnable = false;
    } catch (e) {
      _isLoadingReturnable = false;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  Future<SalesReturnModel> submitReturn({
    required String originalSaleId,
    required String returnBranchId,
    required DateTime returnDate,
    required List<Map<String, dynamic>> items,
    String refundMode = 'none',
    String? notes,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _salesReturnRepository.createSalesReturn(
        originalSaleId: originalSaleId,
        returnBranchId: returnBranchId,
        returnDate: returnDate,
        items: items,
        refundMode: refundMode,
        notes: notes,
      );

      _returnsHistory.insert(0, res);
      _isSubmitting = false;
      notifyListeners();
      return res;
    } catch (e) {
      _isSubmitting = false;
      _errorMessage = e.toString();
      notifyListeners();
      rethrow;
    }
  }
}
