import 'package:flutter/material.dart';

import '../../services/branch_service.dart';
import '../../services/customer_ledger_service.dart';
import '../../services/payment_service.dart';
import '../../services/sale_service.dart';

class CustomerLedgerScreen extends StatefulWidget {
  final String customerId;
  final String customerName;

  const CustomerLedgerScreen({
    super.key,
    required this.customerId,
    required this.customerName,
  });

  @override
  State<CustomerLedgerScreen> createState() => _CustomerLedgerScreenState();
}

class _CustomerLedgerScreenState extends State<CustomerLedgerScreen> {
  static const Color primaryColor = Color(0xFF1E293B);
  static const Color secondaryColor = Color(0xFFF97316);
  static const Color tertiaryColor = Color(0xFF64748B);

  final CustomerLedgerService _ledgerService = CustomerLedgerService();
  final SaleService _saleService = SaleService();
  final PaymentService _paymentService = PaymentService();
  final BranchService _branchService = BranchService();

  List<Map<String, dynamic>> _entries = [];
  Map<String, String> _references = {};
  Map<String, Map<String, dynamic>> _payments = {};
  Map<String, Map<String, dynamic>> _sales = {};
  Map<String, String> _branchNames = {};
  bool _isLoading = true;
  String? _errorMessage;
  double _balance = 0;

  @override
  void initState() {
    super.initState();
    _loadLedger();
  }

  Future<void> _loadLedger() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        _ledgerService.getCustomerLedger(widget.customerId),
        _saleService.getSalesByCustomer(widget.customerId),
        _paymentService.getPaymentsByCustomer(widget.customerId),
        _branchService.getBranches(),
      ]);
      final entries = results[0];
      final sales = results[1];
      final payments = results[2];
      final branches = results[3];
      final references = <String, String>{};
      final paymentById = <String, Map<String, dynamic>>{};
      final saleById = <String, Map<String, dynamic>>{};
      final branchNames = <String, String>{};

      for (final branch in branches) {
        final id = branch['_id']?.toString();
        final code = branch['code']?.toString() ?? '';
        final name = branch['name']?.toString() ?? '';
        if (id != null) {
          branchNames[id] = code.isNotEmpty && name.isNotEmpty
              ? '$code • $name'
              : name.isNotEmpty
              ? name
              : code;
        }
      }

      for (final sale in sales) {
        final id = sale['_id']?.toString();
        if (id != null) {
          references[id] = sale['invoiceNumber']?.toString() ?? 'Sale';
          saleById[id] = sale;
        }
      }
      for (final payment in payments) {
        final id = payment['_id']?.toString();
        if (id != null) {
          paymentById[id] = payment;
          final sale = payment['saleId'];
          final saleId = sale is Map
              ? sale['_id']?.toString()
              : sale?.toString();
          references[id] = saleId == null
              ? 'Customer payment'
              : references[saleId] ?? 'Customer payment';
        }
      }

      var balance = 0.0;
      for (final entry in entries) {
        balance += _amount(entry['debit']) - _amount(entry['credit']);
      }

      if (!mounted) return;
      setState(() {
        _entries = entries;
        _references = references;
        _payments = paymentById;
        _sales = saleById;
        _branchNames = branchNames;
        _balance = balance;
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

  double _amount(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _money(dynamic value) => '₹${_amount(value).toStringAsFixed(2)}';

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
        title: Text('${widget.customerName} Ledger'),
        backgroundColor: Colors.white,
        foregroundColor: primaryColor,
        actions: [
          IconButton(onPressed: _loadLedger, icon: const Icon(Icons.refresh)),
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
                'Unable to load customer ledger',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _loadLedger,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    var runningBalance = 0.0;
    return RefreshIndicator(
      onRefresh: _loadLedger,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: primaryColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Current outstanding',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
                Text(
                  _money(_balance),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_entries.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: Text('No ledger activity.')),
            )
          else
            ..._entries.map((entry) {
              final debit = _amount(entry['debit']);
              final credit = _amount(entry['credit']);
              runningBalance += debit - credit;
              final refId = entry['referenceId']?.toString() ?? '';
              final type =
                  entry['transactionType']?.toString() ?? 'transaction';
              final payment = _payments[refId];
              final sale = _sales[refId];
              final branch = payment?['branchId'] ?? sale?['sellingBranchId'];
              final branchId = branch is Map
                  ? branch['_id']?.toString()
                  : branch?.toString();
              final branchName = branchId == null
                  ? ''
                  : _branchNames[branchId] ?? '';
              final reference =
                  _references[refId] ??
                  (type == 'opening_balance'
                      ? 'Opening balance'
                      : type.replaceAll('_', ' '));

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            reference,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: primaryColor,
                            ),
                          ),
                        ),
                        Text(
                          _date(entry['transactionDate']),
                          style: const TextStyle(
                            color: tertiaryColor,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      type == 'payment' && payment != null
                          ? 'PAYMENT • ${(payment['paymentMode'] ?? '-').toString().toUpperCase()}'
                          : type.replaceAll('_', ' ').toUpperCase(),
                      style: const TextStyle(
                        color: tertiaryColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (branchName.isNotEmpty)
                      Text(
                        branchName,
                        style: const TextStyle(
                          color: tertiaryColor,
                          fontSize: 12,
                        ),
                      ),
                    const Divider(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Debit  ${_money(debit)}',
                            style: const TextStyle(color: primaryColor),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            'Credit  ${_money(credit)}',
                            style: const TextStyle(color: primaryColor),
                          ),
                        ),
                        Text(
                          'Bal. ${_money(runningBalance)}',
                          style: const TextStyle(
                            color: secondaryColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
