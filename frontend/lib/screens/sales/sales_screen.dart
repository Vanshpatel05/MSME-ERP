import 'package:flutter/material.dart';

import '../../services/branch_service.dart';
import '../../services/sale_service.dart';
import 'create_sale_screen.dart';
import 'sale_detail_screen.dart';

class SalesScreen extends StatefulWidget {
  final String? customerId;
  final String? customerName;

  const SalesScreen({super.key, this.customerId, this.customerName});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  final SaleService _saleService = SaleService();
  final BranchService _branchService = BranchService();

  List<Map<String, dynamic>> _sales = [];
  Map<String, String> _branchNames = {};
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadSales();
  }

  Future<void> _loadSales() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        widget.customerId == null
            ? _saleService.getSales()
            : _saleService.getSalesByCustomer(widget.customerId!),
        _branchService.getBranches(),
      ]);
      final sales = results[0];
      final branches = results[1];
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

      if (!mounted) return;

      setState(() {
        _sales = sales;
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

  String _formatAmount(dynamic value) {
    if (value == null) return '₹0';

    final amount = double.tryParse(value.toString()) ?? 0;

    return '₹${amount.toStringAsFixed(2)}';
  }

  String _formatDate(dynamic value) {
    if (value == null) return '-';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return '-';

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  String _branchName(dynamic value) {
    if (value is! Map) return '-';
    final code = value['code']?.toString() ?? '';
    final name = value['name']?.toString() ?? '';
    if (code.isNotEmpty && name.isNotEmpty) return '$code • $name';
    return name.isNotEmpty
        ? name
        : code.isNotEmpty
        ? code
        : '-';
  }

  String _branchLabel(dynamic value) {
    if (value is Map) return _branchName(value);
    if (value == null) return '-';
    return _branchNames[value.toString()] ?? '-';
  }

  Color _statusColor(String status) {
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

  void _openCreateSale() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CreateSaleScreen()),
    ).then((_) {
      if (mounted) {
        _loadSales();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: Text(
          widget.customerName == null
              ? 'Sales'
              : '${widget.customerName} Sales',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1E293B),
        elevation: 0,
        actions: [
          IconButton(onPressed: _loadSales, icon: const Icon(Icons.refresh)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateSale,
        backgroundColor: const Color(0xFFF97316),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('New Sale'),
      ),
      body: RefreshIndicator(onRefresh: _loadSales, child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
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
                'Unable to load sales',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: _loadSales, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    if (_sales.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.65,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 64,
                      color: Colors.blueGrey.shade300,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No sales yet',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Create your first sale to see invoices here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: _sales.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final sale = _sales[index];

        final invoiceNumber = sale['invoiceNumber']?.toString() ?? 'Invoice';

        final customerName =
            sale['customerName']?.toString() ?? 'Walk-in Customer';

        final paymentStatus = sale['paymentStatus']?.toString() ?? 'pending';

        final paymentType = sale['paymentType']?.toString() ?? '-';

        final saleId = sale['_id']?.toString();
        final sellingBranch = _branchLabel(sale['sellingBranchId']);
        final fulfillmentBranch = _branchLabel(sale['fulfillmentBranchId']);

        return Card(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),

            onTap: () {
              if (saleId == null || saleId.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Sale ID is missing.')),
                );
                return;
              }

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SaleDetailScreen(saleId: saleId),
                ),
              );
            },

            leading: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.receipt_long, color: Color(0xFFF97316)),
            ),

            title: Text(
              invoiceNumber,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),

            subtitle: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(customerName),
                  const SizedBox(height: 3),
                  Text(
                    '${_formatDate(sale['saleDate'])} • '
                    '${paymentType.toUpperCase()}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Sold: $sellingBranch',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  Text(
                    'Fulfilled: $fulfillmentBranch',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),

            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _formatAmount(sale['totalAmount']),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  paymentStatus.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _statusColor(paymentStatus),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
