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

  double _paidAmount = 0;
  double _outstandingAmount = 0;

  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadSale();
  }
Future<void> _loadSale() async {
  setState(() {
    _isLoading = true;
    _errorMessage = null;
  });

  try {
    final sale = await _saleService.getSaleById(
      widget.saleId,
    );

    if (!mounted) return;

    setState(() {
      _sale = sale;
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

    final text = value.toString().trim();

    return text.isEmpty ? '-' : text;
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

  Color _paymentStatusColor(String status) {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor:
            const Color(0xFF1E293B),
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
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_sale == null) {
      return const Center(
        child: Text('Sale not found.'),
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

  Widget _buildInvoiceHeader() {
    final invoiceNumber =
        _text(_sale!['invoiceNumber']);

    final saleDate =
        _formatDate(_sale!['saleDate']);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: 0.05,
            ),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'DIPIKA CEMENT DEPO',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'INVOICE',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF64748B),
              letterSpacing: 1.2,
            ),
          ),
          const Divider(height: 24),
          Row(
            mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
            children: [
              _infoColumn(
                'Invoice No.',
                invoiceNumber,
              ),
              _infoColumn(
                'Date',
                saleDate,
                alignEnd: true,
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
            color: Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
          ),
        ),
      ],
    );
  }

  Widget _buildCustomerCard() {
    return _sectionCard(
      title: 'Customer',
      icon: Icons.person_outline,
      child: Column(
        children: [
          _detailRow(
            'Name',
            _text(_sale!['customerName']),
          ),
          _detailRow(
            'Phone',
            _text(_sale!['customerPhone']),
          ),
          _detailRow(
            'Customer ID',
            _text(_sale!['customerId']),
          ),
          _detailRow(
            'Site ID',
            _text(_sale!['siteId']),
          ),
        ],
      ),
    );
  }

  Widget _buildBranchCard() {
    return _sectionCard(
      title: 'Branch Details',
      icon: Icons.store_outlined,
      child: Column(
        children: [
          _detailRow(
            'Selling Branch',
            _text(_sale!['sellingBranchId']),
          ),
          _detailRow(
            'Fulfillment Branch',
            _text(_sale!['fulfillmentBranchId']),
          ),
        ],
      ),
    );
  }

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
                    const Divider(height: 20),
                ],
              ],
            ),
    );
  }

  Widget _buildItem(
    Map<String, dynamic> item,
    int index,
  ) {
    return Row(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFF97316)
                .withValues(alpha: 0.1),
            borderRadius:
                BorderRadius.circular(8),
          ),
          child: Text(
            '$index',
            style: const TextStyle(
              color: Color(0xFFF97316),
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
                _text(item['productName']) != '-'
                    ? _text(item['productName'])
                    : 'Product',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${_text(item['quantity'])} '
                '${_text(item['unit'])} × '
                '${_money(item['sellingPrice'])}',
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          _money(item['lineTotal']),
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard() {
    return _sectionCard(
      title: 'Sale Summary',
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
          const Divider(height: 24),
          _amountRow(
            'Grand Total',
            _money(_sale!['totalAmount']),
            isTotal: true,
          ),
        ],
      ),
    );
  }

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
                  color: Color(0xFF64748B),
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

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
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
                color: const Color(0xFFF97316),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E293B),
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
                color: Color(0xFF64748B),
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
                color: Color(0xFF1E293B),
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
              fontSize: isTotal ? 16 : 14,
              fontWeight: isTotal
                  ? FontWeight.w800
                  : FontWeight.w500,
              color: const Color(0xFF64748B),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: isTotal ? 18 : 14,
              fontWeight: FontWeight.w800,
              color: isTotal
                  ? const Color(0xFFF97316)
                  : const Color(0xFF1E293B),
            ),
          ),
        ],
      ),
    );
  }
}