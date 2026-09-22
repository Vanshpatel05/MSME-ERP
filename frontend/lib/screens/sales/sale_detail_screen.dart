import 'package:flutter/material.dart';

import '../../services/sale_service.dart';

class SaleDetailScreen extends StatefulWidget {
  final String saleId;

  const SaleDetailScreen({
    super.key,
    required this.saleId,
  });

  @override
  State<SaleDetailScreen> createState() => _SaleDetailScreenState();
}

class _SaleDetailScreenState extends State<SaleDetailScreen> {
  final SaleService _saleService = SaleService();

  Map<String, dynamic>? _sale;

  List<Map<String, dynamic>> _saleItems = [];

  List<Map<String, dynamic>> _payments = [];

  double _paidAmount = 0;

  double _outstandingAmount = 0;

  bool _isLoading = true;

  String? _errorMessage;

  static const Color primaryColor = Color(0xFF1E293B);
  static const Color secondaryColor = Color(0xFFF97316);
  static const Color tertiaryColor = Color(0xFF64748B);
  static const Color backgroundColor = Color(0xFFF1F5F9);

  @override
  void initState() {
    super.initState();
    _loadSale();
  }

  // ===========================================================================
  // LOAD SALE
  // ===========================================================================

  Future<void> _loadSale() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _saleService.getSaleById(
        widget.saleId,
      );

      final saleData = result['sale'];

      if (saleData is! Map) {
        throw Exception(
          'Invalid sale data received from server.',
        );
      }

      final saleItemsData = result['saleItems'];

      final paymentsData = result['payments'];

      final paidAmountValue = result['paidAmount'];

      final outstandingAmountValue =
          result['outstandingAmount'];

      if (!mounted) return;

