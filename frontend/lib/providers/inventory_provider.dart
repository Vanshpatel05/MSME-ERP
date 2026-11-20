import 'package:flutter/foundation.dart';
import '../models/inventory_model.dart';
import '../models/inventory_transaction_model.dart';
import '../models/product_model.dart';
import '../repositories/inventory_repository.dart';
import '../repositories/product_repository.dart';

class InventoryProvider extends ChangeNotifier {
  final InventoryRepository _inventoryRepository;
  final ProductRepository _productRepository;

  List<InventoryModel> _inventory = [];
  bool _isLoading = false;
  String? _errorMessage;

  String _searchQuery = '';
  String _stockStatusFilter = 'all'; // 'all', 'low', 'negative', 'available'

  List<InventoryTransactionModel> _transactions = [];
  bool _isLoadingTransactions = false;

  InventoryProvider({
    required InventoryRepository inventoryRepository,
    required ProductRepository productRepository,
  })  : _inventoryRepository = inventoryRepository,
        _productRepository = productRepository;

  List<InventoryModel> get items {
    return _inventory.where((item) {
      final pName = item.product?.name ?? '';
      final pCode = item.product?.productCode ?? '';
      final pGroup = item.product?.stockGroup ?? '';

      final matchesQuery = _searchQuery.isEmpty ||
          pName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          pCode.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          pGroup.toLowerCase().contains(_searchQuery.toLowerCase());

      bool matchesStatus = true;
      if (_stockStatusFilter == 'low') {
        matchesStatus = item.availableQuantity >= 0 && item.availableQuantity <= 5;
      } else if (_stockStatusFilter == 'negative') {
        matchesStatus = item.availableQuantity < 0;
      } else if (_stockStatusFilter == 'available') {
        matchesStatus = item.availableQuantity > 0;
      }

      return matchesQuery && matchesStatus;
    }).toList();
  }

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  String get stockStatusFilter => _stockStatusFilter;
  List<InventoryTransactionModel> get transactions => _transactions;
  bool get isLoadingTransactions => _isLoadingTransactions;

  void setSearchQuery(String q) {
    _searchQuery = q;
    notifyListeners();
  }

  void setStockStatusFilter(String s) {
    _stockStatusFilter = s;
    notifyListeners();
  }

  Future<void> loadInventory({String? branchId}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _inventoryRepository.getInventory(branchId: branchId),
        _productRepository.getProducts(),
      ]);

      final rawInventory = results[0] as List<InventoryModel>;
      final products = results[1] as List<ProductModel>;

      final productMap = {for (var p in products) p.id: p};

      // Populate product object if missing
      _inventory = rawInventory.map((item) {
        if (item.product == null && productMap.containsKey(item.productId)) {
          return item.copyWithProduct(productMap[item.productId]);
        }
        return item;
      }).toList();

      _isLoading = false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  Future<void> loadTransactions({String? branchId, String? productId}) async {
    _isLoadingTransactions = true;
    notifyListeners();

    try {
      _transactions = await _inventoryRepository.getTransactions(
        branchId: branchId,
        productId: productId,
      );
      _isLoadingTransactions = false;
    } catch (e) {
      _isLoadingTransactions = false;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }
}
