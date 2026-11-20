import 'package:flutter/foundation.dart';
import '../models/payment_model.dart';
import '../models/sale_model.dart';
import '../repositories/payment_repository.dart';
import '../repositories/sale_repository.dart';

class SaleProvider extends ChangeNotifier {
  final SaleRepository _saleRepository;
  final PaymentRepository _paymentRepository;

  List<SaleModel> _sales = [];
  bool _isLoading = false;
  String? _errorMessage;
  String _searchQuery = '';

  String? _paymentStatusFilter; // 'paid', 'partial', 'pending', or null
  String? _paymentTypeFilter; // 'cash', 'credit', 'cod', or null
  DateTime? _dateFilter;

  SaleModel? _selectedSale;
  bool _isDetailLoading = false;
  bool _isSubmitting = false;

  SaleProvider({
    required SaleRepository saleRepository,
    required PaymentRepository paymentRepository,
  })  : _saleRepository = saleRepository,
        _paymentRepository = paymentRepository;

  List<SaleModel> get sales {
    return _sales.where((s) {
      final matchesQuery = _searchQuery.isEmpty ||
          s.invoiceNumber.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (s.effectiveCustomerName.toLowerCase().contains(_searchQuery.toLowerCase())) ||
          (s.customerPhone != null && s.customerPhone!.contains(_searchQuery));

      final matchesStatus = _paymentStatusFilter == null ||
          _paymentStatusFilter!.isEmpty ||
          s.paymentStatus.toLowerCase() == _paymentStatusFilter!.toLowerCase();

      final matchesType = _paymentTypeFilter == null ||
          _paymentTypeFilter!.isEmpty ||
          s.paymentType.toLowerCase() == _paymentTypeFilter!.toLowerCase();

      final matchesDate = _dateFilter == null || _isSameDay(s.saleDate, _dateFilter!);

      return matchesQuery && matchesStatus && matchesType && matchesDate;
    }).toList();
  }

  static bool _isSameDay(DateTime a, DateTime b) {
    final localA = a.toLocal();
    final localB = b.toLocal();
    return localA.year == localB.year &&
        localA.month == localB.month &&
        localA.day == localB.day;
  }

  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  SaleModel? get selectedSale => _selectedSale;
  bool get isDetailLoading => _isDetailLoading;
  String? get paymentStatusFilter => _paymentStatusFilter;
  String? get paymentTypeFilter => _paymentTypeFilter;
  DateTime? get dateFilter => _dateFilter;
  String get searchQuery => _searchQuery;

  void setSearchQuery(String q) {
    _searchQuery = q;
    notifyListeners();
  }

  void setPaymentStatusFilter(String? s) {
    _paymentStatusFilter = s;
    notifyListeners();
  }

  void setPaymentTypeFilter(String? t) {
    _paymentTypeFilter = t;
    notifyListeners();
  }

  void setDateFilter(DateTime? d) {
    _dateFilter = d;
    notifyListeners();
  }

  Future<void> loadSales({String? branchId}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final allSales = await _saleRepository.getSales();
      if (branchId != null && branchId.isNotEmpty && branchId != 'all') {
        _sales = allSales
            .where((s) => s.sellingBranchId == branchId || s.fulfillmentBranchId == branchId)
            .toList();
      } else {
        _sales = allSales;
      }
      _isLoading = false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  Future<void> loadSaleDetail(String saleId) async {
    _isDetailLoading = true;
    notifyListeners();

    try {
      _selectedSale = await _saleRepository.getSaleById(saleId);
      _isDetailLoading = false;
    } catch (e) {
      _isDetailLoading = false;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  Future<SaleModel> createSale({
    required Map<String, dynamic> saleData,
    required List<Map<String, dynamic>> items,
    Map<String, dynamic>? paymentData,
  }) async {
    if (_isSubmitting) {
      throw Exception('Sale creation is already in progress');
    }

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final createdSale = await _saleRepository.createSale(
        saleData: saleData,
        items: items,
        paymentData: paymentData,
      );

      _sales.insert(0, createdSale);
      _selectedSale = createdSale;
      _isSubmitting = false;
      notifyListeners();
      return createdSale;
    } catch (e) {
      _isSubmitting = false;
      _errorMessage = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<PaymentModel> receivePayment({
    required String saleId,
    required double amount,
    required String paymentMode,
    required DateTime paymentDate,
    required String branchId,
    String? referenceNumber,
    String? notes,
  }) async {
    try {
      final payment = await _paymentRepository.receivePayment(
        saleId: saleId,
        amount: amount,
        paymentMode: paymentMode,
        paymentDate: paymentDate,
        branchId: branchId,
        referenceNumber: referenceNumber,
        notes: notes,
      );

      // Refresh the current sale details
      await loadSaleDetail(saleId);
      return payment;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      rethrow;
    }
  }
}
