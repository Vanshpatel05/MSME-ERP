import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/utils/decimal_utils.dart';
import '../../services/branch_service.dart';
import '../../services/customer_service.dart';
import '../../services/customer_site_service.dart';
import '../../services/inventory_service.dart';
import '../../services/product_service.dart';
import '../../services/sale_service.dart';

class CreateSaleScreen extends StatefulWidget {
  const CreateSaleScreen({super.key});

  @override
  State<CreateSaleScreen> createState() => _CreateSaleScreenState();
}

class _CreateSaleScreenState extends State<CreateSaleScreen> {
  // ---------------------------------------------------------------------------
  // DCD COLORS
  // ---------------------------------------------------------------------------

  static const Color primaryColor = Color(0xFF1E293B);
  static const Color secondaryColor = Color(0xFFF97316);
  static const Color tertiaryColor = Color(0xFF64748B);
  static const Color backgroundColor = Color(0xFFF1F5F9);
  static const Color borderColor = Color(0xFFE2E8F0);

  void _refreshSaleSummary() {
    if (!mounted) return;

    setState(() {});
  }
  // ---------------------------------------------------------------------------
  // GST & DELIVERY CONTROLLERS
  // ---------------------------------------------------------------------------

  final TextEditingController _deliveryChargesController =
      TextEditingController();

  final TextEditingController _deliveryAddressController =
      TextEditingController();

  // ---------------------------------------------------------------------------
  // SERVICES
  // ---------------------------------------------------------------------------

  final CustomerService _customerService = CustomerService();
  final BranchService _branchService = BranchService();
  final InventoryService _inventoryService = InventoryService();
  final CustomerSiteService _customerSiteService = CustomerSiteService();
  final ProductService _productService = ProductService();
  final SaleService _saleService = SaleService();

  // ---------------------------------------------------------------------------
  // CONTROLLERS
  // ---------------------------------------------------------------------------

  final TextEditingController _customerController = TextEditingController();

  final TextEditingController _productController = TextEditingController();

  final TextEditingController _quantityController = TextEditingController(
    text: '1',
  );

  final TextEditingController _priceController = TextEditingController();

  final TextEditingController _discountController = TextEditingController();

  final TextEditingController _newCustomerNameController =
      TextEditingController();

  final TextEditingController _newCustomerPhoneController =
      TextEditingController();

  final TextEditingController _walkInNameController = TextEditingController();

  final TextEditingController _walkInPhoneController = TextEditingController();

  // UPI Payment Controllers
  final TextEditingController _upiReferenceController =
      TextEditingController();

  final TextEditingController _upiNotesController = TextEditingController();

  // Partial Payment (for Credit)
  bool _enablePartialPayment = false;
  final TextEditingController _partialAmountController =
      TextEditingController();
  String _partialPaymentMode = 'cash';
  final TextEditingController _partialReferenceController =
      TextEditingController();
  final TextEditingController _partialNotesController =
      TextEditingController();

  // Round Off
  bool _enableRoundOff = true;
  bool _roundToNearestRupee = false;

  // ---------------------------------------------------------------------------
  // DATA
  // ---------------------------------------------------------------------------

  List<Map<String, dynamic>> _customers = [];
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _customerSites = [];
  List<Map<String, dynamic>> _branches = [];
  List<Map<String, dynamic>> _fulfillmentInventory = [];
  bool _isBranchesLoading = false;
  bool _isStockLoading = false;
  String? _branchesErrorMessage;
  String? _stockErrorMessage;

  final List<_SaleItem> _saleItems = [];

  // ---------------------------------------------------------------------------
  // CUSTOMER STATE
  // ---------------------------------------------------------------------------

  Map<String, dynamic>? _selectedCustomer;

  Map<String, dynamic>? _selectedSite;

  bool _isNewCustomer = false;
  bool _isWalkIn = false;

  final String _customerFilter = 'ALL';

  bool _showCustomerSuggestions = false;

  bool _isCustomersLoading = false;
  String? _customersErrorMessage;

  // ---------------------------------------------------------------------------
  // PRODUCT STATE
  // ---------------------------------------------------------------------------

  Map<String, dynamic>? _selectedProduct;

  bool _showProductSuggestions = false;

  bool _isProductsLoading = false;
  String? _productsErrorMessage;

  // ---------------------------------------------------------------------------
  // SALE STATE
  // ---------------------------------------------------------------------------

  DateTime _selectedSaleDate = DateTime.now();

  String _sellingBranchId = '';

  String _fulfillmentBranchId = '';

  String _paymentType = 'cash';

  String _deliveryType = 'DELIVERY';

  bool _isCreatingSale = false;

  // ---------------------------------------------------------------------------
  // BRANCH DATA
  // ---------------------------------------------------------------------------

  // ---------------------------------------------------------------------------
  // INIT / DISPOSE
  // ---------------------------------------------------------------------------

  @override
  void initState() {
    super.initState();

    _customerController.addListener(_onCustomerSearchChanged);
    _productController.addListener(_onProductSearchChanged);
    _discountController.addListener(_refreshSaleSummary);
    _deliveryChargesController.addListener(_refreshSaleSummary);
    _loadCustomers();
    _loadProducts();
    _loadDefaultBranch().then((_) {
      _loadBranches();
    });
  }

