import 'package:flutter/material.dart';

import '../../services/branch_service.dart';
import '../../services/customer_service.dart';
import '../../services/inventory_service.dart';
import '../../services/payment_service.dart';
import '../../services/product_service.dart';
import '../../services/sale_service.dart';
import '../customers/customers_screen.dart';
import '../inventory/inventory_screen.dart';
import '../operations/operations_screen.dart';
import '../sales/create_sale_screen.dart';
import '../sales/sales_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final SaleService _saleService = SaleService();
  final InventoryService _inventoryService = InventoryService();
  final ProductService _productService = ProductService();
  final BranchService _branchService = BranchService();
  final CustomerService _customerService = CustomerService();
  final PaymentService _paymentService = PaymentService();

  // DCD brand colors
  static const Color primaryColor = Color(0xFF1E293B);
  static const Color secondaryColor = Color(0xFFF97316);
  static const Color tertiaryColor = Color(0xFF64748B);
  static const Color backgroundColor = Color(0xFFF1F5F9);

  int _periodIndex = 0;
  int _navigationIndex = 0;
  double _totalSales = 0;
  double _collection = 0;
  double _outstanding = 0;
  double _cashCollection = 0;
  double _upiCollection = 0;
  double _bankCollection = 0;
  double _otherCollection = 0;
  int _salesCount = 0;
  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _recentSales = [];
  List<Map<String, dynamic>> _stockAlerts = [];
  List<double> _trendValues = [];
  List<Map<String, dynamic>> _branches = [];
  String _selectedBranchId = '';

  final List<String> _periods = ['TODAY', 'WEEKLY', 'MONTHLY'];

  final List<_NavigationItem> _navigationItems = [
    _NavigationItem(
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard,
      label: 'HOME',
    ),
    _NavigationItem(
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long,
      label: 'SALES',
    ),
    _NavigationItem(
      icon: Icons.inventory_2_outlined,
      selectedIcon: Icons.inventory_2,
      label: 'STOCK',
    ),
    _NavigationItem(
      icon: Icons.people_outline,
      selectedIcon: Icons.people,
      label: 'CUSTOMERS',
    ),
    _NavigationItem(
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet,
      label: 'LEDGER',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        _selectedBranchId.isEmpty
            ? _saleService.getSales()
            : _saleService.getSalesByBranch(_selectedBranchId),
        _selectedBranchId.isEmpty
            ? _inventoryService.getInventory()
            : _inventoryService.getInventoryByBranch(_selectedBranchId),
        _productService.getProducts(),
        _branchService.getBranches(),
        _customerService.getCustomers(),
        _paymentService.getPayments(),
      ]);

      final sales = results[0];
      final inventory = results[1];
      final products = results[2];
      final branches = results[3];
      final customers = results[4];
      final payments = results[5];

      final productNameMap = <String, String>{};
      for (final product in products) {
        final productId = product['_id']?.toString();
        final productName = product['name']?.toString();
        if (productId != null &&
            productName != null &&
            productName.trim().isNotEmpty) {
          productNameMap[productId] = productName;
        }
      }

      var salesTotal = 0.0;
      final outstanding = customers.fold<double>(0, (total, customer) {
        final balance = _parseAmount(customer['outstanding']);
        return total + (balance > 0 ? balance : 0);
      });
      final recentSales = <Map<String, dynamic>>[];
      final periodSales = <Map<String, dynamic>>[];

      for (final sale in sales) {
        if (!_isWithinSelectedPeriod(sale['saleDate'])) continue;
        final totalAmount = _parseAmount(sale['totalAmount']);
        salesTotal += totalAmount;
        recentSales.add(sale);
        periodSales.add(sale);
      }

      final branchPayments = _selectedBranchId.isEmpty
          ? payments
          : payments.where((payment) {
              final branch = payment['branchId'];
              final branchId = branch is Map
                  ? branch['_id']?.toString()
                  : branch?.toString();
              return branchId == _selectedBranchId;
            }).toList();
      final collection = branchPayments
          .where((payment) => _isWithinSelectedPeriod(payment['paymentDate']))
          .fold<double>(
            0,
            (total, payment) => total + _parseAmount(payment['amount']),
          );
      final periodPayments = branchPayments
          .where((payment) => _isWithinSelectedPeriod(payment['paymentDate']))
          .toList();
      double collectionFor(String mode) => periodPayments
          .where(
            (payment) =>
                payment['paymentMode']?.toString().toLowerCase() == mode,
          )
          .fold<double>(
            0,
            (total, payment) => total + _parseAmount(payment['amount']),
          );

      final stockAlerts = <Map<String, dynamic>>[];
      for (final item in inventory) {
        final available = _parseAmount(item['availableQuantity']);
        if (available <= 0) {
          final productId = item['productId']?.toString();
          stockAlerts.add({
            'name': productNameMap[productId] ?? 'Product',
            'available': available,
            'unit': item['unit']?.toString() ?? 'unit',
          });
        }
      }

      if (!mounted) return;

      setState(() {
        _totalSales = salesTotal;
        _collection = collection;
        _outstanding = outstanding;
        _cashCollection = collectionFor('cash');
        _upiCollection = collectionFor('upi');
        _bankCollection = collectionFor('bank');
        _otherCollection = collectionFor('other');
        _salesCount = recentSales.length;
        _recentSales = recentSales.take(3).toList();
        _stockAlerts = stockAlerts.take(2).toList();
        _trendValues = _aggregateSalesTrend(periodSales);
        _branches = branches;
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

  String _currency(double value) {
    return '₹ ${value.toStringAsFixed(0)}';
  }

  bool _isWithinSelectedPeriod(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return false;
    final now = DateTime.now();
    final start = switch (_periodIndex) {
      0 => DateTime(now.year, now.month, now.day),
      1 => now.subtract(const Duration(days: 7)),
      _ => DateTime(now.year, now.month),
    };
    return !date.isBefore(start) && !date.isAfter(now);
  }

  String _branchLabel(Map<String, dynamic> branch) {
    final code = branch['code']?.toString() ?? '';
    final name = branch['name']?.toString() ?? '';
    if (code.isNotEmpty && name.isNotEmpty) return '$code • $name';
    return name.isNotEmpty ? name : code;
  }

  List<double> _aggregateSalesTrend(List<Map<String, dynamic>> sales) {
    final now = DateTime.now();
    final bucketCount = switch (_periodIndex) {
      0 => 8,
      1 => 7,
      _ => DateTime(now.year, now.month + 1, 0).day,
    };
    final values = List<double>.filled(bucketCount, 0);
    for (final sale in sales) {
      final date = DateTime.tryParse(sale['saleDate']?.toString() ?? '');
      if (date == null) continue;
      final index = switch (_periodIndex) {
        0 => (date.hour ~/ 3).clamp(0, bucketCount - 1).toInt(),
        1 =>
          6 -
              now
                  .difference(DateTime(date.year, date.month, date.day))
                  .inDays
                  .clamp(0, 6)
                  .toInt(),
        _ => date.day - 1,
      };
      if (index >= 0 && index < values.length) {
        values[index] += _parseAmount(sale['totalAmount']);
      }
    }
    return values;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: _buildAppBar(),
      body: _buildBody(),
      bottomNavigationBar: _buildBottomNavigation(),
      floatingActionButton: _buildFloatingActionButton(),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      elevation: 1,
      titleSpacing: 16,
      title: const Row(
        children: [
          Icon(Icons.store_rounded, color: secondaryColor, size: 26),
          SizedBox(width: 9),
          Text(
            'Dashboard',
            style: TextStyle(
              color: primaryColor,
              fontWeight: FontWeight.w700,
              fontSize: 20,
            ),
          ),
        ],
      ),
      actions: [
        // Branch selector
        PopupMenuButton<String>(
          initialValue: _selectedBranchId,
          icon: const Icon(Icons.business_outlined, color: primaryColor),
          tooltip: 'Select branch',
          onSelected: (value) {
            setState(() => _selectedBranchId = value);
            _loadDashboardData();
          },
          itemBuilder: (context) => [
            const PopupMenuItem(value: '', child: Text('All Branches')),
            ..._branches.map(
              (branch) => PopupMenuItem(
                value: branch['_id']?.toString() ?? '',
                child: Text(_branchLabel(branch)),
              ),
            ),
          ],
        ),

        const SizedBox(width: 4),

        // User
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: CircleAvatar(
            radius: 18,
            backgroundColor: primaryColor,
            child: const Icon(
              Icons.person_outline,
              color: Colors.white,
              size: 21,
            ),
          ),
        ),
      ],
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
                'Unable to load dashboard',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadDashboardData,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isWide = constraints.maxWidth >= 800;

        return SingleChildScrollView(
          padding: EdgeInsets.all(isWide ? 24 : 12),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildPeriodSelector(),

                  const SizedBox(height: 20),

                  _buildSalesCards(),

                  const SizedBox(height: 20),

                  if (isWide) _buildWideContent() else _buildMobileContent(),

                  const SizedBox(height: 90),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPeriodSelector() {
    return Align(
      alignment: Alignment.center,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFE2E8F0),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(
            _periods.length,
            (index) => GestureDetector(
              onTap: () {
                setState(() {
                  _periodIndex = index;
                });
                _loadDashboardData();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _periodIndex == index
                      ? secondaryColor
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  _periods[index],
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: _periodIndex == index ? Colors.white : primaryColor,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSalesCards() {
    return SizedBox(
      height: 112,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _buildSalesCard(
            title: 'TOTAL SALES',
            amount: _currency(_totalSales),
            change: '$_salesCount sales in view',
            dark: true,
          ),
          const SizedBox(width: 14),
          _buildSalesCard(
            title: 'COLLECTION',
            amount: _currency(_collection),
            change: 'Recovered this period',
            dark: false,
          ),
          const SizedBox(width: 14),
          _buildSalesCard(
            title: 'OUTSTANDING',
            amount: _currency(_outstanding),
            change: 'Customer receivables',
            dark: false,
          ),
        ],
      ),
    );
  }

  Widget _buildSalesCard({
    required String title,
    required String amount,
    required String change,
    required bool dark,
  }) {
    return Container(
      width: 265,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: dark ? primaryColor : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: dark ? null : Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: dark ? Colors.white70 : tertiaryColor,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: .5,
            ),
          ),
          const Spacer(),
          Text(
            amount,
            style: TextStyle(
              color: dark ? Colors.white : primaryColor,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            change,
            style: TextStyle(
              color: dark ? Colors.white70 : tertiaryColor,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWideContent() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            children: [
              _buildCollectionCard(),
              const SizedBox(height: 14),
              _buildSalesTrendCard(),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            children: [
              _buildQuickActionsCard(),
              const SizedBox(height: 14),
              _buildRecentInvoiceCard(),
              const SizedBox(height: 14),
              _buildStockAlertCard(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileContent() {
    return Column(
      children: [
        _buildCollectionCard(),
        const SizedBox(height: 14),
        _buildQuickActionsCard(),
        const SizedBox(height: 14),
        _buildSalesTrendCard(),
        const SizedBox(height: 14),
        _buildRecentInvoiceCard(),
        const SizedBox(height: 14),
        _buildStockAlertCard(),
      ],
    );
  }

  Widget _buildCollectionCard() {
    return _dashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Collection Breakdown',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: primaryColor,
                ),
              ),
              Icon(Icons.payments_outlined, color: secondaryColor),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _buildCollectionVisual(),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  children: [
                    _MoneyRow(
                      name: 'UPI',
                      amount: _currency(_upiCollection),
                      iconColor: primaryColor,
                    ),
                    const SizedBox(height: 8),
                    _MoneyRow(
                      name: 'Cash',
                      amount: _currency(_cashCollection),
                      iconColor: secondaryColor,
                    ),
                    const SizedBox(height: 8),
                    _MoneyRow(
                      name: 'Bank',
                      amount: _currency(_bankCollection),
                      iconColor: const Color(0xFF0F766E),
                    ),
                    const SizedBox(height: 8),
                    _MoneyRow(
                      name: 'Other',
                      amount: _currency(_otherCollection),
                      iconColor: tertiaryColor,
                    ),
                    const Divider(height: 22),
                    _MoneyRow(
                      name: 'TOTAL',
                      amount: _currency(_collection),
                      iconColor: primaryColor,
                      bold: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCollectionVisual() {
    final upiPercent = _collection <= 0
        ? 0
        : (_upiCollection / _collection * 100).round();
    final upiRatio = _collection <= 0
        ? 0.0
        : (_upiCollection / _collection).clamp(0.0, 1.0).toDouble();
    return Container(
      width: 90,
      height: 90,
      decoration: BoxDecoration(
        color: const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Container(
          width: 58,
          height: 58,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: upiRatio,
                  strokeWidth: 5,
                  backgroundColor: const Color(0xFFE2E8F0),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    secondaryColor,
                  ),
                ),
              ),
              Text(
                '$upiPercent%',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionsCard() {
    return _dashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quick Actions',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: primaryColor,
            ),
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 3.4,
            children: [
              _quickAction(Icons.add_shopping_cart_outlined, 'New Sale', () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CreateSaleScreen()),
                );
              }),
              _quickAction(Icons.inventory_outlined, 'New Purchase', () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OperationsScreen(
                      initialModule: 'Purchases',
                      initialBranchId: _selectedBranchId.isEmpty
                          ? null
                          : _selectedBranchId,
                    ),
                  ),
                );
              }),
              _quickAction(Icons.payments_outlined, 'Receive Payment', () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CustomersScreen()),
                );
              }),
              _quickAction(Icons.money_off_outlined, 'Add Expense', () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OperationsScreen(
                      initialModule: 'Expenses',
                      initialBranchId: _selectedBranchId.isEmpty
                          ? null
                          : _selectedBranchId,
                    ),
                  ),
                );
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _quickAction(IconData icon, String label, VoidCallback onPressed) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 20, color: secondaryColor),
      label: Text(
        label,
        style: const TextStyle(
          color: primaryColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      style: OutlinedButton.styleFrom(
        alignment: Alignment.centerLeft,
        side: const BorderSide(color: Color(0xFFE2E8F0)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
      ),
    );
  }

  Widget _buildSalesTrendCard() {
    return _dashboardCard(
      height: 205,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Sales Trend',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: primaryColor,
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: _trendValues.every((value) => value == 0)
                ? const Center(
                    child: Text(
                      'No sales in this period',
                      style: TextStyle(color: tertiaryColor),
                    ),
                  )
                : CustomPaint(
                    painter: _SalesTrendPainter(values: _trendValues),
                    child: const SizedBox.expand(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentInvoiceCard() {
    final latestSale = _recentSales.isNotEmpty ? _recentSales.first : null;
    final invoiceNumber =
        latestSale?['invoiceNumber']?.toString() ?? 'No recent invoice';
    final customerName = latestSale?['customerName']?.toString() ?? 'Customer';
    final saleTime = latestSale?['saleDate'] != null
        ? DateTime.tryParse(latestSale!['saleDate'].toString())
        : null;
    final amount = _parseAmount(latestSale?['totalAmount']);

    return _dashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Invoice',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: primaryColor,
                ),
              ),
              Icon(Icons.arrow_forward_ios, size: 16, color: tertiaryColor),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.receipt_long_outlined,
                  color: primaryColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$invoiceNumber • $customerName',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      latestSale == null
                          ? 'No invoice data available'
                          : '${saleTime != null ? '${saleTime.day.toString().padLeft(2, '0')}/${saleTime.month.toString().padLeft(2, '0')}/${saleTime.year}' : 'Recent'} • ${latestSale['paymentType']?.toString() ?? 'Cash'}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: tertiaryColor,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                _currency(amount),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStockAlertCard() {
    final alerts = _stockAlerts.isNotEmpty
        ? _stockAlerts
        : [
            {'name': 'No stock alerts', 'available': 0, 'unit': ''},
          ];

    return _dashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: secondaryColor),
              SizedBox(width: 8),
              Text(
                'Stock Attention',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: primaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...List.generate(alerts.length, (index) {
            final alert = alerts[index];
            final row = _stockRow(
              alert['name']?.toString() ?? 'Product',
              alert['available'] is num || alert['available'] is String
                  ? '${_parseAmount(alert['available']).toStringAsFixed(0)} ${alert['unit'] ?? ''}'
                        .trim()
                  : 'Healthy',
            );
            return Column(
              children: [
                row,
                if (index != alerts.length - 1) const Divider(height: 18),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _stockRow(String product, String stock) {
    return Row(
      children: [
        Expanded(
          child: Text(
            product,
            style: const TextStyle(fontSize: 13, color: tertiaryColor),
          ),
        ),
        Text(
          stock,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: secondaryColor,
          ),
        ),
      ],
    );
  }

  Widget _dashboardCard({required Widget child, double? height}) {
    return Container(
      height: height,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: child,
    );
  }

  Widget _buildBottomNavigation() {
    return BottomNavigationBar(
      currentIndex: _navigationIndex,
      onTap: (index) {
        if (index == 0) {
          // Home
          setState(() {
            _navigationIndex = 0;
          });
          return;
        }

        if (index == 1) {
          // Sales
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const SalesScreen()),
          );
          return;
        }

        if (index == 2) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => InventoryScreen(
                initialBranchId: _selectedBranchId.isEmpty
                    ? null
                    : _selectedBranchId,
              ),
            ),
          );
          return;
        }

        if (index == 3) {
          // Customers
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const CustomersScreen()),
          );
          return;
        }

        if (index == 4) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const CustomersScreen()),
          );
          return;
        }

        setState(() {
          _navigationIndex = index;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${_navigationItems[index].label} screen will be connected next.',
            ),
          ),
        );
      },
      type: BottomNavigationBarType.fixed,
      backgroundColor: Colors.white,
      selectedItemColor: secondaryColor,
      unselectedItemColor: tertiaryColor,
      selectedFontSize: 10,
      unselectedFontSize: 10,
      elevation: 8,
      items: _navigationItems
          .map(
            (item) => BottomNavigationBarItem(
              icon: Icon(item.icon),
              activeIcon: Icon(item.selectedIcon),
              label: item.label,
            ),
          )
          .toList(),
    );
  }

  Widget _buildFloatingActionButton() {
    return FloatingActionButton(
      backgroundColor: secondaryColor,
      foregroundColor: Colors.white,
      elevation: 4,
      onPressed: () {
        _showQuickMenu();
      },
      child: const Icon(Icons.add, size: 30),
    );
  }

  void _showQuickMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.82,
            ),
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Quick Add',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _bottomAction(Icons.add_shopping_cart, 'New Sale'),
                    _bottomAction(Icons.inventory, 'New Purchase'),
                    _bottomAction(Icons.payments, 'Receive Payment'),
                    _bottomAction(Icons.money_off, 'Add Expense'),
                    _bottomAction(Icons.inventory_2_outlined, 'Stock Receipt'),
                    _bottomAction(Icons.swap_horiz, 'Stock Transfer'),
                    _bottomAction(Icons.local_shipping_outlined, 'Suppliers'),
                    _bottomAction(Icons.engineering_outlined, 'Labour'),
                    _bottomAction(Icons.menu_book_outlined, 'Daily Books'),
                    _bottomAction(
                      Icons.assignment_return_outlined,
                      'Sales Return',
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _bottomAction(IconData icon, String title) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: const Color(0xFFFFEDD5),
        child: Icon(icon, color: secondaryColor),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          color: primaryColor,
        ),
      ),
      trailing: const Icon(
        Icons.arrow_forward_ios,
        size: 15,
        color: tertiaryColor,
      ),
      onTap: () {
        Navigator.pop(context);

        if (title == 'New Sale') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreateSaleScreen()),
          );
          return;
        }

        if (title == 'New Purchase') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => OperationsScreen(
                initialModule: 'Purchases',
                initialBranchId: _selectedBranchId.isEmpty
                    ? null
                    : _selectedBranchId,
              ),
            ),
          );
          return;
        }

        if (title == 'Receive Payment') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CustomersScreen()),
          );
          return;
        }

        if (title == 'Add Expense') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => OperationsScreen(
                initialModule: 'Expenses',
                initialBranchId: _selectedBranchId.isEmpty
                    ? null
                    : _selectedBranchId,
              ),
            ),
          );
          return;
        }

        final module = switch (title) {
          'Stock Receipt' => 'Stock Receipts',
          'Stock Transfer' => 'Stock Transfers',
          'Suppliers' => 'Suppliers',
          'Labour' => 'Labour',
          'Daily Books' => 'Daily Books',
          'Sales Return' => 'Sales Returns',
          _ => null,
        };
        if (module != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => OperationsScreen(
                initialModule: module,
                initialBranchId: _selectedBranchId.isEmpty
                    ? null
                    : _selectedBranchId,
              ),
            ),
          );
          return;
        }

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$title will open here.')));
      },
    );
  }
}

