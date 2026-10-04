import 'package:flutter/material.dart';

import '../../services/branch_service.dart';
import '../../services/inventory_service.dart';
import '../../services/product_service.dart';

class InventoryScreen extends StatefulWidget {
  final String? initialBranchId;

  const InventoryScreen({super.key, this.initialBranchId});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  static const Color primaryColor = Color(0xFF1E293B);
  static const Color secondaryColor = Color(0xFFF97316);
  static const Color tertiaryColor = Color(0xFF64748B);
  static const Color backgroundColor = Color(0xFFF1F5F9);

  final InventoryService _inventoryService = InventoryService();
  final ProductService _productService = ProductService();
  final BranchService _branchService = BranchService();

  List<Map<String, dynamic>> _inventory = [];
  List<Map<String, dynamic>> _branches = [];
  Map<String, String> _productNames = {};
  Map<String, String> _branchNames = {};
  String _selectedBranchId = '';
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedBranchId = widget.initialBranchId ?? '';
    _loadInventory();
  }

  Future<void> _loadInventory() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        _selectedBranchId.isEmpty
            ? _inventoryService.getInventory()
            : _inventoryService.getInventoryByBranch(_selectedBranchId),
        _productService.getProducts(),
        _branchService.getBranches(),
      ]);

      final inventory = results[0];
      final products = results[1];
      final branches = results[2];

      final productNames = <String, String>{};
      for (final product in products) {
        final productId = product['_id']?.toString();
        final productName = product['name']?.toString();
        if (productId != null &&
            productName != null &&
            productName.trim().isNotEmpty) {
          productNames[productId] = productName;
        }
      }
      final branchNames = <String, String>{};
      for (final branch in branches) {
        final id = branch['_id']?.toString();
        final code = branch['code']?.toString() ?? '';
        final name = branch['name']?.toString() ?? '';
        final address = branch['address']?.toString() ?? '';
        if (id != null) {
          branchNames[id] = [
            code,
            name,
            address,
          ].where((part) => part.isNotEmpty).toSet().join(' • ');
        }
      }

      if (!mounted) return;

      setState(() {
        _inventory = inventory;
        _productNames = productNames;
        _branches = branches;
        _branchNames = branchNames;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = error.toString();
      });
    }
  }

  double _parseAmount(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0;
  }

  String _productName(String? productId) {
    if (productId == null || productId.isEmpty) {
      return 'Unknown product';
    }

    return _productNames[productId] ?? 'Unknown product';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: primaryColor,
        elevation: 1,
        title: const Text(
          'Inventory',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            onPressed: _loadInventory,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: secondaryColor),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: Colors.redAccent,
              ),
              const SizedBox(height: 12),
              const Text(
                'Unable to load inventory',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadInventory,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadInventory,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<String>(
            initialValue: _selectedBranchId,
            decoration: const InputDecoration(
              labelText: 'Stock branch',
              prefixIcon: Icon(Icons.store_outlined),
              border: OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
            ),
            items: [
              const DropdownMenuItem(value: '', child: Text('All branches')),
              ..._branches.map(
                (branch) => DropdownMenuItem(
                  value: branch['_id']?.toString() ?? '',
                  child: Text(
                    _branchNames[branch['_id']?.toString()] ?? 'Branch',
                  ),
                ),
              ),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() => _selectedBranchId = value);
              _loadInventory();
            },
          ),
          const SizedBox(height: 12),
          _buildSummaryCard(),
          const SizedBox(height: 12),
          if (_inventory.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Text('No inventory records found.'),
              ),
            )
          else
            ...List.generate(_inventory.length, (index) {
              final record = _inventory[index];
              final productId = record['productId']?.toString() ?? '';
              final availableQuantity = _parseAmount(
                record['availableQuantity'],
              );
              final quantity = _parseAmount(record['quantity']);
              final unit = record['unit']?.toString() ?? 'unit';
              final branchId = record['branchId']?.toString() ?? '';
              final branchName = _branchNames[branchId];
              final isUnavailable = availableQuantity <= 0;

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: isUnavailable
                            ? const Color(0xFFFFF7ED)
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        isUnavailable
                            ? Icons.warning_amber_rounded
                            : Icons.inventory_2_outlined,
                        color: isUnavailable ? secondaryColor : tertiaryColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _productName(productId),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: primaryColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Available: ${availableQuantity.toStringAsFixed(0)} $unit',
                            style: const TextStyle(
                              color: tertiaryColor,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'On hand: ${quantity.toStringAsFixed(0)} $unit',
                            style: const TextStyle(
                              color: tertiaryColor,
                              fontSize: 12,
                            ),
                          ),
                          if (_selectedBranchId.isEmpty &&
                              branchName != null &&
                              branchName.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                branchName,
                                style: const TextStyle(
                                  color: tertiaryColor,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isUnavailable
                            ? const Color(0xFFFFEDD5)
                            : const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isUnavailable ? 'Out of stock' : 'Available',
                        style: TextStyle(
                          color: isUnavailable ? secondaryColor : primaryColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
    final outOfStockCount = _inventory.where((item) {
      final available = _parseAmount(item['availableQuantity']);
      return available <= 0;
    }).length;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: primaryColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Stock health',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$outOfStockCount items out of stock',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${_inventory.length}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