  Future<void> _loadDefaultBranch() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final defaultBranch = prefs.getString('selected_branch_id');
      if (defaultBranch != null && defaultBranch.isNotEmpty) {
        if (mounted) {
          setState(() {
            _sellingBranchId = defaultBranch;
            _fulfillmentBranchId = defaultBranch;
          });
        }
      }
    } catch (_) {
      // Ignore if SharedPreferences fails
    }
  }

  @override
  void dispose() {
    _customerController.removeListener(_onCustomerSearchChanged);
    _productController.removeListener(_onProductSearchChanged);

    _customerController.dispose();
    _productController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    _discountController.dispose();
    _deliveryChargesController.dispose();
    _deliveryAddressController.dispose();
    _newCustomerNameController.dispose();
    _newCustomerPhoneController.dispose();
    _walkInNameController.dispose();
    _walkInPhoneController.dispose();
    _upiReferenceController.dispose();
    _upiNotesController.dispose();
    _partialAmountController.dispose();
    _partialReferenceController.dispose();
    _partialNotesController.dispose();

    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // LOAD CUSTOMERS
  // ---------------------------------------------------------------------------

  Future<void> _loadCustomers() async {
    if (!mounted) return;

    setState(() {
      _isCustomersLoading = true;
      _customersErrorMessage = null;
    });

    try {
      final customers = await _customerService.getCustomers();

      if (!mounted) return;

      final seen = <String>{};
      final deduplicated = customers.where((c) {
        final id = _customerId(c);
        return id.isEmpty || seen.add(id);
      }).toList();

      setState(() {
        _customers = deduplicated;
        _isCustomersLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isCustomersLoading = false;
        _customersErrorMessage = _readErrorMessage(error);
      });
    }
  }

  // ---------------------------------------------------------------------------
  // LOAD PRODUCTS
  // ---------------------------------------------------------------------------

  Future<void> _loadProducts() async {
    if (!mounted) return;

    setState(() {
      _isProductsLoading = true;
      _productsErrorMessage = null;
    });

    try {
      final products = await _productService.getProducts();

      if (!mounted) return;

      setState(() {
        _products = products;
        _isProductsLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isProductsLoading = false;
        _productsErrorMessage = _readErrorMessage(error);
      });
    }
  }

  Future<void> _loadBranches() async {
    if (!mounted) return;
    setState(() {
      _isBranchesLoading = true;
      _branchesErrorMessage = null;
    });
    try {
      final branches = await _branchService.getBranches();
      if (!mounted) return;
      final activeBranches = branches
          .where(
            (branch) =>
                (branch['status']?.toString().toLowerCase() ?? 'active') ==
                'active',
          )
          .toList();
      setState(() {
        _branches = activeBranches;
        if (!_branches.any(
          (branch) => branch['_id']?.toString() == _sellingBranchId,
        )) {
          _sellingBranchId = activeBranches.isEmpty
              ? ''
              : activeBranches.first['_id']?.toString() ?? '';
        }
        if (!_branches.any(
          (branch) => branch['_id']?.toString() == _fulfillmentBranchId,
        )) {
          _fulfillmentBranchId = _sellingBranchId;
        }
        _isBranchesLoading = false;
      });
      if (_fulfillmentBranchId.isNotEmpty) {
        _loadFulfillmentInventory();
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isBranchesLoading = false;
        _branchesErrorMessage = _readErrorMessage(error);
      });
    }
  }

  Future<void> _loadFulfillmentInventory() async {
    final branchId = _fulfillmentBranchId;
    if (branchId.isEmpty || !mounted) return;
    setState(() {
      _isStockLoading = true;
      _stockErrorMessage = null;
    });
    try {
      final inventory = await _inventoryService.getInventoryByBranch(branchId);
      if (!mounted || branchId != _fulfillmentBranchId) return;
      setState(() {
        _fulfillmentInventory = inventory;
        _isStockLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isStockLoading = false;
        _stockErrorMessage = _readErrorMessage(error);
      });
    }
  }

  // ---------------------------------------------------------------------------
  // CUSTOMER SEARCH
  // ---------------------------------------------------------------------------

  void _onCustomerSearchChanged() {
    if (!mounted) return;

    if (_isNewCustomer || _isWalkIn || _selectedCustomer != null) return;

    setState(() {
      _showCustomerSuggestions = _customerController.text.trim().isNotEmpty;
    });
  }

  List<Map<String, dynamic>> get _filteredCustomers {
    final query = _customerController.text.trim().toLowerCase();

    if (query.isEmpty) {
      return [];
    }

    return _customers
        .where((customer) {
          final type = _customerType(customer).toLowerCase();

          final matchesFilter =
              _customerFilter == 'ALL' || type == _customerFilter.toLowerCase();

          if (!matchesFilter) {
            return false;
          }

          final name = _customerName(customer).toLowerCase();
          final phone = _customerPhone(customer).toLowerCase();
          final code = _customerCode(customer).toLowerCase();

          return name.contains(query) ||
              phone.contains(query) ||
              code.contains(query);
        })
        .take(12)
        .toList();
  }

  void _selectCustomer(Map<String, dynamic> customer) {
    setState(() {
      _selectedCustomer = customer;
      _isNewCustomer = false;
      _isWalkIn = false;
      _showCustomerSuggestions = false;
      _customerController.text = _customerName(customer);
    });

    FocusScope.of(context).unfocus();
    _loadCustomerSites(_customerId(customer));
  }

  void _clearCustomer() {
    setState(() {
      _selectedCustomer = null;
      _selectedSite = null;
      _customerSites = [];
      _isNewCustomer = false;
      _isWalkIn = false;
      _customerController.clear();
      _newCustomerNameController.clear();
      _newCustomerPhoneController.clear();
      _walkInNameController.clear();
      _walkInPhoneController.clear();
      _showCustomerSuggestions = false;
    });
  }

  void _setNewCustomer() {
    setState(() {
      _selectedCustomer = null;
      _selectedSite = null;
      _customerSites = [];
      _isNewCustomer = true;
      _isWalkIn = false;
      _customerController.clear();
      _showCustomerSuggestions = false;
    });
  }

  void _setWalkIn() {
    setState(() {
      _selectedCustomer = null;
      _selectedSite = null;
      _customerSites = [];
      _isNewCustomer = false;
      _isWalkIn = true;
      _customerController.clear();
      _showCustomerSuggestions = false;
    });
  }

  // ---------------------------------------------------------------------------
  // PRODUCT SEARCH
  // ---------------------------------------------------------------------------

  void _onProductSearchChanged() {
    if (!mounted) return;

    if (_selectedProduct != null) return;

    setState(() {
      _showProductSuggestions = _productController.text.trim().isNotEmpty;
    });
  }

  List<Map<String, dynamic>> get _filteredProducts {
    final query = _productController.text.trim().toLowerCase();

    if (query.isEmpty) {
      return [];
    }

    return _products
        .where((product) {
          final name = _productName(product).toLowerCase();
          final code = _productCode(product).toLowerCase();

          return name.contains(query) || code.contains(query);
        })
        .take(15)
        .toList();
  }

  void _selectProduct(Map<String, dynamic> product) {
    final price = _productSellingPrice(product);
    final productId = _productId(product);
    const quantity = 1.0;

    setState(() {
      final existingIndex = _saleItems.indexWhere(
        (item) => item.productId == productId,
      );

      if (existingIndex >= 0) {
        final existing = _saleItems[existingIndex];
        _saleItems[existingIndex] = existing.copyWith(
          quantity: existing.quantity + quantity,
          sellingPrice: price,
        );
      } else {
        _saleItems.add(
          _SaleItem(
            productId: productId,
            productName: _productName(product),
            unit: _productUnit(product),
            quantity: quantity,
            sellingPrice: price,
            gstRate: _productGstRate(product),
          ),
        );
      }

      _selectedProduct = null;
      _productController.clear();
      _quantityController.text = '1';
      _priceController.clear();
      _showProductSuggestions = false;
    });
  }

  void _clearProductSelection() {
    setState(() {
      _selectedProduct = null;
      _productController.clear();
      _quantityController.text = '1';
      _priceController.clear();
      _showProductSuggestions = false;
    });

    FocusScope.of(context).unfocus();
  }

  void _addSelectedProduct() {
    if (_selectedProduct == null) {
      _showMessage('Select a product first.');
      return;
    }

    final quantity = double.tryParse(_quantityController.text.trim());

    final price = double.tryParse(_priceController.text.trim());

    if (quantity == null || quantity <= 0) {
      _showMessage('Enter a valid quantity.');
      return;
    }

    if (price == null || price < 0) {
      _showMessage('Enter a valid selling price.');
      return;
    }

    final productId = _productId(_selectedProduct!);

    if (productId.isEmpty) {
      _showMessage('Selected product has no valid ID.');
      return;
    }

    final existingIndex = _saleItems.indexWhere(
      (item) => item.productId == productId,
    );

    setState(() {
      if (existingIndex >= 0) {
        final existing = _saleItems[existingIndex];

        _saleItems[existingIndex] = existing.copyWith(
          quantity: existing.quantity + quantity,
          sellingPrice: price,
        );
      } else {
        _saleItems.add(
          _SaleItem(
            productId: productId,
            productName: _productName(_selectedProduct!),
            unit: _productUnit(_selectedProduct!),
            quantity: quantity,
            sellingPrice: price,
            gstRate: _productGstRate(_selectedProduct!),
          ),
        );
      }

      _selectedProduct = null;
      _productController.clear();
      _quantityController.text = '1';
      _priceController.clear();
      _showProductSuggestions = false;
    });
  }

  // ---------------------------------------------------------------------------
  // CUSTOMER SITES
  // ---------------------------------------------------------------------------

  Future<void> _loadCustomerSites(String customerId) async {
    if (customerId.trim().isEmpty) return;

    try {
      final sites = await _customerSiteService.getCustomerSites(customerId);

      if (!mounted) return;

      setState(() {
        _customerSites = sites;

        if (_selectedSite != null) {
          final selectedId = _siteId(_selectedSite!);

          final stillExists = sites.any((site) => _siteId(site) == selectedId);

          if (!stillExists) {
            _selectedSite = null;
          }
        }
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _customerSites = [];
        _selectedSite = null;
      });
    }
  }

  Future<void> _showAddSiteDialog() async {
    if (_selectedCustomer == null) {
      _showMessage('Select a saved customer before adding a site.');
      return;
    }

    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => _CreateSaleAddSiteDialog(
        customerId: _customerId(_selectedCustomer!),
        customerSiteService: _customerSiteService,
      ),
    );

    if (saved == true && mounted) {
      await _loadCustomerSites(_customerId(_selectedCustomer!));
      _showMessage('Customer site added.');
    }
  }

  // ---------------------------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: primaryColor),
        title: const Text(
          'New Sale',
          style: TextStyle(
            color: _CreateSaleScreenState.primaryColor,
            fontWeight: FontWeight.w800,
            fontSize: 19,
          ),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 900;

            final content = SingleChildScrollView(
              padding: EdgeInsets.all(isWide ? 24 : 12),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildSaleDateSection(),
                      const SizedBox(height: 12),
                      _buildCustomerSection(),
                      const SizedBox(height: 12),
                      _buildBranchSection(),
                      const SizedBox(height: 12),
                      _buildProductSection(),
                      const SizedBox(height: 12),
                      _buildOrderItemsSection(),
                      const SizedBox(height: 12),
                      _buildDiscountSection(),
                      const SizedBox(height: 12),
                      _buildDeliveryChargesSection(),
                      const SizedBox(height: 12),
                      _buildSaleSummaryCard(),
                      const SizedBox(height: 12),
                      _buildPaymentSection(),
                      const SizedBox(height: 12),
                      _buildDeliverySection(),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            );

            return content;
          },
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: borderColor, width: 1)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: _buildFinishButton(),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SALE DATE
  // ---------------------------------------------------------------------------

  Widget _buildSaleDateSection() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Sale Date',
            style: TextStyle(
              color: _CreateSaleScreenState.primaryColor,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Choose the date for this sale/order.',
            style: TextStyle(color: tertiaryColor, fontSize: 11),
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: _pickSaleDate,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    color: secondaryColor,
                    size: 19,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _formatDate(_selectedSaleDate),
                      style: const TextStyle(
                        color: _CreateSaleScreenState.primaryColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    color: tertiaryColor,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickSaleDate() async {
    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedSaleDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2, now.month, now.day),
      helpText: 'Select sale date',
    );

    if (picked == null || !mounted) return;

    setState(() {
      _selectedSaleDate = picked;
    });
  }

  // ---------------------------------------------------------------------------
  // CUSTOMER SECTION
  // ---------------------------------------------------------------------------

  Widget _buildCustomerSection() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Customer',
                  style: TextStyle(
                    color: _CreateSaleScreenState.primaryColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (_selectedCustomer != null || _isNewCustomer || _isWalkIn)
                TextButton(
                  onPressed: _clearCustomer,
                  child: const Text(
                    'Clear',
                    style: TextStyle(color: secondaryColor, fontSize: 11),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Search an existing customer or create a new sale customer.',
            style: TextStyle(color: tertiaryColor, fontSize: 11),
          ),
          const SizedBox(height: 10),

          // Customer type choices
          Row(
            children: [
              Expanded(
                child: _customerModeChoice(
                  label: 'Existing',
                  selected:
                      _selectedCustomer != null && !_isNewCustomer && !_isWalkIn,
                  onTap: () {
                    setState(() {
                      _isNewCustomer = false;
                      _isWalkIn = false;
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _customerModeChoice(
                  label: 'New Customer',
                  selected: _isNewCustomer,
                  onTap: _setNewCustomer,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _customerModeChoice(
                  label: 'Walk-in',
                  selected: _isWalkIn,
                  onTap: _setWalkIn,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          if (!_isNewCustomer && !_isWalkIn && _selectedCustomer == null)
            _buildExistingCustomerInput(),

          if (_isNewCustomer) _buildNewCustomerForm(),

          if (_isWalkIn) _buildWalkInForm(),

          if (_selectedCustomer != null) ...[
            const SizedBox(height: 10),
            _buildSelectedCustomerCard(),
            const SizedBox(height: 10),
            _buildSiteSelector(),
          ],
        ],
      ),
    );
  }

  Widget _buildExistingCustomerInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _customerController,
          textInputAction: TextInputAction.search,
          decoration: _inputDecoration(
            label: 'Customer',
            hint: 'Search name, phone or customer code',
            prefixIcon: Icons.person_search_outlined,
          ),
        ),

        if (_customersErrorMessage != null)
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 16,
                  color: Colors.redAccent,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _customersErrorMessage!,
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontSize: 11,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _loadCustomers,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),

        if (_isCustomersLoading)
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: LinearProgressIndicator(color: secondaryColor),
          ),

        if (_showCustomerSuggestions && _filteredCustomers.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: _buildCustomerSuggestions(),
          ),

        if (_showCustomerSuggestions &&
            !_isCustomersLoading &&
            _filteredCustomers.isEmpty &&
            _customerController.text.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: _buildNoCustomerSuggestion(),
          ),
      ],
    );
  }

  Widget _buildCustomerSuggestions() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          for (int i = 0; i < _filteredCustomers.length; i++) ...[
            _buildCustomerSuggestionTile(_filteredCustomers[i]),
            if (i != _filteredCustomers.length - 1)
              const Divider(height: 1, color: borderColor),
          ],
        ],
      ),
    );
  }

  Widget _buildCustomerSuggestionTile(Map<String, dynamic> customer) {
    final name = _customerName(customer);
    final phone = _customerPhone(customer);
    final code = _customerCode(customer);
    final type = _customerType(customer);

    return InkWell(
      onTap: () => _selectCustomer(customer),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(
          children: [
            CircleAvatar(
              radius: 19,
              backgroundColor: const Color(0xFFFFEDD5),
              child: Text(
                name.isEmpty ? '?' : name[0].toUpperCase(),
                style: const TextStyle(
                  color: secondaryColor,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name.isEmpty ? 'Unnamed Customer' : name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _CreateSaleScreenState.primaryColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    [
                      if (phone.isNotEmpty) phone,
                      if (code.isNotEmpty) code,
                    ].join(' • '),
                    style: const TextStyle(color: tertiaryColor, fontSize: 10),
                  ),
                ],
              ),
            ),
            if (type.isNotEmpty) _smallBadge(type),
          ],
        ),
      ),
    );
  }

  Widget _buildNoCustomerSuggestion() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: borderColor),
      ),
      child: const Row(
        children: [
          Icon(Icons.search_off_outlined, size: 18, color: tertiaryColor),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'No matching customer found.',
              style: TextStyle(color: tertiaryColor, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedCustomerCard() {
    final customer = _selectedCustomer!;

    final name = _customerName(customer);
    final phone = _customerPhone(customer);
    final code = _customerCode(customer);
    final type = _customerType(customer);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFED7AA)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: Colors.white,
            child: Text(
              name.isEmpty ? '?' : name[0].toUpperCase(),
              style: const TextStyle(
                color: secondaryColor,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? 'Customer' : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _CreateSaleScreenState.primaryColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                if (phone.isNotEmpty)
                  Text(
                    phone,
                    style: const TextStyle(color: tertiaryColor, fontSize: 10),
                  ),
                if (code.isNotEmpty)
                  Text(
                    code,
                    style: const TextStyle(color: tertiaryColor, fontSize: 10),
                  ),
              ],
            ),
          ),
          if (type.isNotEmpty) _smallBadge(type),
        ],
      ),
    );
  }

  Widget _buildNewCustomerForm() {
    return Column(
      children: [
        _compactField(
          controller: _newCustomerNameController,
          label: 'Customer Name',
          hint: 'Enter customer name',
          icon: Icons.person_outline,
        ),
        const SizedBox(height: 9),
        _compactField(
          controller: _newCustomerPhoneController,
          label: 'Phone Number',
          hint: 'Enter phone number',
          icon: Icons.phone_outlined,
          keyboardType: TextInputType.phone,
        ),
        const SizedBox(height: 8),
        _infoBox(
          'This customer will be created automatically and linked to this sale.',
        ),
      ],
    );
  }

  Widget _buildWalkInForm() {
    return Column(
      children: [
        _compactField(
          controller: _walkInNameController,
          label: 'Walk-in Name',
          hint: 'Optional name',
          icon: Icons.person_outline,
        ),
        const SizedBox(height: 9),
        _compactField(
          controller: _walkInPhoneController,
          label: 'Phone Number',
          hint: 'Optional phone number',
          icon: Icons.phone_outlined,
          keyboardType: TextInputType.phone,
        ),
        const SizedBox(height: 8),
        _infoBox('Walk-in sales do not require a saved customer account.'),
      ],
    );
  }

  Widget _buildSiteSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Customer Site',
                style: TextStyle(
                  color: _CreateSaleScreenState.primaryColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: _showAddSiteDialog,
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add Site', style: TextStyle(fontSize: 11)),
              style: TextButton.styleFrom(
                foregroundColor: secondaryColor,
                padding: EdgeInsets.zero,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (_customerSites.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: borderColor),
            ),
            child: const Text(
              'No sites added for this customer.',
              style: TextStyle(color: tertiaryColor, fontSize: 11),
            ),
          )
        else
          DropdownButtonFormField<String>(
            initialValue: _selectedSite == null
                ? null
                : _siteId(_selectedSite!),
            decoration: _inputDecoration(
              label: 'Delivery Site',
              hint: 'Select customer site',
              prefixIcon: Icons.location_on_outlined,
            ),
            items: _customerSites.map((site) {
              final id = _siteId(site);
              final name = _siteName(site);

              return DropdownMenuItem<String>(
                value: id,
                child: Text(
                  name.isEmpty ? 'Unnamed Site' : name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
              );
            }).toList(),
            onChanged: (value) {
              if (value == null) return;

              final site = _customerSites.firstWhere(
                (item) => _siteId(item) == value,
              );

              setState(() {
                _selectedSite = site;
                final siteAddress =
                    site['siteAddress']?.toString().trim() ?? '';
                if (siteAddress.isNotEmpty) {
                  _deliveryAddressController.text = siteAddress;
                }
              });
            },
          ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // BRANCH SECTION
  // ---------------------------------------------------------------------------

  Widget _buildBranchSection() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Branches',
            style: TextStyle(
              color: _CreateSaleScreenState.primaryColor,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Select the branch making the sale and the branch fulfilling it.',
            style: TextStyle(color: tertiaryColor, fontSize: 11),
          ),
          const SizedBox(height: 11),
          if (_isBranchesLoading)
            const LinearProgressIndicator(color: secondaryColor),
          if (_branchesErrorMessage != null) ...[
            Text(
              _branchesErrorMessage!,
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: _loadBranches,
                child: const Text('Retry branches'),
              ),
            ),
          ],
          if (!_isBranchesLoading &&
              _branches.isEmpty &&
              _branchesErrorMessage == null)
            const Text(
              'No active branches are available.',
              style: TextStyle(color: tertiaryColor, fontSize: 12),
            ),
          _branchDropdown(
            label: 'Selling Branch',
            value: _sellingBranchId,
            onChanged: (value) {
              if (value == null) return;

              setState(() {
                _sellingBranchId = value;
                if (_fulfillmentBranchId.isEmpty) _fulfillmentBranchId = value;
              });
            },
          ),
          const SizedBox(height: 10),
          _branchDropdown(
            label: 'Fulfillment Branch',
            value: _fulfillmentBranchId,
            onChanged: (value) {
              if (value == null) return;

              setState(() {
                _fulfillmentBranchId = value;
              });
              _loadFulfillmentInventory();
            },
          ),
        ],
      ),
    );
  }

  Widget _branchDropdown({
    required String label,
    required String value,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue:
          _branches.any((branch) => branch['_id']?.toString() == value)
          ? value
          : null,
      decoration: _inputDecoration(
        label: label,
        prefixIcon: Icons.store_outlined,
      ),
      items: _branches.map((branch) {
        final id = branch['_id']?.toString() ?? '';
        final code = branch['code']?.toString() ?? '';
        final name = branch['name']?.toString() ?? '';
        final address = branch['address']?.toString() ?? '';
        final displayName = [
          code,
          name,
          address,
        ].where((part) => part.isNotEmpty).toSet().join(' • ');

        return DropdownMenuItem<String>(
          value: id,
          child: Text(displayName, style: const TextStyle(fontSize: 12)),
        );
      }).toList(),
      onChanged: onChanged,
    );
  }

  // ---------------------------------------------------------------------------
  // PRODUCT SECTION
  // ---------------------------------------------------------------------------

  Widget _buildProductSection() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Add Products',
            style: TextStyle(
              color: _CreateSaleScreenState.primaryColor,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Search products and add them to this sale.',
            style: TextStyle(color: tertiaryColor, fontSize: 11),
          ),
          const SizedBox(height: 10),

          TextField(
            controller: _productController,
            decoration: _inputDecoration(
              label: 'Product',
              hint: 'Search product name or code',
              prefixIcon: Icons.inventory_2_outlined,
              suffixIcon: _selectedProduct != null
                  ? IconButton(
                      onPressed: _clearProductSelection,
                      icon: const Icon(Icons.clear, size: 18),
                    )
                  : null,
            ),
          ),

          if (_productsErrorMessage != null)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Colors.redAccent,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _productsErrorMessage!,
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _loadProducts,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),

          if (_isProductsLoading)
            const Padding(
              padding: EdgeInsets.only(top: 9),
              child: LinearProgressIndicator(color: secondaryColor),
            ),

          if (_showProductSuggestions && _filteredProducts.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: _buildProductSuggestions(),
            ),

          if (_showProductSuggestions &&
              !_isProductsLoading &&
              _filteredProducts.isEmpty &&
              _productController.text.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: _buildNoProductSuggestion(),
            ),

          if (_selectedProduct != null) ...[
            const SizedBox(height: 10),
            _buildSelectedProductEditor(),
          ],
        ],
      ),
    );
  }

  Widget _buildProductSuggestions() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          for (int i = 0; i < _filteredProducts.length; i++) ...[
            _buildProductSuggestionTile(_filteredProducts[i]),
            if (i != _filteredProducts.length - 1)
              const Divider(height: 1, color: borderColor),
          ],
        ],
      ),
    );
  }

  Widget _buildProductSuggestionTile(Map<String, dynamic> product) {
    final name = _productName(product);
    final code = _productCode(product);
    final unit = _productUnit(product);
    final price = _productSellingPrice(product);

    return InkWell(
      onTap: () => _selectProduct(product),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.inventory_2_outlined,
                color: secondaryColor,
                size: 19,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name.isEmpty ? 'Unnamed Product' : name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _CreateSaleScreenState.primaryColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    [
                      if (code.isNotEmpty) code,
                      if (unit.isNotEmpty) unit,
                    ].join(' • '),
                    style: const TextStyle(color: tertiaryColor, fontSize: 9),
                  ),
                ],
              ),
            ),
            Text(
              _formatCurrency(price),
              style: const TextStyle(
                color: _CreateSaleScreenState.primaryColor,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoProductSuggestion() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: borderColor),
      ),
      child: const Row(
        children: [
          Icon(Icons.search_off_outlined, color: tertiaryColor, size: 18),
          SizedBox(width: 8),
          Text(
            'No matching product found.',
            style: TextStyle(color: tertiaryColor, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedProductEditor() {
    final product = _selectedProduct!;
    final productId = _productId(product);
    final stockRecord = _fulfillmentInventory.where((item) {
      final value = item['productId'];
      final id = value is Map
          ? value['_id']?.toString() ?? ''
          : value?.toString() ?? '';
      return id == productId;
    }).toList();
    final available = stockRecord.isEmpty
        ? null
        : _toDouble(stockRecord.first['availableQuantity']);

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_isStockLoading)
            const LinearProgressIndicator(color: secondaryColor),
          if (_stockErrorMessage != null)
            Text(
              'Unable to load fulfillment stock: $_stockErrorMessage',
              style: const TextStyle(color: Colors.redAccent, fontSize: 11),
            )
          else if (!_isStockLoading)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                available == null
                    ? 'No stock record at ${_branchName(_fulfillmentBranchId)}'
                    : 'Available at ${_branchName(_fulfillmentBranchId)}: ${available == available.roundToDouble() ? available.toStringAsFixed(0) : available.toStringAsFixed(2)} ${_productUnit(product)}',
                style: TextStyle(
                  color: available == null || available <= 0
                      ? Colors.redAccent
                      : tertiaryColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          Text(
            _productName(product),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _CreateSaleScreenState.primaryColor,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${_productCode(product)} • ${_productUnit(product)}',
            style: const TextStyle(color: tertiaryColor, fontSize: 10),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _compactField(
                  controller: _quantityController,
                  label: 'Quantity',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _compactField(
                  controller: _priceController,
                  label: 'Selling Price',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _addSelectedProduct,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Product'),
              style: FilledButton.styleFrom(
                backgroundColor: _CreateSaleScreenState.secondaryColor,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // ORDER ITEMS
  // ---------------------------------------------------------------------------

  Widget _buildOrderItemsSection() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Sale Items',
                  style: TextStyle(
                    color: _CreateSaleScreenState.primaryColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (_saleItems.isNotEmpty)
                _smallBadge(
                  '${_saleItems.length} item${_saleItems.length == 1 ? '' : 's'}',
                ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Review quantity and selling price before creating the sale.',
            style: TextStyle(color: tertiaryColor, fontSize: 11),
          ),
          const SizedBox(height: 10),
          if (_saleItems.isEmpty)
            _buildEmptyOrderItems()
          else
            Column(
              children: [
                for (int i = 0; i < _saleItems.length; i++) ...[
                  _buildSaleItemCard(_saleItems[i], i),
                  if (i != _saleItems.length - 1) const SizedBox(height: 8),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyOrderItems() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 15),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: const Column(
        children: [
          Icon(Icons.shopping_cart_outlined, color: tertiaryColor, size: 35),
          SizedBox(height: 8),
          Text(
            'No products added',
            style: TextStyle(
              color: _CreateSaleScreenState.primaryColor,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
          SizedBox(height: 3),
          Text(
            'Search for a product above to add it.',
            style: TextStyle(color: tertiaryColor, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildSaleItemCard(_SaleItem item, int index) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.inventory_2_outlined,
                  color: secondaryColor,
                  size: 18,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.productName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _CreateSaleScreenState.primaryColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.unit.isEmpty ? '' : 'Unit: ${item.unit}',
                      style: const TextStyle(color: tertiaryColor, fontSize: 9),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {
                  setState(() {
                    _saleItems.removeAt(index);
                  });
                },
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.redAccent,
                  size: 19,
                ),
                tooltip: 'Remove',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Quantity stepper (with editable field) + Price + GST in one row
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _stepperButton(
                icon: Icons.remove_circle_outline,
                enabled: item.quantity > 1,
                onTap: () => setState(() {
                  _saleItems[index] = item.copyWith(
                    quantity: item.quantity - 1,
                  );
                }),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 58,
                child: TextField(
                  controller: TextEditingController(
                    text: _formatNumberForInput(item.quantity),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _CreateSaleScreenState.primaryColor,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 8,
                    ),
                    filled: true,
                    fillColor: backgroundColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(7),
                      borderSide: const BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(7),
                      borderSide: const BorderSide(color: borderColor),
                    ),
                  ),
                  onChanged: (val) {
                    final parsed = double.tryParse(val.trim());
                    if (parsed != null && parsed > 0) {
                      setState(() {
                        _saleItems[index] = item.copyWith(quantity: parsed);
                      });
                    }
                  },
                ),
              ),
              const SizedBox(width: 6),
              _stepperButton(
                icon: Icons.add_circle_outline,
                onTap: () => setState(() {
                  _saleItems[index] = item.copyWith(
                    quantity: item.quantity + 1,
                  );
                }),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _numberEditor(
                  label: 'Price',
                  value: item.sellingPrice,
                  onChanged: (value) {
                    if (value == null || value < 0) return;

                    setState(() {
                      _saleItems[index] = item.copyWith(sellingPrice: value);
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _numberEditor(
                  label: 'GST %',
                  value: item.gstRate,
                  onChanged: (value) {
                    if (value == null || value < 0) return;
                    setState(() {
                      _saleItems[index] = item.copyWith(gstRate: value);
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Line Total',
                style: TextStyle(color: tertiaryColor, fontSize: 10),
              ),
              Text(
                _formatCurrency(item.lineTotal),
                style: const TextStyle(
                  color: _CreateSaleScreenState.primaryColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stepperButton({
    required IconData icon,
    bool enabled = true,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: enabled ? secondaryColor : backgroundColor,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(
          icon,
          size: 18,
          color: enabled ? Colors.white : tertiaryColor,
        ),
      ),
    );
  }

  Widget _numberEditor({
    required String label,
    required double value,
    required ValueChanged<double?> onChanged,
  }) {
    final controller = TextEditingController(
      text: _formatNumberForInput(value),
    );

    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onSubmitted: (text) {
        onChanged(double.tryParse(text));
      },
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: backgroundColor,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 11,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: borderColor),
        ),
      ),
      style: const TextStyle(
        fontSize: 11,
        color: _CreateSaleScreenState.primaryColor,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // DISCOUNT
  // ---------------------------------------------------------------------------

  Widget _buildDiscountSection() {
    return _sectionCard(
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Discount',
                  style: TextStyle(
                    color: _CreateSaleScreenState.primaryColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Enter a fixed amount discount.',
                  style: TextStyle(color: tertiaryColor, fontSize: 10),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 130,
            child: TextField(
              controller: _discountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) {
                setState(() {});
              },
              decoration: InputDecoration(
                prefixText: '₹ ',
                filled: true,
                fillColor: backgroundColor,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: borderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: borderColor),
                ),
              ),
              style: const TextStyle(
                fontSize: 12,
                color: _CreateSaleScreenState.primaryColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SALE SUMMARY
  // ---------------------------------------------------------------------------

  double get _subtotal {
    return _saleItems.fold(0, (sum, item) => sum + item.lineTotal);
  }

  double get _discount {
    final value = double.tryParse(_discountController.text.trim()) ?? 0;

    if (value < 0) return 0;

    if (value > _subtotal) {
      return _subtotal;
    }

    return value;
  }

  double get _taxableAmount {
    final value = _subtotal - _discount;

    return value < 0 ? 0 : value;
  }

  double get _totalGst {
    if (_subtotal == 0) return 0.0;
    double total = 0;
    for (final item in _saleItems) {
      final exclusivePrice = item.sellingPrice / (1 + (item.gstRate / 100));
      double itemTaxable = exclusivePrice * item.quantity;
      if (_discount > 0 && _subtotal > 0) {
        final ratio = itemTaxable / _subtotal;
        itemTaxable -= (_discount * ratio);
      }
      total += itemTaxable * (item.gstRate / 100);
    }
    return total;
  }

  double get _cgstAmount => _totalGst / 2;
  double get _sgstAmount => _totalGst / 2;

  double get _deliveryCharges {
    final value = double.tryParse(_deliveryChargesController.text.trim()) ?? 0;

    return value < 0 ? 0 : value;
  }

  double get _rawGrandTotal {
    final total = _taxableAmount + _totalGst + _deliveryCharges;

    return total < 0 ? 0 : total;
  }

  double get _roundOff {
    if (!_enableRoundOff) return 0.0;
    final raw = _rawGrandTotal;
    if (_roundToNearestRupee) {
      final rounded = raw.roundToDouble();
      return double.parse((rounded - raw).toStringAsFixed(2));
    } else {
      final rounded = double.parse(raw.toStringAsFixed(2));
      return double.parse((rounded - raw).toStringAsFixed(3));
    }
  }

  double get _grandTotal {
    if (!_enableRoundOff) return _rawGrandTotal;
    final raw = _rawGrandTotal;
    if (_roundToNearestRupee) {
      return raw.roundToDouble();
    } else {
      return double.parse(raw.toStringAsFixed(2));
    }
  }

  Widget _buildDeliveryChargesSection() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Delivery Charges',
            style: TextStyle(
              color: _CreateSaleScreenState.primaryColor,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Add delivery charges if applicable.',
            style: TextStyle(color: tertiaryColor, fontSize: 11),
          ),
          const SizedBox(height: 10),
          _compactField(
            controller: _deliveryChargesController,
            label: 'Delivery Charges',
            icon: Icons.local_shipping_outlined,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
        ],
      ),
    );
  }

  Widget _buildSaleSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _CreateSaleScreenState.primaryColor,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Sale Summary',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 12),

          _summaryRow('Subtotal', _formatCurrency(_subtotal)),

          const SizedBox(height: 8),

          _summaryRow('Discount', '- ${_formatCurrency(_discount)}'),

          const SizedBox(height: 8),

          _summaryRow('Taxable Amount', _formatCurrency(_taxableAmount)),

          const SizedBox(height: 8),

          _summaryRow('CGST', _formatCurrency(_cgstAmount)),

          const SizedBox(height: 8),

          _summaryRow('SGST', _formatCurrency(_sgstAmount)),

          const SizedBox(height: 8),

          _summaryRow('Total GST', _formatCurrency(_totalGst)),

          const SizedBox(height: 8),

          _summaryRow('Delivery Charges', _formatCurrency(_deliveryCharges)),

          if (_enableRoundOff && _roundOff.abs() > 0.0001) ...[
            const SizedBox(height: 8),
            _summaryRow(
              'Round Off',
              '${_roundOff >= 0 ? '+' : ''}${_roundOff.toStringAsFixed(2)}',
            ),
          ],

          const SizedBox(height: 8),
          InkWell(
            onTap: () {
              setState(() {
                _roundToNearestRupee = !_roundToNearestRupee;
              });
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      _roundToNearestRupee
                          ? Icons.check_box
                          : Icons.check_box_outline_blank,
                      size: 15,
                      color: Colors.white70,
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Round off to nearest ₹',
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
                Text(
                  _roundToNearestRupee ? 'ON' : 'OFF',
                  style: TextStyle(
                    color: _roundToNearestRupee
                        ? Colors.white
                        : Colors.white54,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Divider(
              color: Colors.white.withValues(alpha: 0.15),
              height: 1,
            ),
          ),

          Wrap(
            alignment: WrapAlignment.spaceBetween,
            runSpacing: 4,
            children: [
              const Text(
                'Grand Total',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                _formatCurrency(_grandTotal),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      runSpacing: 4,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
  // ---------------------------------------------------------------------------
  // PAYMENT
  // ---------------------------------------------------------------------------

  Widget _buildPaymentSection() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Payment Method',
            style: TextStyle(
              color: _CreateSaleScreenState.primaryColor,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Choose how this sale will be settled.',
            style: TextStyle(color: tertiaryColor, fontSize: 11),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _paymentChoice(
                value: 'cash',
                label: 'Cash',
                icon: Icons.payments_outlined,
              ),
              _paymentChoice(
                value: 'upi',
                label: 'UPI',
                icon: Icons.qr_code_scanner_outlined,
              ),
              _paymentChoice(
                value: 'credit',
                label: 'Credit',
                icon: Icons.account_balance_wallet_outlined,
              ),
              _paymentChoice(
                value: 'cod',
                label: 'COD',
                icon: Icons.local_shipping_outlined,
              ),
            ],
          ),
          const SizedBox(height: 9),
          if (_paymentType == 'upi') ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.qr_code_scanner,
                        color: Color(0xFF16A34A),
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'UPI Payment: Collect ${_formatCurrency(_grandTotal)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF166534),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _compactField(
                    controller: _upiReferenceController,
                    label: 'UPI UTR / Reference No. (Optional)',
                    hint: 'e.g. 3124xxxxxxxx',
                  ),
                  const SizedBox(height: 8),
                  _compactField(
                    controller: _upiNotesController,
                    label: 'UPI Payment Note / Remark (Optional)',
                    hint: 'e.g. Paid via GPay / PhonePe / Paytm',
                  ),
                ],
              ),
            ),
          ],
          if (_paymentType == 'credit') ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: const [
                          Icon(
                            Icons.payments_outlined,
                            color: secondaryColor,
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Receive Partial / Advance Payment?',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                              color: _CreateSaleScreenState.primaryColor,
                            ),
                          ),
                        ],
                      ),
                      Switch.adaptive(
                        value: _enablePartialPayment,
                        activeColor: secondaryColor,
                        onChanged: (val) {
                          setState(() {
                            _enablePartialPayment = val;
                          });
                        },
                      ),
                    ],
                  ),
                  if (_enablePartialPayment) ...[
                    const SizedBox(height: 10),
                    _compactField(
                      controller: _partialAmountController,
                      label: 'Initial Amount Paid (₹) *',
                      hint: 'Enter advance or partial amount',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Text(
                          'Payment Mode: ',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: tertiaryColor,
                          ),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label:
                              const Text('Cash', style: TextStyle(fontSize: 11)),
                          selected: _partialPaymentMode == 'cash',
                          selectedColor: const Color(0xFFFFF7ED),
                          onSelected: (sel) {
                            if (sel) {
                              setState(() => _partialPaymentMode = 'cash');
                            }
                          },
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label:
                              const Text('UPI', style: TextStyle(fontSize: 11)),
                          selected: _partialPaymentMode == 'upi',
                          selectedColor: const Color(0xFFFFF7ED),
                          onSelected: (sel) {
                            if (sel) {
                              setState(() => _partialPaymentMode = 'upi');
                            }
                          },
                        ),
                      ],
                    ),
                    if (_partialPaymentMode == 'upi') ...[
                      const SizedBox(height: 8),
                      _compactField(
                        controller: _partialReferenceController,
                        label: 'UPI UTR / Reference No. (Optional)',
                        hint: 'e.g. 3124xxxxxxxx',
                      ),
                    ],
                    const SizedBox(height: 8),
                    _compactField(
                      controller: _partialNotesController,
                      label: 'Payment Note / Remark (Optional)',
                      hint: 'e.g. Advance paid today',
                    ),
                    const SizedBox(height: 8),
                    Builder(
                      builder: (context) {
                        final partialPaid = double.tryParse(
                                _partialAmountController.text.trim()) ??
                            0.0;
                        final remaining = (_grandTotal - partialPaid)
                            .clamp(0.0, _grandTotal);
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: backgroundColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Remaining credit balance: ${_formatCurrency(remaining)} (Added to customer ledger)',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: _CreateSaleScreenState.primaryColor,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (_paymentType == 'credit' && _selectedCustomer == null) ...[
            const SizedBox(height: 8),
            _infoBox(
              'Credit sales require a saved customer account. '
              'When New Customer is selected, the account is created automatically before the sale is created.',
              warning: true,
            ),
          ],
          if (_paymentType == 'cod' && _selectedCustomer == null) ...[
            const SizedBox(height: 8),
            _infoBox(
              'COD sales require a saved customer account. '
              'When New Customer is selected, the account is created automatically before the sale is created.',
              warning: true,
            ),
          ],
        ],
      ),
    );
  }

  Widget _paymentChoice({
    required String value,
    required String label,
    required IconData icon,
  }) {
    final selected = _paymentType == value;

    return InkWell(
      onTap: () {
        setState(() {
          _paymentType = value;
        });
      },
      borderRadius: BorderRadius.circular(9),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFF7ED) : Colors.white,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected ? secondaryColor : borderColor,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: selected ? secondaryColor : tertiaryColor,
              size: 18,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                color: selected ? secondaryColor : primaryColor,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // DELIVERY
  // ---------------------------------------------------------------------------

  Widget _buildDeliverySection() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Fulfillment',
            style: TextStyle(
              color: _CreateSaleScreenState.primaryColor,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Choose whether the customer takes the goods or they are delivered.',
            style: TextStyle(color: tertiaryColor, fontSize: 11),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _deliveryChoice(
                  value: 'DELIVERY',
                  label: 'Delivery',
                  icon: Icons.local_shipping_outlined,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _deliveryChoice(
                  value: 'TAKE_AWAY',
                  label: 'Take Away',
                  icon: Icons.shopping_bag_outlined,
                ),
              ),
            ],
          ),
          if (_deliveryType == 'DELIVERY') ...[
            const SizedBox(height: 10),
            TextField(
              controller: _deliveryAddressController,
              minLines: 2,
              maxLines: 3,
              decoration: _inputDecoration(
                label: 'Delivery Address',
                hint: 'Enter the complete delivery address',
                prefixIcon: Icons.location_on_outlined,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _deliveryChoice({
    required String value,
    required String label,
    required IconData icon,
  }) {
    final selected = _deliveryType == value;

    return InkWell(
      onTap: () {
        setState(() {
          _deliveryType = value;
        });
      },
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFF7ED) : Colors.white,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected ? secondaryColor : borderColor,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: selected ? secondaryColor : tertiaryColor,
              size: 18,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                color: selected ? secondaryColor : primaryColor,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // FINISH / CREATE SALE
  // ---------------------------------------------------------------------------

  Widget _buildFinishButton() {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: FilledButton.icon(
        onPressed: _isCreatingSale ? null : _createSale,
        icon: _isCreatingSale
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.check_circle_outline, size: 20),
        label: Text(
          _isCreatingSale
              ? (_isNewCustomer
                    ? 'Creating customer and sale...'
                    : 'Creating Sale...')
              : 'Create Sale  •  ${_formatCurrency(_grandTotal)}',
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: _CreateSaleScreenState.secondaryColor,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  Future<void> _createSale() async {
    if (_isCreatingSale) return;

    if (_saleItems.isEmpty) {
      _showMessage('Add at least one product.');
      return;
    }

    if (_sellingBranchId.isEmpty || _fulfillmentBranchId.isEmpty) {
      _showMessage('Select both selling and fulfillment branches.');
      return;
    }

    if (_grandTotal <= 0) {
      _showMessage('Sale total must be greater than zero.');
      return;
    }

    final discountValue = _discount;

    if (discountValue < 0 || discountValue > _subtotal) {
      _showMessage('Enter a valid discount.');
      return;
    }

    final deliveryAddress = _deliveryAddressController.text.trim();
    final deliveryData = _deliveryType == 'DELIVERY'
        ? <String, dynamic>{'deliveryAddress': deliveryAddress}
        : null;

    if (deliveryData != null && deliveryAddress.isEmpty) {
      _showMessage('Enter the delivery address.');
      return;
    }

    final requiresSavedCustomer =
        (_paymentType == 'credit' || _paymentType == 'cod');
    final needsAutoCustomerCreation = _isNewCustomer;

    // -------------------------------------------------------------------------
    // CUSTOMER VALIDATION
    // -------------------------------------------------------------------------

    String? customerId;
    String customerName = '';
    String customerPhone = '';

    if (_selectedCustomer != null) {
      customerId = _customerId(_selectedCustomer!);

      customerName = _customerName(_selectedCustomer!);

      customerPhone = _customerPhone(_selectedCustomer!);

      if (customerId.isEmpty) {
        _showMessage('Selected customer has no valid ID.');
        return;
      }
    } else if (_isNewCustomer) {
      customerName = _newCustomerNameController.text.trim();

      customerPhone = _newCustomerPhoneController.text.trim();

      if (customerName.isEmpty) {
        _showMessage('Enter the new customer name.');
        return;
      }
    } else if (_isWalkIn) {
      customerName = _walkInNameController.text.trim();

      customerPhone = _walkInPhoneController.text.trim();
    } else {
      _showMessage('Select a customer, New Customer, or Walk-in.');
      return;
    }

    // -------------------------------------------------------------------------
    // CREDIT / COD REQUIRE SAVED CUSTOMER
    // -------------------------------------------------------------------------

    if (requiresSavedCustomer &&
        !needsAutoCustomerCreation &&
        (customerId == null || customerId.isEmpty)) {
      _showMessage(
        '${_paymentType == 'credit' ? 'Credit' : 'COD'} '
        'sales require a saved customer.',
      );
      return;
    }

    // -------------------------------------------------------------------------
    // SITE VALIDATION
    // -------------------------------------------------------------------------

    String? siteId;

    if (_selectedSite != null) {
      siteId = _siteId(_selectedSite!);

      if (customerId == null || customerId.isEmpty) {
        _showMessage('A customer is required when selecting a site.');
        return;
      }

      if (siteId.isEmpty) {
        _showMessage('Selected site has no valid ID.');
        return;
      }
    }

    bool customerCreatedSuccessfully = false;

    if (!mounted) return;

    setState(() {
      _isCreatingSale = true;
    });

    if (needsAutoCustomerCreation) {
      try {
        final createdCustomer = await _customerService.createCustomer(
          name: customerName,
          phone: customerPhone.isEmpty ? null : customerPhone,
          customerType: 'Retailer',
        );

        customerId = _firstString(createdCustomer, ['_id', 'id']);

        if (customerId.isEmpty) {
          throw Exception(
            'Customer creation succeeded but no valid customer ID was returned.',
          );
        }

        customerName = _customerName(createdCustomer);

        customerPhone = _customerPhone(createdCustomer);

        customerCreatedSuccessfully = true;

        if (!mounted) return;

        setState(() {
          _isNewCustomer = false;
          _selectedCustomer = createdCustomer;
          _customerController.text = customerName;
          _selectedSite = null;
          _customerSites = [];
        });
      } catch (error) {
        if (!mounted) return;

        setState(() {
          _isCreatingSale = false;
        });

        _showMessage(
          'Customer creation failed: '
          '${_readErrorMessage(error)}',
        );
        return;
      }
    }

    // -------------------------------------------------------------------------
    // SALE DATA
    // -------------------------------------------------------------------------

    final saleData = <String, dynamic>{
      if (customerId != null && customerId.isNotEmpty) 'customerId': customerId,

      if (customerName.isNotEmpty) 'customerName': customerName,

      if (customerPhone.isNotEmpty) 'customerPhone': customerPhone,

      'sellingBranchId': _sellingBranchId,
      'fulfillmentBranchId': _fulfillmentBranchId,
      'saleDate': _selectedSaleDate.toIso8601String(),
      'subtotal': _subtotal,
      'discount': discountValue,
      'taxableAmount': _taxableAmount,
      'cgstAmount': _cgstAmount,
      'sgstAmount': _sgstAmount,
      'igstAmount': 0,
      'taxAmount': _totalGst,
      'deliveryCharges': _deliveryCharges,
      'roundOff': _roundOff,
      'totalAmount': _grandTotal,
      'paymentType': _paymentType,
      'invoiceRequired': true,

      if (siteId != null && siteId.isNotEmpty) 'siteId': siteId,

      'notes': _buildSaleNotes(),
    };

    // -------------------------------------------------------------------------
    // ITEMS
    // -------------------------------------------------------------------------

    final items = _saleItems.map((item) {
      final unit = item.unit.trim().isNotEmpty ? item.unit.trim() : 'Nos';
      return <String, dynamic>{
        'productId': item.productId,
        'productName': item.productName,
        'quantity': item.quantity,
        'unit': unit,
        'sellingPrice': item.sellingPrice,
        'lineTotal': item.lineTotal,
      };
    }).toList();

    // -------------------------------------------------------------------------
    // PAYMENT DATA
    // -------------------------------------------------------------------------

    Map<String, dynamic>? paymentData;

    if (_paymentType == 'cash') {
      paymentData = {
        'amount': _grandTotal,
        'paymentMode': 'cash',
        'paymentDate': DateTime.now().toIso8601String(),
        'branchId': _sellingBranchId,
      };
    } else if (_paymentType == 'upi') {
      paymentData = {
        'amount': _grandTotal,
        'paymentMode': 'upi',
        'paymentDate': DateTime.now().toIso8601String(),
        'branchId': _sellingBranchId,
        if (_upiReferenceController.text.trim().isNotEmpty)
          'referenceNumber': _upiReferenceController.text.trim(),
        if (_upiNotesController.text.trim().isNotEmpty)
          'notes': _upiNotesController.text.trim(),
      };
    } else if (_paymentType == 'credit' && _enablePartialPayment) {
      final partialAmount =
          double.tryParse(_partialAmountController.text.trim()) ?? 0.0;
      if (partialAmount > 0) {
        if (partialAmount > _grandTotal + 0.05) {
          _showMessage(
            'Partial payment cannot exceed the total bill of ${_formatCurrency(_grandTotal)}',
          );
          if (mounted) {
            setState(() {
              _isCreatingSale = false;
            });
          }
          return;
        }
        paymentData = {
          'amount': partialAmount,
          'paymentMode': _partialPaymentMode,
          'paymentDate': DateTime.now().toIso8601String(),
          'branchId': _sellingBranchId,
          if (_partialPaymentMode == 'upi' &&
              _partialReferenceController.text.trim().isNotEmpty)
            'referenceNumber': _partialReferenceController.text.trim(),
          if (_partialNotesController.text.trim().isNotEmpty)
            'notes': _partialNotesController.text.trim(),
        };
      }
    }

    if (!mounted) return;

    setState(() {
      _isCreatingSale = true;
    });

    try {
      final result = await _saleService.createSale(
        saleData: saleData,
        items: items,
        paymentData: paymentData,
        deliveryData: deliveryData,
      );

      if (!mounted) return;

      final sale = result['sale'];

      final invoiceNumber = sale is Map
          ? sale['invoiceNumber']?.toString()
          : null;

      final saleId = sale is Map
          ? (sale['_id'] ?? sale['id'])?.toString()
          : null;

      setState(() {
        _isCreatingSale = false;
      });

      await _showSaleCreatedDialog(invoiceNumber, saleId);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isCreatingSale = false;
      });

      final errorMessage = _readErrorMessage(error);

      _showMessage(
        customerCreatedSuccessfully
            ? 'Customer created successfully, but sale creation failed. $errorMessage'
            : errorMessage,
      );
    }
  }

  String _buildSaleNotes() {
    final branchName = _branchName(_fulfillmentBranchId);

    if (_deliveryType == 'TAKE_AWAY') {
      return 'Fulfillment: Take Away | '
          'Branch: $branchName';
    }

    return 'Fulfillment: Delivery | '
        'Branch: $branchName';
  }

  Future<void> _showSaleCreatedDialog(String? invoiceNumber, String? saleId) async {
    bool navigatedToInvoice = false;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          icon: const Icon(Icons.check_circle, color: Colors.green, size: 48),
          title: const Text(
            'Sale Created',
            style: TextStyle(color: _CreateSaleScreenState.primaryColor, fontWeight: FontWeight.w800),
          ),
          content: Text(
            invoiceNumber == null
                ? 'The sale was created successfully.'
                : 'Invoice $invoiceNumber was created successfully.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: tertiaryColor, fontSize: 13),
          ),
          actions: [
            if (saleId != null && saleId.isNotEmpty)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    navigatedToInvoice = true;
                    Navigator.of(dialogContext).pop();
                    context.go('/sales/$saleId');
                  },
                  icon: const Icon(Icons.receipt_long, size: 18),
                  label: const Text('View Invoice'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            if (saleId != null && saleId.isNotEmpty) const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text('Done'),
              ),
            ),
          ],
        );
      },
    );

    if (!mounted || navigatedToInvoice) return;

    if (context.canPop()) {
      context.pop(true);
    } else {
      context.go('/sales');
    }
  }

  // ---------------------------------------------------------------------------
  // COMMON UI
  // ---------------------------------------------------------------------------

  Widget _sectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: borderColor),
      ),
      child: child,
    );
  }

  Widget _customerModeChoice({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 38,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFF7ED) : backgroundColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? secondaryColor : borderColor,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: selected ? secondaryColor : tertiaryColor,
            fontWeight: FontWeight.w700,
            fontSize: 11,
          ),
        ),
      ),
    );
  }

  Widget _compactField({
    required TextEditingController controller,
    required String label,
    String? hint,
    IconData? icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    ValueChanged<String>? onChanged,
    List<TextInputFormatter>? inputFormatters,
  }) {
    final formatters = inputFormatters ??
        (keyboardType == TextInputType.phone
            ? [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ]
            : null);

    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: formatters,
      maxLines: maxLines,
      onChanged: onChanged,
      decoration: _inputDecoration(label: label, hint: hint, prefixIcon: icon),
      style: const TextStyle(color: _CreateSaleScreenState.primaryColor, fontSize: 12),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    String? hint,
    IconData? prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: prefixIcon == null
          ? null
          : Icon(prefixIcon, size: 19, color: tertiaryColor),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      labelStyle: const TextStyle(color: tertiaryColor, fontSize: 11),
      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: secondaryColor, width: 1.3),
      ),
    );
  }

  Widget _smallBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: tertiaryColor,
          fontSize: 8,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _infoBox(String text, {bool warning = false}) {
    final color = warning ? Colors.orange : tertiaryColor;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: warning
            ? Colors.orange.withValues(alpha: 0.08)
            : backgroundColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: warning ? Colors.orange.withValues(alpha: 0.2) : borderColor,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            warning ? Icons.warning_amber_outlined : Icons.info_outline,
            color: color,
            size: 17,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: color, fontSize: 10, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // HELPERS
  // ---------------------------------------------------------------------------

  String _readErrorMessage(Object error) {
    final text = error.toString();

    if (text.startsWith('Exception: ')) {
      return text.substring(11);
    }

    return text;
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${date.day.toString().padLeft(2, '0')} '
        '${months[date.month - 1]} '
        '${date.year}';
  }

  String _formatCurrency(double value) {
    return '₹ ${_formatIndianNumber(value)}';
  }

  String _formatIndianNumber(double value) {
    final fixed = value.toStringAsFixed(2);

    final parts = fixed.split('.');

    final integerPart = parts[0];
    final decimalPart = parts[1];

    if (integerPart.length <= 3) {
      return '$integerPart.$decimalPart';
    }

    String lastThree = integerPart.substring(integerPart.length - 3);

    String remaining = integerPart.substring(0, integerPart.length - 3);

    final groups = <String>[];

    while (remaining.length > 2) {
      groups.insert(0, remaining.substring(remaining.length - 2));

      remaining = remaining.substring(0, remaining.length - 2);
    }

    if (remaining.isNotEmpty) {
      groups.insert(0, remaining);
    }

    return '${groups.join(',')},$lastThree.$decimalPart';
  }

  String _formatNumberForInput(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }

    return value.toStringAsFixed(2);
  }

  String _customerId(Map<String, dynamic> customer) {
    return _firstString(customer, ['_id', 'id', 'customerId']);
  }

  String _customerName(Map<String, dynamic> customer) {
    return _firstString(customer, ['name', 'customerName', 'customer_name']);
  }

  String _customerPhone(Map<String, dynamic> customer) {
    return _firstString(customer, [
      'phone',
      'mobile',
      'phoneNumber',
      'contactPhone',
    ]);
  }

  String _customerCode(Map<String, dynamic> customer) {
    return _firstString(customer, ['customerCode', 'code']);
  }

  String _customerType(Map<String, dynamic> customer) {
    final type = _firstString(customer, ['customerType', 'type']);

    if (type.toLowerCase() == 'walk-in') {
      return 'WALK-IN';
    }

    return type;
  }

  String _siteId(Map<String, dynamic> site) {
    return _firstString(site, ['_id', 'id', 'siteId']);
  }

  String _siteName(Map<String, dynamic> site) {
    return _firstString(site, ['siteName', 'name']);
  }

  String _productId(Map<String, dynamic> product) {
    return _firstString(product, ['_id', 'id', 'productId']);
  }

  String _productName(Map<String, dynamic> product) {
    return _firstString(product, ['name', 'productName', 'product_name']);
  }

  String _productCode(Map<String, dynamic> product) {
    return _firstString(product, ['productCode', 'code', 'sku']);
  }

  String _productUnit(Map<String, dynamic> product) {
    final unit = _firstString(product, ['unit', 'unitName']);
    return unit.isEmpty ? 'Nos' : unit;
  }

  double _productGstRate(Map<String, dynamic> product) {
    final value = _firstValue(product, ['gstRate']);
    if (value == null) return 0.0;
    if (value is Map && value.containsKey(r'$numberDecimal')) {
      return double.tryParse(value[r'$numberDecimal'].toString()) ?? 0.0;
    }
    return double.tryParse(value.toString()) ?? 0.0;
  }

  double _productSellingPrice(Map<String, dynamic> product) {
    final value = _firstValue(product, [
      'sellingPrice',
      'price',
      'salePrice',
      'currentPrice',
    ]);

    return _toDouble(value);
  }

  String _firstString(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final value = map[key];

      if (value == null) continue;

      final text = value.toString().trim();

      if (text.isNotEmpty) {
        return text;
      }
    }

    return '';
  }

  dynamic _firstValue(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      if (map.containsKey(key) && map[key] != null) {
        return map[key];
      }
    }

    return null;
  }

  double _toDouble(dynamic value) {
    return DecimalUtils.toDouble(value);
  }

  String _branchName(String branchId) {
    for (final branch in _branches) {
      if (branch['_id']?.toString() == branchId) {
        final code = branch['code']?.toString() ?? '';
        final name = branch['name']?.toString() ?? '';
        final address = branch['address']?.toString() ?? '';
        return [
          code,
          name,
          address,
        ].where((part) => part.isNotEmpty).toSet().join(' • ');
      }
    }

    return 'Unknown Branch';
  }
}

