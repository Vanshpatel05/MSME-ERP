import 'package:flutter/material.dart';

import '../../services/customer_service.dart';
import '../../services/customer_site_service.dart';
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

  final TextEditingController _cgstController =
      TextEditingController(text: '0');

  final TextEditingController _sgstController =
      TextEditingController(text: '0');

  final TextEditingController _igstController =
      TextEditingController(text: '0');

  final TextEditingController _deliveryChargesController =
      TextEditingController(text: '0');

 
  // ---------------------------------------------------------------------------
  // SERVICES
  // ---------------------------------------------------------------------------

  final CustomerService _customerService = CustomerService();
  final CustomerSiteService _customerSiteService =
      CustomerSiteService();
  final ProductService _productService = ProductService();
  final SaleService _saleService = SaleService();

  // ---------------------------------------------------------------------------
  // CONTROLLERS
  // ---------------------------------------------------------------------------

  final TextEditingController _customerController =
      TextEditingController();

  final TextEditingController _productController =
      TextEditingController();

  final TextEditingController _quantityController =
      TextEditingController(text: '1');

  final TextEditingController _priceController =
      TextEditingController();

  final TextEditingController _discountController =
      TextEditingController(text: '0');
  

  final TextEditingController _newCustomerNameController =
      TextEditingController();

  final TextEditingController _newCustomerPhoneController =
      TextEditingController();

  final TextEditingController _walkInNameController =
      TextEditingController();

  final TextEditingController _walkInPhoneController =
      TextEditingController();

  // ---------------------------------------------------------------------------
  // DATA
  // ---------------------------------------------------------------------------

  List<Map<String, dynamic>> _customers = [];
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _customerSites = [];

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

  String _sellingBranchId =
      '6a7b581dad8de3b1dc976f64';

  String _fulfillmentBranchId =
      '6a7b581dad8de3b1dc976f64';

  String _paymentType = 'cash';

  String _deliveryType = 'DELIVERY';

  bool _isCreatingSale = false;

  // ---------------------------------------------------------------------------
  // BRANCH DATA
  // ---------------------------------------------------------------------------

  final List<Map<String, String>> _branches = const [
    {
      'id': '6a7b581dad8de3b1dc976f64',
      'code': 'DCD-01',
      'name': 'Dipika Cement Depo',
      'location': 'Highway',
    },
    {
      'id': '6a7b58c1ad8de3b1dc976f65',
      'code': 'DCD-02',
      'name': 'Dipika Cement Depo',
      'location': 'Ganj Bazaar',
    },
  ];

  // ---------------------------------------------------------------------------
  // INIT / DISPOSE
  // ---------------------------------------------------------------------------

  @override
  void initState() {
    super.initState();

    _customerController.addListener(_onCustomerSearchChanged);
    _productController.addListener(_onProductSearchChanged);
    _discountController.addListener(_refreshSaleSummary);
    _cgstController.addListener(_refreshSaleSummary);
    _sgstController.addListener(_refreshSaleSummary);
    _igstController.addListener(_refreshSaleSummary);
    _deliveryChargesController.addListener(_refreshSaleSummary);
    _loadCustomers();
    _loadProducts();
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
    _cgstController.dispose();
    _sgstController.dispose();
    _igstController.dispose();
    _deliveryChargesController.dispose();
    _newCustomerNameController.dispose();
    _newCustomerPhoneController.dispose();
    _walkInNameController.dispose();
    _walkInPhoneController.dispose();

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

      setState(() {
        _customers = customers;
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

  // ---------------------------------------------------------------------------
  // CUSTOMER SEARCH
  // ---------------------------------------------------------------------------

  void _onCustomerSearchChanged() {
    if (!mounted) return;

    if (_isNewCustomer || _isWalkIn) return;

    setState(() {
      _showCustomerSuggestions =
          _customerController.text.trim().isNotEmpty;
    });
  }

  List<Map<String, dynamic>> get _filteredCustomers {
    final query = _customerController.text.trim().toLowerCase();

    if (query.isEmpty) {
      return [];
    }

    return _customers.where((customer) {
      final type = _customerType(customer).toLowerCase();

      final matchesFilter =
          _customerFilter == 'ALL' ||
          type == _customerFilter.toLowerCase();

      if (!matchesFilter) {
        return false;
      }

      final name = _customerName(customer).toLowerCase();
      final phone = _customerPhone(customer).toLowerCase();
      final code = _customerCode(customer).toLowerCase();

      return name.contains(query) ||
          phone.contains(query) ||
          code.contains(query);
    }).take(12).toList();
  }

  void _selectCustomer(Map<String, dynamic> customer) {
    setState(() {
      _selectedCustomer = customer;
      _isNewCustomer = false;
      _isWalkIn = false;
      _showCustomerSuggestions = false;
      _customerController.text = _customerName(customer);
    });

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

    setState(() {
      _showProductSuggestions =
          _productController.text.trim().isNotEmpty;
    });
  }

  List<Map<String, dynamic>> get _filteredProducts {
    final query = _productController.text.trim().toLowerCase();

    if (query.isEmpty) {
      return [];
    }

    return _products.where((product) {
      final name = _productName(product).toLowerCase();
      final code = _productCode(product).toLowerCase();

      return name.contains(query) || code.contains(query);
    }).take(15).toList();
  }

  void _selectProduct(Map<String, dynamic> product) {
    final price = _productSellingPrice(product);

    setState(() {
      _selectedProduct = product;
      _showProductSuggestions = false;
      _productController.text = _productName(product);
      _priceController.text = price.toStringAsFixed(2);
      _quantityController.text = '1';
    });
  }

  void _clearProductSelection() {
    setState(() {
      _selectedProduct = null;
      _productController.clear();
      _priceController.clear();
      _quantityController.text = '1';
      _showProductSuggestions = false;
    });
  }

  void _addSelectedProduct() {
    if (_selectedProduct == null) {
      _showMessage('Select a product first.');
      return;
    }

    final quantity =
        double.tryParse(_quantityController.text.trim());

    final price =
        double.tryParse(_priceController.text.trim());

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
      final sites =
          await _customerSiteService.getCustomerSites(customerId);

      if (!mounted) return;

      setState(() {
        _customerSites = sites;

        if (_selectedSite != null) {
          final selectedId = _siteId(_selectedSite!);

          final stillExists = sites.any(
            (site) => _siteId(site) == selectedId,
          );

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
      _showMessage(
        'Select a saved customer before adding a site.',
      );
      return;
    }

    final siteCodeController = TextEditingController();
    final siteNameController = TextEditingController();
    final addressController = TextEditingController();
    final contactPersonController = TextEditingController();
    final contactPhoneController = TextEditingController();
    final notesController = TextEditingController();

    bool isSaving = false;

    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: !isSaving,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              Future<void> saveSite() async {
                final siteCode =
                    siteCodeController.text.trim();

                final siteName =
                    siteNameController.text.trim();

                final address =
                    addressController.text.trim();

                if (siteCode.isEmpty ||
                    siteName.isEmpty ||
                    address.isEmpty) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Site code, site name and address are required.',
                      ),
                    ),
                  );
                  return;
                }

                setDialogState(() {
                  isSaving = true;
                });

                try {
                  await _customerSiteService.createCustomerSite(
                    siteCode: siteCode,
                    customerId: _customerId(_selectedCustomer!),
                    siteName: siteName,
                    siteAddress: address,
                    contactPerson:
                        contactPersonController.text.trim().isEmpty
                            ? null
                            : contactPersonController.text.trim(),
                    contactPhone:
                        contactPhoneController.text.trim().isEmpty
                            ? null
                            : contactPhoneController.text.trim(),
                    notes:
                        notesController.text.trim().isEmpty
                            ? null
                            : notesController.text.trim(),
                  );

                  if (!mounted) return;

                  Navigator.of(dialogContext).pop();

                  await _loadCustomerSites(
                    _customerId(_selectedCustomer!),
                  );

                  _showMessage('Customer site added.');
                } catch (error) {
                  if (!dialogContext.mounted) return;

                  setDialogState(() {
                    isSaving = false;
                  });

                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(
                      content: Text(
                        _readErrorMessage(error),
                      ),
                    ),
                  );
                }
              }

              return AlertDialog(
                title: const Text(
                  'Add New Site',
                  style: TextStyle(
                    color: primaryColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _dialogField(
                        controller: siteCodeController,
                        label: 'Site Code',
                        hint: 'Example: SITE-001',
                      ),
                      const SizedBox(height: 10),
                      _dialogField(
                        controller: siteNameController,
                        label: 'Site Name',
                        hint: 'Example: Patel Residence',
                      ),
                      const SizedBox(height: 10),
                      _dialogField(
                        controller: addressController,
                        label: 'Site Address',
                        hint: 'Full delivery address',
                        maxLines: 3,
                      ),
                      const SizedBox(height: 10),
                      _dialogField(
                        controller: contactPersonController,
                        label: 'Contact Person',
                      ),
                      const SizedBox(height: 10),
                      _dialogField(
                        controller: contactPhoneController,
                        label: 'Contact Phone',
                        keyboardType: TextInputType.phone,
                      ),
                      const SizedBox(height: 10),
                      _dialogField(
                        controller: notesController,
                        label: 'Notes',
                        maxLines: 2,
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: isSaving
                        ? null
                        : () => Navigator.of(dialogContext).pop(),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: isSaving ? null : saveSite,
                    style: FilledButton.styleFrom(
                      backgroundColor: secondaryColor,
                    ),
                    child: isSaving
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
            },
          );
        },
      );
    } finally {
      siteCodeController.dispose();
      siteNameController.dispose();
      addressController.dispose();
      contactPersonController.dispose();
      contactPhoneController.dispose();
      notesController.dispose();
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
        iconTheme: const IconThemeData(
          color: primaryColor,
        ),
        title: const Text(
          'New Sale',
          style: TextStyle(
            color: primaryColor,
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
              padding: EdgeInsets.all(
                isWide ? 24 : 12,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 1100,
                  ),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.stretch,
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
                      _buildGstSection(),
                      const SizedBox(height: 12),
                      _buildDeliveryChargesSection(),
                      const SizedBox(height: 12),
                      _buildSaleSummaryCard(),
                      const SizedBox(height: 12),
                      _buildPaymentSection(),
                      const SizedBox(height: 12),
                      _buildDeliverySection(),
                      const SizedBox(height: 18),
                      _buildFinishButton(),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            );

            return content;
          },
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
              color: primaryColor,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Choose the date for this sale/order.',
            style: TextStyle(
              color: tertiaryColor,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: _pickSaleDate,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 13,
                vertical: 13,
              ),
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: borderColor,
                ),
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
                        color: primaryColor,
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
      firstDate: DateTime(
        now.year,
        now.month,
        now.day,
      ),
      lastDate: DateTime(
        now.year + 2,
        now.month,
        now.day,
      ),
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
                    color: primaryColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (_selectedCustomer != null ||
                  _isNewCustomer ||
                  _isWalkIn)
                TextButton(
                  onPressed: _clearCustomer,
                  child: const Text(
                    'Clear',
                    style: TextStyle(
                      color: secondaryColor,
                      fontSize: 11,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Search an existing customer or create a new sale customer.',
            style: TextStyle(
              color: tertiaryColor,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 10),

          // Customer type choices
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _customerModeChoice(
                label: 'Existing',
                selected:
                    _selectedCustomer != null &&
                    !_isNewCustomer &&
                    !_isWalkIn,
                onTap: () {
                  setState(() {
                    _isNewCustomer = false;
                    _isWalkIn = false;
                  });
                },
              ),
              _customerModeChoice(
                label: 'New Customer',
                selected: _isNewCustomer,
                onTap: _setNewCustomer,
              ),
              _customerModeChoice(
                label: 'Walk-in',
                selected: _isWalkIn,
                onTap: _setWalkIn,
              ),
            ],
          ),

          const SizedBox(height: 10),

          if (!_isNewCustomer && !_isWalkIn)
            _buildExistingCustomerInput(),

          if (_isNewCustomer)
            _buildNewCustomerForm(),

          if (_isWalkIn)
            _buildWalkInForm(),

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
            child: LinearProgressIndicator(
              color: secondaryColor,
            ),
          ),

        if (_showCustomerSuggestions &&
            _filteredCustomers.isNotEmpty)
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
        border: Border.all(
          color: borderColor,
        ),
      ),
      child: Column(
        children: [
          for (int i = 0;
              i < _filteredCustomers.length;
              i++) ...[
            _buildCustomerSuggestionTile(
              _filteredCustomers[i],
            ),
            if (i != _filteredCustomers.length - 1)
              const Divider(
                height: 1,
                color: borderColor,
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildCustomerSuggestionTile(
    Map<String, dynamic> customer,
  ) {
    final name = _customerName(customer);
    final phone = _customerPhone(customer);
    final code = _customerCode(customer);
    final type = _customerType(customer);

    return InkWell(
      onTap: () => _selectCustomer(customer),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 19,
              backgroundColor:
                  const Color(0xFFFFEDD5),
              child: Text(
                name.isEmpty
                    ? '?'
                    : name[0].toUpperCase(),
                style: const TextStyle(
                  color: secondaryColor,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    name.isEmpty ? 'Unnamed Customer' : name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: primaryColor,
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
                    style: const TextStyle(
                      color: tertiaryColor,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            if (type.isNotEmpty)
              _smallBadge(type),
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
        border: Border.all(
          color: borderColor,
        ),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.search_off_outlined,
            size: 18,
            color: tertiaryColor,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'No matching customer found.',
              style: TextStyle(
                color: tertiaryColor,
                fontSize: 11,
              ),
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
        border: Border.all(
          color: const Color(0xFFFED7AA),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: Colors.white,
            child: Text(
              name.isEmpty
                  ? '?'
                  : name[0].toUpperCase(),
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
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty
                      ? 'Customer'
                      : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: primaryColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                if (phone.isNotEmpty)
                  Text(
                    phone,
                    style: const TextStyle(
                      color: tertiaryColor,
                      fontSize: 10,
                    ),
                  ),
                if (code.isNotEmpty)
                  Text(
                    code,
                    style: const TextStyle(
                      color: tertiaryColor,
                      fontSize: 10,
                    ),
                  ),
              ],
            ),
          ),
          if (type.isNotEmpty)
            _smallBadge(type),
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
          'This sale can use the entered name and phone. '
          'A permanent customer account is not created by this screen yet.',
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
        _infoBox(
          'Walk-in sales do not require a saved customer account.',
        ),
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
                  color: primaryColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: _showAddSiteDialog,
              icon: const Icon(
                Icons.add,
                size: 16,
              ),
              label: const Text(
                'Add Site',
                style: TextStyle(
                  fontSize: 11,
                ),
              ),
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
              border: Border.all(
                color: borderColor,
              ),
            ),
            child: const Text(
              'No sites added for this customer.',
              style: TextStyle(
                color: tertiaryColor,
                fontSize: 11,
              ),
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
                  style: const TextStyle(
                    fontSize: 12,
                  ),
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
              color: primaryColor,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Select the branch making the sale and the branch fulfilling it.',
            style: TextStyle(
              color: tertiaryColor,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 11),
          _branchDropdown(
            label: 'Selling Branch',
            value: _sellingBranchId,
            onChanged: (value) {
              if (value == null) return;

              setState(() {
                _sellingBranchId = value;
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
      initialValue: value,
      decoration: _inputDecoration(
        label: label,
        prefixIcon: Icons.store_outlined,
      ),
      items: _branches.map((branch) {
        final id = branch['id']!;
        final code = branch['code']!;
        final location = branch['location']!;

        return DropdownMenuItem<String>(
          value: id,
          child: Text(
            '$code • $location',
            style: const TextStyle(
              fontSize: 12,
            ),
          ),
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
              color: primaryColor,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Search products and add them to this sale.',
            style: TextStyle(
              color: tertiaryColor,
              fontSize: 11,
            ),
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
                      icon: const Icon(
                        Icons.clear,
                        size: 18,
                      ),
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
              child: LinearProgressIndicator(
                color: secondaryColor,
              ),
            ),

          if (_showProductSuggestions &&
              _filteredProducts.isNotEmpty)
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
        border: Border.all(
          color: borderColor,
        ),
      ),
      child: Column(
        children: [
          for (int i = 0;
              i < _filteredProducts.length;
              i++) ...[
            _buildProductSuggestionTile(
              _filteredProducts[i],
            ),
            if (i != _filteredProducts.length - 1)
              const Divider(
                height: 1,
                color: borderColor,
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildProductSuggestionTile(
    Map<String, dynamic> product,
  ) {
    final name = _productName(product);
    final code = _productCode(product);
    final unit = _productUnit(product);
    final price = _productSellingPrice(product);

    return InkWell(
      onTap: () => _selectProduct(product),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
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
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    name.isEmpty
                        ? 'Unnamed Product'
                        : name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: primaryColor,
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
                    style: const TextStyle(
                      color: tertiaryColor,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              _formatCurrency(price),
              style: const TextStyle(
                color: primaryColor,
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
        border: Border.all(
          color: borderColor,
        ),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.search_off_outlined,
            color: tertiaryColor,
            size: 18,
          ),
          SizedBox(width: 8),
          Text(
            'No matching product found.',
            style: TextStyle(
              color: tertiaryColor,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedProductEditor() {
    final product = _selectedProduct!;

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: borderColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _productName(product),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: primaryColor,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${_productCode(product)} • ${_productUnit(product)}',
            style: const TextStyle(
              color: tertiaryColor,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _compactField(
                  controller: _quantityController,
                  label: 'Quantity',
                  hint: '1',
                  keyboardType:
                      const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _compactField(
                  controller: _priceController,
                  label: 'Selling Price',
                  hint: '0.00',
                  keyboardType:
                      const TextInputType.numberWithOptions(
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
              icon: const Icon(
                Icons.add,
                size: 18,
              ),
              label: const Text('Add Product'),
              style: FilledButton.styleFrom(
                backgroundColor: secondaryColor,
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                ),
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
                    color: primaryColor,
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
            style: TextStyle(
              color: tertiaryColor,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 10),
          if (_saleItems.isEmpty)
            _buildEmptyOrderItems()
          else
            Column(
              children: [
                for (int i = 0;
                    i < _saleItems.length;
                    i++) ...[
                  _buildSaleItemCard(
                    _saleItems[i],
                    i,
                  ),
                  if (i != _saleItems.length - 1)
                    const SizedBox(height: 8),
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
      padding: const EdgeInsets.symmetric(
        vertical: 28,
        horizontal: 15,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: borderColor,
        ),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.shopping_cart_outlined,
            color: tertiaryColor,
            size: 35,
          ),
          SizedBox(height: 8),
          Text(
            'No products added',
            style: TextStyle(
              color: primaryColor,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
          SizedBox(height: 3),
          Text(
            'Search for a product above to add it.',
            style: TextStyle(
              color: tertiaryColor,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaleItemCard(
    _SaleItem item,
    int index,
  ) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: borderColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,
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
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.productName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: primaryColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.unit.isEmpty
                          ? ''
                          : 'Unit: ${item.unit}',
                      style: const TextStyle(
                        color: tertiaryColor,
                        fontSize: 9,
                      ),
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
                constraints: const BoxConstraints(
                  minWidth: 32,
                  minHeight: 32,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: _numberEditor(
                  label: 'Quantity',
                  value: item.quantity,
                  onChanged: (value) {
                    if (value == null || value <= 0) return;

                    setState(() {
                      _saleItems[index] =
                          item.copyWith(
                        quantity: value,
                      );
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _numberEditor(
                  label: 'Price',
                  value: item.sellingPrice,
                  onChanged: (value) {
                    if (value == null || value < 0) return;

                    setState(() {
                      _saleItems[index] =
                          item.copyWith(
                        sellingPrice: value,
                      );
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Line Total',
                style: TextStyle(
                  color: tertiaryColor,
                  fontSize: 10,
                ),
              ),
              Text(
                _formatCurrency(item.lineTotal),
                style: const TextStyle(
                  color: primaryColor,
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
      keyboardType:
          const TextInputType.numberWithOptions(
        decimal: true,
      ),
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
          borderSide: const BorderSide(
            color: borderColor,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(
            color: borderColor,
          ),
        ),
      ),
      style: const TextStyle(
        fontSize: 11,
        color: primaryColor,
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
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'Discount',
                  style: TextStyle(
                    color: primaryColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Enter a fixed amount discount.',
                  style: TextStyle(
                    color: tertiaryColor,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 130,
            child: TextField(
              controller: _discountController,
              keyboardType:
                  const TextInputType.numberWithOptions(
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
                contentPadding:
                    const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(
                    color: borderColor,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(
                    color: borderColor,
                  ),
                ),
              ),
              style: const TextStyle(
                fontSize: 12,
                color: primaryColor,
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
  return _saleItems.fold(
    0,
    (sum, item) => sum + item.lineTotal,
  );
}

double get _discount {
  final value =
      double.tryParse(
        _discountController.text.trim(),
      ) ??
      0;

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

double get _cgstAmount {
  final value =
      double.tryParse(
        _cgstController.text.trim(),
      ) ??
      0;

  return value < 0 ? 0 : value;
}

double get _sgstAmount {
  final value =
      double.tryParse(
        _sgstController.text.trim(),
      ) ??
      0;

  return value < 0 ? 0 : value;
}

double get _igstAmount {
  final value =
      double.tryParse(
        _igstController.text.trim(),
      ) ??
      0;

  return value < 0 ? 0 : value;
}

double get _totalGst {
  return _cgstAmount +
      _sgstAmount +
      _igstAmount;
}

double get _deliveryCharges {
  final value =
      double.tryParse(
        _deliveryChargesController.text.trim(),
      ) ??
      0;

  return value < 0 ? 0 : value;
}

double get _grandTotal {
  final total =
      _taxableAmount +
      _totalGst +
      _deliveryCharges;

  return total < 0 ? 0 : total;
}



Widget _buildGstSection() {
  return _sectionCard(
    child: Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        const Text(
          'GST',
          style: TextStyle(
            color: primaryColor,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Enter the applicable GST amounts for this sale.',
          style: TextStyle(
            color: tertiaryColor,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 10),

        Row(
          children: [
            Expanded(
              child: _compactField(
                controller: _cgstController,
                label: 'CGST',
                hint: '0',
                keyboardType:
                    const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _compactField(
                controller: _sgstController,
                label: 'SGST',
                hint: '0',
                keyboardType:
                    const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _compactField(
                controller: _igstController,
                label: 'IGST',
                hint: '0',
                keyboardType:
                    const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: 11,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius:
                BorderRadius.circular(8),
            border: Border.all(
              color: borderColor,
            ),
          ),
          child: Row(
            mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total GST',
                style: TextStyle(
                  color: tertiaryColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                _formatCurrency(_totalGst),
                style: const TextStyle(
                  color: primaryColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _buildDeliveryChargesSection() {
  return _sectionCard(
    child: Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        const Text(
          'Delivery Charges',
          style: TextStyle(
            color: primaryColor,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Add delivery charges if applicable.',
          style: TextStyle(
            color: tertiaryColor,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 10),
        _compactField(
          controller:
              _deliveryChargesController,
          label: 'Delivery Charges',
          hint: '0',
          icon: Icons.local_shipping_outlined,
          keyboardType:
              const TextInputType.numberWithOptions(
            decimal: true,
          ),
        ),
      ],
    ),
  );
}

Widget _buildSaleSummaryCard() {
  return Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: primaryColor,
      borderRadius:
          BorderRadius.circular(11),
    ),
    child: Column(
      crossAxisAlignment:
          CrossAxisAlignment.stretch,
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

        _summaryRow(
          'Subtotal',
          _formatCurrency(_subtotal),
        ),

        const SizedBox(height: 8),

        _summaryRow(
          'Discount',
          '- ${_formatCurrency(_discount)}',
        ),

        const SizedBox(height: 8),

        _summaryRow(
          'Taxable Amount',
          _formatCurrency(_taxableAmount),
        ),

        const SizedBox(height: 8),

        _summaryRow(
          'CGST',
          _formatCurrency(_cgstAmount),
        ),

        const SizedBox(height: 8),

        _summaryRow(
          'SGST',
          _formatCurrency(_sgstAmount),
        ),

        const SizedBox(height: 8),

        _summaryRow(
          'IGST',
          _formatCurrency(_igstAmount),
        ),

        const SizedBox(height: 8),

        _summaryRow(
          'Total GST',
          _formatCurrency(_totalGst),
        ),

        const SizedBox(height: 8),

        _summaryRow(
          'Delivery Charges',
          _formatCurrency(_deliveryCharges),
        ),

        Padding(
          padding:
              const EdgeInsets.symmetric(
            vertical: 11,
          ),
          child: Divider(
            color:
                Colors.white.withValues(alpha: 0.15),
            height: 1,
          ),
        ),

        Row(
          mainAxisAlignment:
              MainAxisAlignment.spaceBetween,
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

Widget _summaryRow(
  String label,
  String value,
) {
  return Row(
    mainAxisAlignment:
        MainAxisAlignment.spaceBetween,
    children: [
      Text(
        label,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 11,
        ),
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
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          const Text(
            'Payment Method',
            style: TextStyle(
              color: primaryColor,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Choose how this sale will be settled.',
            style: TextStyle(
              color: tertiaryColor,
              fontSize: 11,
            ),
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
          if (_paymentType == 'credit' &&
              _selectedCustomer == null)
            _infoBox(
              'Credit sales require a saved customer account. '
              'New Customer and Walk-in cannot currently be used '
              'for Credit because the backend requires customerId.',
              warning: true,
            ),
          if (_paymentType == 'cod' &&
              _selectedCustomer == null)
            _infoBox(
              'COD sales require a saved customer account.',
              warning: true,
            ),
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
        duration: const Duration(
          milliseconds: 160,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFFFFF7ED)
              : Colors.white,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected
                ? secondaryColor
                : borderColor,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: selected
                  ? secondaryColor
                  : tertiaryColor,
              size: 18,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                color: selected
                    ? secondaryColor
                    : primaryColor,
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
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          const Text(
            'Fulfillment',
            style: TextStyle(
              color: primaryColor,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Choose whether the customer takes the goods or they are delivered.',
            style: TextStyle(
              color: tertiaryColor,
              fontSize: 11,
            ),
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
        padding: const EdgeInsets.symmetric(
          vertical: 12,
          horizontal: 10,
        ),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFFFFF7ED)
              : Colors.white,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected
                ? secondaryColor
                : borderColor,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: selected
                  ? secondaryColor
                  : tertiaryColor,
              size: 18,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                color: selected
                    ? secondaryColor
                    : primaryColor,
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
      child: FilledButton.icon(
        onPressed:
            _isCreatingSale ? null : _createSale,
        icon: _isCreatingSale
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(
                Icons.check_circle_outline,
                size: 19,
              ),
        label: Text(
          _isCreatingSale
              ? 'Creating Sale...'
              : 'Create Sale',
        ),
        style: FilledButton.styleFrom(
          backgroundColor: secondaryColor,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(
            vertical: 15,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Future<void> _createSale() async {
    if (_isCreatingSale) return;

    if (_saleItems.isEmpty) {
      _showMessage(
        'Add at least one product.',
      );
      return;
    }

    if (_grandTotal <= 0) {
      _showMessage(
        'Sale total must be greater than zero.',
      );
      return;
    }

    final discountValue = _discount;

    if (discountValue < 0 ||
        discountValue > _subtotal) {
      _showMessage(
        'Enter a valid discount.',
      );
      return;
    }

    // -------------------------------------------------------------------------
    // CUSTOMER VALIDATION
    // -------------------------------------------------------------------------

    String? customerId;
    String customerName = '';
    String customerPhone = '';

    if (_selectedCustomer != null) {
      customerId = _customerId(
        _selectedCustomer!,
      );

      customerName = _customerName(
        _selectedCustomer!,
      );

      customerPhone = _customerPhone(
        _selectedCustomer!,
      );

      if (customerId.isEmpty) {
        _showMessage(
          'Selected customer has no valid ID.',
        );
        return;
      }
    } else if (_isNewCustomer) {
      customerName =
          _newCustomerNameController.text.trim();

      customerPhone =
          _newCustomerPhoneController.text.trim();

      if (customerName.isEmpty) {
        _showMessage(
          'Enter the new customer name.',
        );
        return;
      }
    } else if (_isWalkIn) {
      customerName =
          _walkInNameController.text.trim();

      customerPhone =
          _walkInPhoneController.text.trim();
    } else {
      _showMessage(
        'Select a customer, New Customer, or Walk-in.',
      );
      return;
    }

    // -------------------------------------------------------------------------
    // CREDIT / COD REQUIRE SAVED CUSTOMER
    // -------------------------------------------------------------------------

    if ((_paymentType == 'credit' ||
            _paymentType == 'cod') &&
        (customerId == null ||
            customerId.isEmpty)) {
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
      siteId = _siteId(
        _selectedSite!,
      );

      if (customerId == null ||
          customerId.isEmpty) {
        _showMessage(
          'A customer is required when selecting a site.',
        );
        return;
      }

      if (siteId.isEmpty) {
        _showMessage(
          'Selected site has no valid ID.',
        );
        return;
      }
    }

    // -------------------------------------------------------------------------
    // SALE DATA
    // -------------------------------------------------------------------------

    final saleData = <String, dynamic>{
      if (customerId != null &&
          customerId.isNotEmpty)
        'customerId': customerId,

      if (customerName.isNotEmpty)
        'customerName': customerName,

      if (customerPhone.isNotEmpty)
        'customerPhone': customerPhone,

      'sellingBranchId': _sellingBranchId,
      'fulfillmentBranchId': _fulfillmentBranchId,
      'saleDate':
          _selectedSaleDate.toIso8601String(),
      'subtotal': _subtotal,
      'discount': discountValue,
      'taxableAmount': _taxableAmount,
      'cgstAmount': _cgstAmount,
      'sgstAmount': _sgstAmount,
      'igstAmount': _igstAmount,
      'taxAmount': _totalGst,
      'deliveryCharges': _deliveryCharges,
      'totalAmount': _grandTotal,
      'paymentType': _paymentType,
      'invoiceRequired': true,

      if (siteId != null &&
          siteId.isNotEmpty)
        'siteId': siteId,

      'notes': _buildSaleNotes(),
    };

    // -------------------------------------------------------------------------
    // ITEMS
    // -------------------------------------------------------------------------

    final items =
        _saleItems.map((item) {
      return <String, dynamic>{
        'productId': item.productId,
        'productName': item.productName,
        'quantity': item.quantity,
        'unit': item.unit,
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
        'paymentDate':
            DateTime.now().toIso8601String(),
        'branchId': _sellingBranchId,
      };
    }

    if (!mounted) return;

    setState(() {
      _isCreatingSale = true;
    });

    try {
      final result =
          await _saleService.createSale(
        saleData: saleData,
        items: items,
        paymentData: paymentData,
      );

      if (!mounted) return;

      final sale =
          result['sale'];

      final invoiceNumber =
          sale is Map
              ? sale['invoiceNumber']
                    ?.toString()
              : null;

      setState(() {
        _isCreatingSale = false;
      });

      await _showSaleCreatedDialog(
        invoiceNumber,
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isCreatingSale = false;
      });

      _showMessage(
        _readErrorMessage(error),
      );
    }
  }

  String _buildSaleNotes() {
    final branchName =
        _branchName(_fulfillmentBranchId);

    if (_deliveryType == 'TAKE_AWAY') {
      return 'Fulfillment: Take Away | '
          'Branch: $branchName';
    }

    return 'Fulfillment: Delivery | '
        'Branch: $branchName';
  }

  Future<void> _showSaleCreatedDialog(
    String? invoiceNumber,
  ) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          icon: const Icon(
            Icons.check_circle,
            color: Colors.green,
            size: 48,
          ),
          title: const Text(
            'Sale Created',
            style: TextStyle(
              color: primaryColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            invoiceNumber == null
                ? 'The sale was created successfully.'
                : 'Invoice $invoiceNumber was created successfully.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: tertiaryColor,
              fontSize: 12,
            ),
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: secondaryColor,
                ),
                child: const Text('Done'),
              ),
            ),
          ],
        );
      },
    );

    if (!mounted) return;

    Navigator.of(context).pop(true);
  }

  // ---------------------------------------------------------------------------
  // COMMON UI
  // ---------------------------------------------------------------------------

  Widget _sectionCard({
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: borderColor,
        ),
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
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFFFFF7ED)
              : backgroundColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected
                ? secondaryColor
                : borderColor,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected
                ? secondaryColor
                : tertiaryColor,
            fontWeight: FontWeight.w700,
            fontSize: 10,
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
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: _inputDecoration(
        label: label,
        hint: hint,
        prefixIcon: icon,
      ),
      style: const TextStyle(
        color: primaryColor,
        fontSize: 12,
      ),
    );
  }

  Widget _dialogField({
    required TextEditingController controller,
    required String label,
    String? hint,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: backgroundColor,
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: const BorderSide(
            color: borderColor,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: const BorderSide(
            color: borderColor,
          ),
        ),
      ),
      style: const TextStyle(
        fontSize: 12,
        color: primaryColor,
      ),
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
          : Icon(
              prefixIcon,
              size: 19,
              color: tertiaryColor,
            ),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding:
          const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 12,
      ),
      labelStyle: const TextStyle(
        color: tertiaryColor,
        fontSize: 11,
      ),
      hintStyle: const TextStyle(
        color: Color(0xFF94A3B8),
        fontSize: 11,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(
          color: borderColor,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(
          color: borderColor,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(
          color: secondaryColor,
          width: 1.3,
        ),
      ),
    );
  }

  Widget _smallBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 7,
        vertical: 4,
      ),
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

  Widget _infoBox(
    String text, {
    bool warning = false,
  }) {
    final color =
        warning ? Colors.orange : tertiaryColor;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: warning
            ? Colors.orange.withValues(alpha: 0.08)
            : backgroundColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: warning
              ? Colors.orange.withValues(alpha: 0.2)
              : borderColor,
        ),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Icon(
            warning
                ? Icons.warning_amber_outlined
                : Icons.info_outline,
            color: color,
            size: 17,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: color,
                fontSize: 10,
                height: 1.35,
              ),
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
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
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

    String lastThree =
        integerPart.substring(
      integerPart.length - 3,
    );

    String remaining =
        integerPart.substring(
      0,
      integerPart.length - 3,
    );

    final groups = <String>[];

    while (remaining.length > 2) {
      groups.insert(
        0,
        remaining.substring(
          remaining.length - 2,
        ),
      );

      remaining = remaining.substring(
        0,
        remaining.length - 2,
      );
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

  String _customerId(
    Map<String, dynamic> customer,
  ) {
    return _firstString(
      customer,
      [
        '_id',
        'id',
        'customerId',
      ],
    );
  }

  String _customerName(
    Map<String, dynamic> customer,
  ) {
    return _firstString(
      customer,
      [
        'name',
        'customerName',
        'customer_name',
      ],
    );
  }

  String _customerPhone(
    Map<String, dynamic> customer,
  ) {
    return _firstString(
      customer,
      [
        'phone',
        'mobile',
        'phoneNumber',
        'contactPhone',
      ],
    );
  }

  String _customerCode(
    Map<String, dynamic> customer,
  ) {
    return _firstString(
      customer,
      [
        'customerCode',
        'code',
      ],
    );
  }

  String _customerType(
    Map<String, dynamic> customer,
  ) {
    final type = _firstString(
      customer,
      [
        'customerType',
        'type',
      ],
    );

    if (type.toLowerCase() == 'walk-in') {
      return 'WALK-IN';
    }

    return type;
  }

  String _siteId(
    Map<String, dynamic> site,
  ) {
    return _firstString(
      site,
      [
        '_id',
        'id',
        'siteId',
      ],
    );
  }

  String _siteName(
    Map<String, dynamic> site,
  ) {
    return _firstString(
      site,
      [
        'siteName',
        'name',
      ],
    );
  }

  String _productId(
    Map<String, dynamic> product,
  ) {
    return _firstString(
      product,
      [
        '_id',
        'id',
        'productId',
      ],
    );
  }

  String _productName(
    Map<String, dynamic> product,
  ) {
    return _firstString(
      product,
      [
        'name',
        'productName',
        'product_name',
      ],
    );
  }

  String _productCode(
    Map<String, dynamic> product,
  ) {
    return _firstString(
      product,
      [
        'productCode',
        'code',
        'sku',
      ],
    );
  }

  String _productUnit(
    Map<String, dynamic> product,
  ) {
    return _firstString(
      product,
      [
        'unit',
        'unitName',
      ],
    );
  }

  double _productSellingPrice(
    Map<String, dynamic> product,
  ) {
    final value = _firstValue(
      product,
      [
        'sellingPrice',
        'price',
        'salePrice',
        'currentPrice',
      ],
    );

    return _toDouble(value);
  }

  String _firstString(
    Map<String, dynamic> map,
    List<String> keys,
  ) {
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

  dynamic _firstValue(
    Map<String, dynamic> map,
    List<String> keys,
  ) {
    for (final key in keys) {
      if (map.containsKey(key) &&
          map[key] != null) {
        return map[key];
      }
    }

    return null;
  }

  double _toDouble(dynamic value) {
    if (value == null) return 0;

    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(
          value.toString(),
        ) ??
        0;
  }

  String _branchName(String branchId) {
    for (final branch in _branches) {
      if (branch['id'] == branchId) {
        final code = branch['code'] ?? '';
        final location =
            branch['location'] ?? '';

        return '$code • $location';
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

  const _SaleItem({
    required this.productId,
    required this.productName,
    required this.unit,
    required this.quantity,
    required this.sellingPrice,
  });

  double get lineTotal {
    return quantity * sellingPrice;
  }

  _SaleItem copyWith({
    String? productId,
    String? productName,
    String? unit,
    double? quantity,
    double? sellingPrice,
  }) {
    return _SaleItem(
      productId: productId ?? this.productId,
      productName:
          productName ?? this.productName,
      unit: unit ?? this.unit,
      quantity: quantity ?? this.quantity,
      sellingPrice:
          sellingPrice ?? this.sellingPrice,
    );
  }
}