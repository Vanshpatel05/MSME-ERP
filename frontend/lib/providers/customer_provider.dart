import 'package:flutter/foundation.dart';
import '../models/customer_ledger_model.dart';
import '../models/customer_model.dart';
import '../models/customer_site_model.dart';
import '../models/payment_model.dart';
import '../models/sale_model.dart';
import '../repositories/customer_repository.dart';
import '../repositories/payment_repository.dart';
import '../repositories/sale_repository.dart';

class CustomerProvider extends ChangeNotifier {
  final CustomerRepository _customerRepository;
  final SaleRepository _saleRepository;
  final PaymentRepository _paymentRepository;

  List<CustomerModel> _customers = [];
  bool _isLoading = false;
  String? _errorMessage;

  String _searchQuery = '';
  String? _typeFilter; // 'Retailer', 'IHB', 'Contractor', 'Other', or null (All)
  String _balanceFilter = 'all'; // 'all', 'due', 'credit', 'zero'

  // Detail view state
  CustomerModel? _selectedCustomer;
  List<CustomerSiteModel> _customerSites = [];
  List<CustomerLedgerModel> _customerLedger = [];
  List<SaleModel> _customerSales = [];
  List<PaymentModel> _customerPayments = [];
  bool _isDetailLoading = false;

  CustomerProvider({
    required CustomerRepository customerRepository,
    required SaleRepository saleRepository,
    required PaymentRepository paymentRepository,
  })  : _customerRepository = customerRepository,
        _saleRepository = saleRepository,
        _paymentRepository = paymentRepository;

  List<CustomerModel> get allCustomers => _customers;

  int get totalCount => _customers.length;

  int get retailersCount => _customers
      .where((c) => c.customerType?.toLowerCase().trim() == 'retailer')
      .length;

  int get ihbCount => _customers
      .where((c) => c.customerType?.toLowerCase().trim() == 'ihb')
      .length;

  int get contractorsCount => _customers
      .where((c) => c.customerType?.toLowerCase().trim() == 'contractor')
      .length;

  int get otherCount => _customers.where((c) {
        final t = c.customerType?.toLowerCase().trim();
        return t == null ||
            t.isEmpty ||
            (t != 'retailer' && t != 'ihb' && t != 'contractor');
      }).length;

  List<CustomerModel> get customers {
    final query = _searchQuery.trim().toLowerCase();

    return _customers.where((c) {
      final matchesQuery = query.isEmpty ||
          c.name.toLowerCase().contains(query) ||
          c.customerCode.toLowerCase().contains(query) ||
          (c.phone != null && c.phone!.contains(query)) ||
          (c.address != null && c.address!.toLowerCase().contains(query));

      bool matchesType = true;
      if (_typeFilter != null && _typeFilter!.isNotEmpty) {
        final filterLower = _typeFilter!.toLowerCase().trim();
        final custTypeLower = c.customerType?.toLowerCase().trim();

        if (filterLower == 'other') {
          matchesType = custTypeLower == null ||
              custTypeLower.isEmpty ||
              (custTypeLower != 'retailer' &&
                  custTypeLower != 'ihb' &&
                  custTypeLower != 'contractor');
        } else {
          matchesType = custTypeLower == filterLower;
        }
      }

      bool matchesBalance = true;
      if (_balanceFilter == 'due') {
        matchesBalance = c.currentBalance > 0.01;
      } else if (_balanceFilter == 'credit') {
        matchesBalance = c.currentBalance < -0.01;
      } else if (_balanceFilter == 'zero') {
        matchesBalance = c.currentBalance.abs() <= 0.01;
      }

      return matchesQuery && matchesType && matchesBalance;
    }).toList();
  }

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  String? get typeFilter => _typeFilter;
  String get balanceFilter => _balanceFilter;

  CustomerModel? get selectedCustomer => _selectedCustomer;
  List<CustomerSiteModel> get customerSites => _customerSites;
  List<CustomerLedgerModel> get customerLedger => _customerLedger;
  List<SaleModel> get customerSales => _customerSales;
  List<PaymentModel> get customerPayments => _customerPayments;
  bool get isDetailLoading => _isDetailLoading;

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setTypeFilter(String? type) {
    _typeFilter = type;
    notifyListeners();
  }

  void setBalanceFilter(String filter) {
    _balanceFilter = filter;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _typeFilter = null;
    _balanceFilter = 'all';
    notifyListeners();
  }

  Future<void> loadCustomers() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final list = await _customerRepository.getCustomers();
      final seen = <String>{};
      _customers = list.where((c) => c.id.isNotEmpty && seen.add(c.id)).toList();
      _isLoading = false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  Future<CustomerModel?> createCustomer({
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
    try {
      final created = await _customerRepository.createCustomer(
        name: name,
        customerType: customerType,
        phone: phone,
        address: address,
        customerCode: customerCode,
        creditLimit: creditLimit,
        openingBalance: openingBalance,
        openingBalanceType: openingBalanceType,
        notes: notes,
      );
      _customers.insert(0, created);
      notifyListeners();
      return created;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> loadCustomerDetail(String customerId) async {
    _isDetailLoading = true;
    notifyListeners();

    try {
      final results = await Future.wait([
        _customerRepository.getCustomerById(customerId),
        _customerRepository.getCustomerSites(customerId),
        _customerRepository.getCustomerLedger(customerId),
        _saleRepository.getSalesByCustomer(customerId),
        _paymentRepository.getPaymentsByCustomer(customerId),
      ]);

      _selectedCustomer = results[0] as CustomerModel;
      _customerSites = results[1] as List<CustomerSiteModel>;
      _customerLedger = results[2] as List<CustomerLedgerModel>;
      _customerSales = results[3] as List<SaleModel>;
      _customerPayments = results[4] as List<PaymentModel>;

      _isDetailLoading = false;
    } catch (e) {
      _isDetailLoading = false;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  Future<void> addCustomerSite({
    required String customerId,
    required String siteName,
    required String siteAddress,
    String? siteCode,
    String? contactPerson,
    String? contactPhone,
    String? notes,
  }) async {
    final site = await _customerRepository.createCustomerSite(
      customerId: customerId,
      siteName: siteName,
      siteAddress: siteAddress,
      siteCode: siteCode,
      contactPerson: contactPerson,
      contactPhone: contactPhone,
      notes: notes,
    );
    _customerSites.add(site);
    notifyListeners();
  }

  Future<void> deleteCustomerSite(String siteId) async {
    await _customerRepository.deleteCustomerSite(siteId);
    _customerSites.removeWhere((s) => s.id == siteId);
    notifyListeners();
  }
}