      setState(() {
        _sale = Map<String, dynamic>.from(saleData);

        _saleItems = saleItemsData is List
            ? saleItemsData
                .whereType<Map>()
                .map(
                  (item) => Map<String, dynamic>.from(item),
                )
                .toList()
            : [];

        _payments = paymentsData is List
            ? paymentsData
                .whereType<Map>()
                .map(
                  (payment) =>
                      Map<String, dynamic>.from(payment),
                )
                .toList()
            : [];

        _paidAmount = _toDouble(
          paidAmountValue,
        );

        _outstandingAmount = _toDouble(
          outstandingAmountValue,
        );

        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  // ===========================================================================
  // VALUE HELPERS
  // ===========================================================================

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

  String _money(dynamic value) {
    return '₹${_toDouble(value).toStringAsFixed(2)}';
  }

  String _text(dynamic value) {
    if (value == null) return '-';

    if (value is Map) {
      return '-';
    }

    final text = value.toString().trim();

    return text.isEmpty ? '-' : text;
  }

  String _mapString(
    dynamic value,
    List<String> keys,
  ) {
    if (value is! Map) {
      return '';
    }

    for (final key in keys) {
      final item = value[key];

      if (item == null) continue;

      final text = item.toString().trim();

      if (text.isNotEmpty) {
        return text;
      }
    }

    return '';
  }

  dynamic _mapValue(
    dynamic value,
    List<String> keys,
  ) {
    if (value is! Map) {
      return null;
    }

    for (final key in keys) {
      if (value.containsKey(key) &&
          value[key] != null) {
        return value[key];
      }
    }

    return null;
  }

  String _objectId(
    dynamic value,
  ) {
    if (value is Map) {
      return _mapString(
        value,
        [
          '_id',
          'id',
        ],
      );
    }

    if (value == null) {
      return '';
    }

    return value.toString();
  }

  String _formatDate(dynamic value) {
    if (value == null) return '-';

    final date = DateTime.tryParse(
      value.toString(),
    );

    if (date == null) {
      return value.toString();
    }

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  // ===========================================================================
  // CUSTOMER HELPERS
  // ===========================================================================

  String _customerName() {
    final snapshotName =
        _text(_sale?['customerName']);

    if (snapshotName != '-') {
      return snapshotName;
    }

    final customer =
        _sale?['customerId'];

    final populatedName = _mapString(
      customer,
      [
        'name',
        'customerName',
        'customer_name',
      ],
    );

    return populatedName.isNotEmpty
        ? populatedName
        : '-';
  }

  String _customerPhone() {
    final snapshotPhone =
        _text(_sale?['customerPhone']);

    if (snapshotPhone != '-') {
      return snapshotPhone;
    }

    final customer =
        _sale?['customerId'];

    final populatedPhone = _mapString(
      customer,
      [
        'phone',
        'mobile',
        'phoneNumber',
        'contactPhone',
      ],
    );

    return populatedPhone.isNotEmpty
        ? populatedPhone
        : 'Not provided';
  }

  String _customerCode() {
    final customer =
        _sale?['customerId'];

    final code = _mapString(
      customer,
      [
        'customerCode',
        'code',
      ],
    );

    return code.isNotEmpty ? code : '-';
  }

  // ===========================================================================
  // BRANCH HELPERS
  // ===========================================================================

  String _branchDisplay(
    dynamic branch,
  ) {
    if (branch is Map) {
      final code = _mapString(
        branch,
        [
          'code',
          'branchCode',
        ],
      );

      final name = _mapString(
        branch,
        [
          'name',
          'branchName',
        ],
      );

      final location = _mapString(
        branch,
        [
          'location',
          'address',
        ],
      );

      if (code.isNotEmpty && location.isNotEmpty) {
        return '$code • $location';
      }

      if (code.isNotEmpty && name.isNotEmpty) {
        return '$code • $name';
      }

      if (name.isNotEmpty && location.isNotEmpty) {
        return '$name • $location';
      }

      if (name.isNotEmpty) {
        return name;
      }

      if (code.isNotEmpty) {
        return code;
      }

      if (location.isNotEmpty) {
        return location;
      }
    }

    final id = _objectId(branch);

    return id.isEmpty ? '-' : id;
  }

  String _branchAddress(
    dynamic branch,
  ) {
    if (branch is! Map) {
      return '';
    }

    return _mapString(
      branch,
      [
        'address',
        'branchAddress',
        'location',
      ],
    );
  }

  // ===========================================================================
  // PRODUCT HELPERS
  // ===========================================================================

  String _productName(
    Map<String, dynamic> item,
  ) {
    final directName = _text(
      item['productName'],
    );

    if (directName != '-') {
      return directName;
    }

    final product = item['productId'];

    final populatedName = _mapString(
      product,
      [
        'name',
        'productName',
        'product_name',
      ],
    );

    return populatedName.isNotEmpty
        ? populatedName
        : 'Product';
  }

  String _productCode(
    Map<String, dynamic> item,
  ) {
    final product = item['productId'];

    final code = _mapString(
      product,
      [
        'productCode',
        'code',
        'sku',
      ],
    );

    return code;
  }

  String _productUnit(
    Map<String, dynamic> item,
  ) {
    final directUnit = _text(
      item['unit'],
    );

    if (directUnit != '-') {
      return directUnit;
    }

    final product = item['productId'];

    final populatedUnit = _mapString(
      product,
      [
        'unit',
        'unitName',
      ],
    );

    return populatedUnit.isNotEmpty
        ? populatedUnit
        : '-';
  }

  // ===========================================================================
  // PAYMENT STATUS
  // ===========================================================================

  Color _paymentStatusColor(
    String status,
  ) {
    switch (status.toLowerCase()) {
      case 'paid':
        return Colors.green;

      case 'partial':
        return Colors.orange;

      case 'pending':
        return Colors.red;

      default:
        return Colors.blueGrey;
    }
  }

  // ===========================================================================
  // BUILD
  // ===========================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        title: const Text(
          'Invoice',
          style: TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _loadSale,
            icon: const Icon(
              Icons.refresh,
            ),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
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
                color: Colors.red,
              ),
              const SizedBox(height: 12),
              const Text(
                'Unable to load invoice',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadSale,
                child: const Text(
                  'Retry',
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_sale == null) {
      return const Center(
        child: Text(
          'Sale not found.',
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadSale,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildInvoiceHeader(),
          const SizedBox(height: 12),
          _buildCustomerCard(),
          const SizedBox(height: 12),
          _buildBranchCard(),
          const SizedBox(height: 12),
          _buildItemsCard(),
          const SizedBox(height: 12),
          _buildSummaryCard(),
          const SizedBox(height: 12),
          _buildPaymentCard(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ===========================================================================
  // INVOICE HEADER
  // ===========================================================================

  Widget _buildInvoiceHeader() {
    final invoiceNumber =
        _text(_sale!['invoiceNumber']);

    final saleDate =
        _formatDate(_sale!['saleDate']);

    return _sectionCard(
      title: 'DIPIKA CEMENT DEPO',
      icon: Icons.receipt_long_outlined,
      child: Column(
        children: [
          const Text(
            'INVOICE',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: tertiaryColor,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _infoColumn(
                  'Invoice No.',
                  invoiceNumber,
                ),
              ),
              Expanded(
                child: _infoColumn(
                  'Date',
                  saleDate,
                  alignEnd: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoColumn(
    String label,
    String value, {
    bool alignEnd = false,
  }) {
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: tertiaryColor,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          textAlign:
              alignEnd ? TextAlign.end : TextAlign.start,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: primaryColor,
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // CUSTOMER
  // ===========================================================================

  Widget _buildCustomerCard() {
    final customer =
        _sale!['customerId'];

    final customerId =
        _objectId(customer);

    final site =
        _sale!['siteId'];

    final siteName = _mapString(
      site,
      [
        'siteName',
        'name',
      ],
    );

    return _sectionCard(
      title: 'Customer',
      icon: Icons.person_outline,
      child: Column(
        children: [
          _detailRow(
            'Name',
            _customerName(),
          ),
          _detailRow(
            'Phone',
            _customerPhone(),
          ),
          if (_customerCode() != '-')
            _detailRow(
              'Customer Code',
              _customerCode(),
            ),
          if (customerId.isNotEmpty)
            _detailRow(
              'Customer ID',
              customerId,
            ),
          if (siteName.isNotEmpty)
            _detailRow(
              'Site',
              siteName,
            ),
        ],
      ),
    );
  }

  // ===========================================================================
  // BRANCH
  // ===========================================================================

  Widget _buildBranchCard() {
    final sellingBranch =
        _sale!['sellingBranchId'];

    final fulfillmentBranch =
        _sale!['fulfillmentBranchId'];

    final notes =
        _text(_sale!['notes']);

    return _sectionCard(
      title: 'Branch Details',
      icon: Icons.store_outlined,
      child: Column(
        children: [
          _detailRow(
            'Selling Branch',
            _branchDisplay(
              sellingBranch,
            ),
          ),
          if (_branchAddress(sellingBranch).isNotEmpty)
            _detailRow(
              'Selling Address',
              _branchAddress(
                sellingBranch,
              ),
            ),
          _detailRow(
            'Fulfillment Branch',
            _branchDisplay(
              fulfillmentBranch,
            ),
          ),
          if (_branchAddress(fulfillmentBranch).isNotEmpty)
            _detailRow(
              'Delivery Address',
              _branchAddress(
                fulfillmentBranch,
              ),
            ),
          if (notes != '-')
            _detailRow(
              'Sale Notes',
              notes,
            ),
        ],
      ),
    );
  }

  // ===========================================================================
  // PRODUCTS
  // ===========================================================================

  Widget _buildItemsCard() {
    return _sectionCard(
      title: 'Products',
      icon: Icons.inventory_2_outlined,
      child: _saleItems.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(8),
              child: Text(
                'No sale items found.',
              ),
            )
          : Column(
              children: [
                for (int i = 0;
                    i < _saleItems.length;
                    i++) ...[
                  _buildItem(
                    _saleItems[i],
                    i + 1,
                  ),
                  if (i != _saleItems.length - 1)
                    const Divider(
                      height: 24,
                    ),
                ],
              ],
            ),
    );
  }

  Widget _buildItem(
    Map<String, dynamic> item,
    int index,
  ) {
    final productName =
        _productName(item);

    final productCode =
        _productCode(item);

    final unit =
        _productUnit(item);

    final quantity =
        _toDouble(item['quantity']);

    final sellingPrice =
        _toDouble(item['sellingPrice']);

    final lineTotal =
        _toDouble(item['lineTotal']);

    return Row(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: secondaryColor.withValues(
              alpha: 0.1,
            ),
            borderRadius:
                BorderRadius.circular(8),
          ),
          child: Text(
            '$index',
            style: const TextStyle(
              color: secondaryColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                productName,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: primaryColor,
                ),
              ),
              if (productCode.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  productCode,
                  style: const TextStyle(
                    fontSize: 11,
                    color: tertiaryColor,
                  ),
                ),
              ],
              const SizedBox(height: 5),
              Text(
                '${_formatQuantity(quantity)} '
                '$unit × ${_money(sellingPrice)}',
                style: const TextStyle(
                  fontSize: 13,
                  color: tertiaryColor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          _money(lineTotal),
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: primaryColor,
          ),
        ),
      ],
    );
  }

  String _formatQuantity(
    double value,
  ) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }

    return value.toStringAsFixed(2);
  }

  // ===========================================================================
  // BILL SUMMARY
  // ===========================================================================

  Widget _buildSummaryCard() {
    return _sectionCard(
      title: 'Bill Summary',
      icon: Icons.receipt_long_outlined,
      child: Column(
        children: [
          _amountRow(
            'Subtotal',
            _money(_sale!['subtotal']),
          ),
          _amountRow(
            'Discount',
            '- ${_money(_sale!['discount'])}',
          ),
          _amountRow(
            'Taxable Amount',
            _money(_sale!['taxableAmount']),
          ),
          _amountRow(
            'CGST',
            _money(_sale!['cgstAmount']),
          ),
          _amountRow(
            'SGST',
            _money(_sale!['sgstAmount']),
          ),
          _amountRow(
            'IGST',
            _money(_sale!['igstAmount']),
          ),
          _amountRow(
            'Tax',
            _money(_sale!['taxAmount']),
          ),
          _amountRow(
            'Delivery Charges',
            _money(_sale!['deliveryCharges']),
          ),
          const Divider(
            height: 24,
          ),
          _amountRow(
            'Grand Total',
            _money(_sale!['totalAmount']),
            isTotal: true,
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // PAYMENT
  // ===========================================================================

  Widget _buildPaymentCard() {
    final paymentType =
        _text(_sale!['paymentType']);

    final paymentStatus =
        _text(_sale!['paymentStatus']);

    final statusColor =
        _paymentStatusColor(paymentStatus);

    return _sectionCard(
      title: 'Payment',
      icon: Icons.payments_outlined,
      child: Column(
        children: [
          _detailRow(
            'Payment Type',
            paymentType.toUpperCase(),
          ),
          Row(
            mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Status',
                style: TextStyle(
                  color: tertiaryColor,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(
                    alpha: 0.1,
                  ),
                  borderRadius:
                      BorderRadius.circular(20),
                ),
                child: Text(
                  paymentStatus.toUpperCase(),
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _amountRow(
            'Paid Amount',
            _money(_paidAmount),
          ),
          _amountRow(
            'Outstanding',
            _money(_outstandingAmount),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // COMMON UI
  // ===========================================================================

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: 0.04,
            ),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: secondaryColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: primaryColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _detailRow(
    String label,
    String value,
  ) {
    return Padding(
      padding:
          const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: tertiaryColor,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: primaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _amountRow(
    String label,
    String value, {
    bool isTotal = false,
  }) {
    return Padding(
      padding:
          const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment:
            MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize:
                  isTotal ? 16 : 14,
              fontWeight: isTotal
                  ? FontWeight.w800
                  : FontWeight.w500,
              color: tertiaryColor,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize:
                  isTotal ? 18 : 14,
              fontWeight: FontWeight.w800,
              color: isTotal
                  ? secondaryColor
                  : primaryColor,
            ),
          ),
        ],
      ),
    );
  }
}