class _MoneyRow extends StatelessWidget {
  final String name;
  final String amount;
  final Color iconColor;
  final bool bold;

  const _MoneyRow({
    required this.name,
    required this.amount,
    required this.iconColor,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.circle, size: 10, color: iconColor),
        const SizedBox(width: 6),
        Text(
          name,
          style: TextStyle(
            fontSize: 12,
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            color: const Color(0xFF64748B),
          ),
        ),
        const Spacer(),
        Text(
          amount,
          style: TextStyle(
            fontSize: 12,
            fontWeight: bold ? FontWeight.bold : FontWeight.w600,
            color: const Color(0xFF1E293B),
          ),
        ),
      ],
    );
  }
}

class _NavigationItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const _NavigationItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
}

class _SalesTrendPainter extends CustomPainter {
  final List<double> values;

  const _SalesTrendPainter({required this.values});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFF97316)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final gridPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1;

    for (int i = 1; i <= 3; i++) {
      final y = size.height * i / 4;

      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (values.isEmpty) return;
    final maxValue = values.reduce((a, b) => a > b ? a : b);
    final points = List<Offset>.generate(values.length, (index) {
      final x = values.length == 1
          ? size.width / 2
          : size.width * index / (values.length - 1);
      final ratio = maxValue == 0 ? 0.0 : values[index] / maxValue;
      final y = size.height * (0.88 - ratio * 0.72);
      return Offset(x, y);
    });

    final path = Path();

    path.moveTo(points.first.dx, points.first.dy);

    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }

    canvas.drawPath(path, paint);

    for (final point in points) {
      canvas.drawCircle(
        point,
        4,
        Paint()
          ..color = const Color(0xFFF97316)
          ..style = PaintingStyle.fill,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return oldDelegate is! _SalesTrendPainter ||
        oldDelegate.values.toString() != values.toString();
  }
}
