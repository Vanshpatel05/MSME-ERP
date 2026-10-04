import 'package:flutter/material.dart';

import '../../services/branch_service.dart';
import '../../services/payment_service.dart';
import '../../services/sale_service.dart';

class CustomerPaymentsScreen extends StatefulWidget {
  final String customerId;
  final String customerName;

  const CustomerPaymentsScreen({
    super.key,
    required this.customerId,
    required this.customerName,
  });

  @override
  State<CustomerPaymentsScreen> createState() => _CustomerPaymentsScreenState();
}

class _CustomerPaymentsScreenState extends State<CustomerPaymentsScreen> {
  static const Color primaryColor = Color(0xFF1E293B);
  static const Color secondaryColor = Color(0xFFF97316);
  static const Color tertiaryColor = Color(0xFF64748B);

  final PaymentService _paymentService = PaymentService();
  final SaleService _saleService = SaleService();
  final BranchService _branchService = BranchService();
  final TextEditingController _amountController = TextEditingController();

  List<Map<String, dynamic>> _payments = [];
  List<Map<String, dynamic>> _sales = [];
  List<Map<String, dynamic>> _branches = [];
  Map<String, String> _branchNames = {};
  Map<String, String> _invoiceNumbers = {};
  String? _selectedSaleId;
  String? _selectedBranchId;
  String _paymentMode = 'cash';
  DateTime _paymentDate = DateTime.now();
  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  double _amount(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        _paymentService.getPaymentsByCustomer(widget.customerId),
        _saleService.getSalesByCustomer(widget.customerId),
        _branchService.getBranches(),
      ]);
      final payments = results[0];
      final sales = results[1];
      final branches = results[2];
      final eligibleSales = sales.where((sale) {
        final type = sale['paymentType']?.toString().toLowerCase();
        final status = sale['paymentStatus']?.toString().toLowerCase();
        return type != 'cash' && status != 'paid';
      }).toList();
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
      final invoiceNumbers = <String, String>{};
      for (final sale in sales) {
        final id = sale['_id']?.toString();
        if (id != null) {
          invoiceNumbers[id] =
              sale['invoiceNumber']?.toString() ?? 'Sale payment';
        }
      }

      if (!mounted) return;
      setState(() {
        _payments = payments;
        _sales = eligibleSales;
        _branches = branches;
        _branchNames = branchNames;
        _invoiceNumbers = invoiceNumbers;
        _selectedSaleId =
            eligibleSales.any(
              (sale) => sale['_id']?.toString() == _selectedSaleId,
            )
            ? _selectedSaleId
            : eligibleSales.isEmpty
            ? null
            : eligibleSales.first['_id']?.toString();
        _selectedBranchId =
            branches.any(
              (branch) => branch['_id']?.toString() == _selectedBranchId,
            )
            ? _selectedBranchId
            : branches.isEmpty
            ? null
            : branches.first['_id']?.toString();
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

  Future<void> _receivePayment() async {
    if (_isSubmitting) return;
    final amount = double.tryParse(_amountController.text.trim());
    if (_selectedSaleId == null ||
        _selectedBranchId == null ||
        amount == null ||
        amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Select an outstanding sale and branch, then enter a valid amount.',
          ),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await _paymentService.receivePayment(
        saleId: _selectedSaleId!,
        amount: amount,
        paymentMode: _paymentMode,
        paymentDate: _paymentDate,
        branchId: _selectedBranchId!,
      );
      if (!mounted) return;
      _amountController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment received and recorded.')),
      );
      await _loadData();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String _branchLabel(dynamic value) {
    final branchId = value is Map
        ? value['_id']?.toString() ?? ''
        : value?.toString() ?? '';
    if (value is Map) {
      final code = value['code']?.toString() ?? '';
      final name = value['name']?.toString() ?? '';
      final address = value['address']?.toString() ?? '';
      final label = [
        code,
        name,
        address,
      ].where((part) => part.isNotEmpty).toSet().join(' • ');
      if (label.isNotEmpty) return label;
    }
    return _branchNames[branchId] ?? '-';
  }

  String _date(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return '-';
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: Text('${widget.customerName} Payments'),
        backgroundColor: Colors.white,
        foregroundColor: primaryColor,
        actions: [
          IconButton(onPressed: _loadData, icon: const Icon(Icons.refresh)),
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
              const Text(
                'Unable to load payments',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _loadData, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildReceiveForm(),
          const SizedBox(height: 18),
          const Text(
            'Payment History',
            style: TextStyle(
              color: primaryColor,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          if (_payments.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: Text('No payments recorded.')),
            )
          else
            ..._payments.map(_buildPaymentRow),
        ],
      ),
    );
  }

  Widget _buildReceiveForm() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Receive Payment',
            style: TextStyle(
              color: primaryColor,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          if (_sales.isEmpty)
            const Text(
              'No outstanding non-cash sale is available for payment.',
              style: TextStyle(color: tertiaryColor),
            )
          else
            DropdownButtonFormField<String>(
              initialValue: _selectedSaleId,
              decoration: const InputDecoration(
                labelText: 'Invoice',
                border: OutlineInputBorder(),
              ),
              items: _sales.map((sale) {
                final id = sale['_id']?.toString();
                final invoice = sale['invoiceNumber']?.toString() ?? 'Invoice';
                final status = sale['paymentStatus']?.toString() ?? '';
                return DropdownMenuItem(
                  value: id,
                  child: Text('$invoice • ${status.toUpperCase()}'),
                );
              }).toList(),
              onChanged: (value) => setState(() => _selectedSaleId = value),
            ),
          const SizedBox(height: 10),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Amount',
              prefixText: '₹ ',
              border: OutlineInputBorder(),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () async {
                final selected = await showDatePicker(
                  context: context,
                  initialDate: _paymentDate,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (selected != null && mounted) {
                  setState(() => _paymentDate = selected);
                }
              },
              icon: const Icon(Icons.calendar_today_outlined, size: 17),
              label: Text('Payment date: ${_date(_paymentDate)}'),
            ),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _paymentMode,
            decoration: const InputDecoration(
              labelText: 'Payment method',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'cash', child: Text('Cash')),
              DropdownMenuItem(value: 'upi', child: Text('UPI')),
              DropdownMenuItem(value: 'bank', child: Text('Bank')),
              DropdownMenuItem(value: 'other', child: Text('Other')),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _paymentMode = value);
            },
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _selectedBranchId,
            decoration: const InputDecoration(
              labelText: 'Receiving branch',
              border: OutlineInputBorder(),
            ),
            items: _branches
                .map(
                  (branch) => DropdownMenuItem(
                    value: branch['_id']?.toString(),
                    child: Text(_branchLabel(branch)),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() => _selectedBranchId = value),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _isSubmitting || _sales.isEmpty
                  ? null
                  : _receivePayment,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.payments_outlined),
              label: Text(_isSubmitting ? 'Recording...' : 'Record payment'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentRow(Map<String, dynamic> payment) {
    final branch = payment['branchId'];
    final branchText = _branchLabel(branch);
    final sale = payment['saleId'];
    final saleId = sale is Map
        ? sale['_id']?.toString() ?? ''
        : sale?.toString() ?? '';
    final invoice = sale is Map
        ? sale['invoiceNumber']?.toString() ?? 'Sale payment'
        : _invoiceNumbers[saleId] ?? 'Sale payment';

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          const Icon(Icons.payments_outlined, color: secondaryColor),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  invoice,
                  style: const TextStyle(
                    color: primaryColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${_date(payment['paymentDate'])} • ${(payment['paymentMode'] ?? '-').toString().toUpperCase()}',
                  style: const TextStyle(color: tertiaryColor, fontSize: 12),
                ),
                Text(
                  branchText,
                  style: const TextStyle(color: tertiaryColor, fontSize: 12),
                ),
              ],
            ),
          ),
          Text(
            '₹${_amount(payment['amount']).toStringAsFixed(2)}',
            style: const TextStyle(
              color: primaryColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