// =============================================================================
// SALE ITEM
// =============================================================================

class _SaleItem {
  final String productId;
  final String productName;
  final String unit;
  final double quantity;
  final double sellingPrice;
  final double gstRate;

  const _SaleItem({
    required this.gstRate,
    required this.productId,
    required this.productName,
    required this.unit,
    required this.quantity,
    required this.sellingPrice,
  });

  double get lineTotal {
    final exclusivePrice = sellingPrice / (1 + (gstRate / 100));
    return quantity * exclusivePrice;
  }

  _SaleItem copyWith({
    String? productId,
    String? productName,
    String? unit,
    double? quantity,
    double? sellingPrice,
    double? gstRate,
  }) {
    return _SaleItem(
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      unit: unit ?? this.unit,
      quantity: quantity ?? this.quantity,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      gstRate: gstRate ?? this.gstRate,
    );
  }
}


class _CreateSaleAddSiteDialog extends StatefulWidget {
  final String customerId;
  final CustomerSiteService customerSiteService;

  const _CreateSaleAddSiteDialog({
    required this.customerId,
    required this.customerSiteService,
  });

  @override
  State<_CreateSaleAddSiteDialog> createState() =>
      _CreateSaleAddSiteDialogState();
}

class _CreateSaleAddSiteDialogState extends State<_CreateSaleAddSiteDialog> {
  final _siteNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _contactPersonController = TextEditingController();
  final _contactPhoneController = TextEditingController();
  final _notesController = TextEditingController();
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _siteNameController.dispose();
    _addressController.dispose();
    _contactPersonController.dispose();
    _contactPhoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _saveSite() async {
    final siteName = _siteNameController.text.trim();
    final address = _addressController.text.trim();

    if (siteName.isEmpty || address.isEmpty) {
      setState(() {
        _errorMessage = 'Site name and address are required.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await widget.customerSiteService.createCustomerSite(
        customerId: widget.customerId,
        siteName: siteName,
        siteAddress: address,
        contactPerson: _contactPersonController.text.trim().isNotEmpty
            ? _contactPersonController.text.trim()
            : null,
        contactPhone: _contactPhoneController.text.trim().isNotEmpty
            ? _contactPhoneController.text.trim()
            : null,
        notes: _notesController.text.trim().isNotEmpty
            ? _notesController.text.trim()
            : null,
      );

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'Add New Site',
        style: TextStyle(
          color: _CreateSaleScreenState.primaryColor,
          fontWeight: FontWeight.w700,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(8),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: Colors.red.shade700, fontSize: 13),
                ),
              ),
            ],
            TextFormField(
              controller: _siteNameController,
              decoration: const InputDecoration(
                labelText: 'Site Name *',
                hintText: 'Example: Patel Residence',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _addressController,
              decoration: const InputDecoration(
                labelText: 'Site Address *',
                hintText: 'Full delivery address',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _contactPersonController,
              decoration: const InputDecoration(
                labelText: 'Contact Person',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _contactPhoneController,
              decoration: const InputDecoration(
                labelText: 'Contact Phone',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'Notes',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              maxLines: 2,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _saveSite,
          style: FilledButton.styleFrom(
            backgroundColor: _CreateSaleScreenState.secondaryColor,
          ),
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Save Site'),
        ),
      ],
    );
  }
}
