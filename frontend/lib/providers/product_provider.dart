import 'package:flutter/foundation.dart';
import '../models/product_model.dart';
import '../repositories/product_repository.dart';

class ProductProvider extends ChangeNotifier {
  final ProductRepository _productRepository;

  List<ProductModel> _products = [];
  bool _isLoading = false;
  String? _errorMessage;
  String _searchQuery = '';
  String? _groupFilter;

  ProductProvider({required ProductRepository productRepository})
      : _productRepository = productRepository;

  List<ProductModel> get products {
    return _products.where((p) {
      final matchesQuery = _searchQuery.isEmpty ||
          p.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          p.productCode.toLowerCase().contains(_searchQuery.toLowerCase());

      final matchesGroup = _groupFilter == null ||
          _groupFilter!.isEmpty ||
          p.stockGroup?.toLowerCase() == _groupFilter!.toLowerCase();

      return matchesQuery && matchesGroup;
    }).toList();
  }

  List<ProductModel> get allProducts => _products;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  String? get groupFilter => _groupFilter;

  List<String> get availableGroups {
    final groups = _products
        .map((p) => p.stockGroup)
        .where((g) => g != null && g.isNotEmpty)
        .cast<String>()
        .toSet()
        .toList();
    groups.sort();
    return groups;
  }

  void setSearchQuery(String q) {
    _searchQuery = q;
    notifyListeners();
  }

  void setGroupFilter(String? g) {
    _groupFilter = g;
    notifyListeners();
  }

  Future<void> loadProducts() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _products = await _productRepository.getProducts();
      _isLoading = false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  ProductModel? findById(String id) {
    try {
      return _products.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<ProductModel> createProduct({
    required String name,
    required String productCode,
    required String unit,
    required double sellingPrice,
    String? stockGroup,
  }) async {
    final created = await _productRepository.createProduct(
      name: name,
      productCode: productCode,
      unit: unit,
      sellingPrice: sellingPrice,
      stockGroup: stockGroup,
    );
    _products.insert(0, created);
    notifyListeners();
    return created;
  }

  Future<ProductModel> updateProduct(
    String id,
    Map<String, dynamic> updates,
  ) async {
    final updated = await _productRepository.updateProduct(id, updates);
    final idx = _products.indexWhere((p) => p.id == id);
    if (idx != -1) {
      _products[idx] = updated;
    }
    notifyListeners();
    return updated;
  }
}
