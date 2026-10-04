import 'package:flutter/material.dart';

import '../../services/branch_service.dart';
import '../../services/operations_service.dart';
import '../../services/product_service.dart';
import '../../services/sale_service.dart';

class OperationsScreen extends StatefulWidget {
  final String initialModule;
  final String? initialBranchId;

  const OperationsScreen({
    super.key,
    this.initialModule = 'Purchases',
    this.initialBranchId,
  });

  @override
  State<OperationsScreen> createState() => _OperationsScreenState();
}

class _OperationsScreenState extends State<OperationsScreen> {
  static const Color primaryColor = Color(0xFF1E293B);
  static const Color secondaryColor = Color(0xFFF97316);
  static const Color tertiaryColor = Color(0xFF64748B);
  static const Color backgroundColor = Color(0xFFF1F5F9);

  final OperationsService _operationsService = OperationsService();
  final BranchService _branchService = BranchService();
  final ProductService _productService = ProductService();
  final SaleService _saleService = SaleService();
  final TextEditingController _searchController = TextEditingController();

  static const List<String> _modules = [
    'Purchases',
    'Suppliers',
    'Stock Receipts',
    'Stock Transfers',
    'Expenses',
    'Labour',
    'Daily Books',
    'Sales Returns',
  ];

  String _module = 'Purchases';
  String _selectedBranchId = '';
  List<Map<String, dynamic>> _branches = [];
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _suppliers = [];
  List<Map<String, dynamic>> _purchases = [];
  List<Map<String, dynamic>> _receipts = [];
  List<Map<String, dynamic>> _transfers = [];
  List<Map<String, dynamic>> _expenses = [];
  List<Map<String, dynamic>> _labour = [];
  List<Map<String, dynamic>> _labourTransactions = [];
  List<Map<String, dynamic>> _dailyBooks = [];
  List<Map<String, dynamic>> _returns = [];
  List<Map<String, dynamic>> _sales = [];

  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _module = _modules.contains(widget.initialModule)
        ? widget.initialModule
        : 'Purchases';
    _selectedBranchId = widget.initialBranchId ?? '';
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final results = await Future.wait([
        _branchService.getBranches(),
        _productService.getProducts(),
        _operationsService.getSuppliers(),
        _operationsService.getPurchases(),
        _operationsService.getStockReceipts(),
        _operationsService.getStockTransfers(),
        _operationsService.getExpenses(),
        _operationsService.getLabour(),
        _operationsService.getLabourTransactions(),
        _operationsService.getDailyBooks(),
        _operationsService.getSalesReturns(),
        _saleService.getSales(),
      ]);
      if (!mounted) return;
      setState(() {
        _branches = results[0];
        _products = results[1];
        _suppliers = results[2];
        _purchases = results[3];
        _receipts = results[4];
        _transfers = results[5];
        _expenses = results[6];
        _labour = results[7];
        _labourTransactions = results[8];
        _dailyBooks = results[9];
        _returns = results[10];
        _sales = results[11];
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

  String _id(dynamic value) {
    if (value is Map) return value['_id']?.toString() ?? '';
    return value?.toString() ?? '';
  }

  Map<String, dynamic>? _findById(
    List<Map<String, dynamic>> records,
    String id,
  ) {
    for (final record in records) {
      if (record['_id']?.toString() == id) return record;
    }
    return null;
  }

  String _branchName(dynamic value) {
    if (value is Map) {
      final code = value['code']?.toString() ?? '';
      final name = value['name']?.toString() ?? '';
      final address = value['address']?.toString() ?? '';
      final readable = [
        code,
        name,
        address,
      ].where((part) => part.isNotEmpty).toSet().join(' • ');
      if (readable.isNotEmpty) return readable;
    }
    final branchId = _id(value);
    final branch = _findById(_branches, branchId);
    if (branch == null) return '-';
    final code = branch['code']?.toString() ?? '';
    final name = branch['name']?.toString() ?? '';
    final address = branch['address']?.toString() ?? '';
    return [
      code,
      name,
      address,
    ].where((part) => part.isNotEmpty).toSet().join(' • ');
  }

  String _productName(dynamic value) {
    if (value is Map && value['name'] != null) return value['name'].toString();
    final productId = _id(value);
    final product = _findById(_products, productId);
    return product?['name']?.toString() ??
        (value is Map ? value['name']?.toString() ?? 'Product' : 'Product');
  }

  String _supplierName(dynamic value) {
    if (value is Map && value['name'] != null) return value['name'].toString();
    final supplierId = _id(value);
    final supplier = _findById(_suppliers, supplierId);
    return supplier?['name']?.toString() ??
        (value is Map ? value['name']?.toString() ?? 'Supplier' : 'Supplier');
  }

  String _originalInvoice(dynamic value) {
    if (value is Map) {
      return value['invoiceNumber']?.toString() ?? 'Original invoice';
    }
    final sale = _findById(_sales, _id(value));
    return sale?['invoiceNumber']?.toString() ?? 'Original invoice';
  }

  double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _money(dynamic value) => '₹${_number(value).toStringAsFixed(2)}';

  String _date(dynamic value) {
    final parsed = DateTime.tryParse(value?.toString() ?? '');
    if (parsed == null) return '-';
    return '${parsed.day.toString().padLeft(2, '0')}/${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
  }

  List<Map<String, dynamic>> get _visibleRecords {
    final search = _searchController.text.trim().toLowerCase();
    var records = switch (_module) {
      'Suppliers' => _suppliers,
      'Purchases' => _purchases,
      'Stock Receipts' => _receipts,
      'Stock Transfers' => _transfers,
      'Expenses' => _expenses,
      'Labour' => _labour,
      'Daily Books' => _dailyBooks,
      _ => _returns,
    };
    if (_selectedBranchId.isNotEmpty && _module != 'Suppliers') {
      records = records.where((record) {
        if (_module == 'Stock Transfers') {
          return _id(record['fromBranchId']) == _selectedBranchId ||
              _id(record['toBranchId']) == _selectedBranchId;
        }
        final branchValue = switch (_module) {
          'Purchases' => record['branchId'],
          'Stock Receipts' => record['branchId'],
          'Expenses' => record['branchId'],
          'Labour' => record['branchId'],
          'Daily Books' => record['branchId'],
          'Sales Returns' => record['returnBranchId'],
          _ => null,
        };
        return _id(branchValue) == _selectedBranchId;
      }).toList();
    }
    if (search.isEmpty) return records;
    return records
        .where(
          (record) => record.values.any((value) {
            if (value is Map) {
              return value.values.any(
                (nested) => nested.toString().toLowerCase().contains(search),
              );
            }
            return value?.toString().toLowerCase().contains(search) ?? false;
          }),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text(
          'ERP Operations',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.white,
        foregroundColor: primaryColor,
        actions: [
          IconButton(
            onPressed: _loadData,
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: _module == 'Daily Books'
          ? null
          : FloatingActionButton.extended(
              onPressed: _isSubmitting ? null : _openCreateForm,
              backgroundColor: secondaryColor,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: Text(_createLabel),
            ),
      body: _buildBody(),
    );
  }

  String get _createLabel => switch (_module) {
    'Suppliers' => 'Add Supplier',
    'Purchases' => 'New Purchase',
    'Stock Receipts' => 'New Receipt',
    'Stock Transfers' => 'Transfer Stock',
    'Expenses' => 'Add Expense',
    'Labour' => 'Add Labour',
    'Sales Returns' => 'Create Return',
    _ => 'Add',
  };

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
                color: Colors.redAccent,
                size: 42,
              ),
              const SizedBox(height: 10),
              const Text(
                'Unable to load operations data',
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

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Column(
            children: [
              DropdownButtonFormField<String>(
                initialValue: _module,
                decoration: const InputDecoration(
                  labelText: 'Module',
                  prefixIcon: Icon(Icons.tune),
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
                items: _modules
                    .map(
                      (module) =>
                          DropdownMenuItem(value: module, child: Text(module)),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _module = value;
                      _searchController.clear();
                    });
                  }
                },
              ),
              if (_module != 'Suppliers') ...[
                const SizedBox(height: 9),
                DropdownButtonFormField<String>(
                  initialValue: _selectedBranchId,
                  decoration: const InputDecoration(
                    labelText: 'Branch filter',
                    prefixIcon: Icon(Icons.store_outlined),
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: '',
                      child: Text('All branches'),
                    ),
                    ..._branches.map(
                      (branch) => DropdownMenuItem(
                        value: branch['_id']?.toString() ?? '',
                        child: Text(_branchName(branch)),
                      ),
                    ),
                  ],
                  onChanged: (value) =>
                      setState(() => _selectedBranchId = value ?? ''),
                ),
              ],
              const SizedBox(height: 9),
              TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: _module == 'Suppliers'
                      ? 'Search supplier name, code or phone'
                      : 'Search records',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () => setState(_searchController.clear),
                          icon: const Icon(Icons.close),
                        ),
                  border: const OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
        Expanded(child: _buildRecordList()),
      ],
    );
  }

  Widget _buildRecordList() {
    final records = _visibleRecords;
    if (records.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.45,
            child: Center(
              child: Text('No ${_module.toLowerCase()} records found.'),
            ),
          ),
        ],
      );
    }
    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: records.length,
        separatorBuilder: (_, _) => const SizedBox(height: 9),
        itemBuilder: (context, index) => _recordTile(records[index]),
      ),
    );
  }

  Widget _recordTile(Map<String, dynamic> record) {
    final (title, subtitle, trailing) = switch (_module) {
      'Suppliers' => (
        '${record['name'] ?? 'Supplier'}',
        '${record['supplierCode'] ?? '-'} • ${record['phone'] ?? 'No phone'}',
        (record['status'] ?? 'active').toString().toUpperCase(),
      ),
      'Purchases' => (
        '${record['invoiceNumber'] ?? 'Purchase'}',
        '${_supplierName(record['supplierId'])} • ${_branchName(record['branchId'])} • ${_date(record['purchaseDate'])}',
        _money(record['totalAmount']),
      ),
      'Stock Receipts' => (
        'Receipt • ${_date(record['receiptDate'])}',
        '${_branchName(record['branchId'])} • ${_date(record['receiptDate'])}${record['notes']?.toString().trim().isNotEmpty == true ? ' • ${record['notes']}' : ''}',
        (record['status'] ?? '-').toString().toUpperCase(),
      ),
      'Stock Transfers' => (
        'Stock moved',
        '${_branchName(record['fromBranchId'])} → ${_branchName(record['toBranchId'])} • ${_date(record['transferDate'])}',
        'Completed immediately',
      ),
      'Expenses' => (
        '${record['expenseCategory'] ?? 'Expense'}',
        '${_branchName(record['branchId'])} • ${_date(record['expenseDate'])} • ${record['paymentMode'] ?? '-'}',
        _money(record['amount']),
      ),
      'Labour' => (
        '${record['name'] ?? 'Labour'}',
        '${record['labourType'] ?? '-'} • ${_branchName(record['branchId'])} • ${record['phone'] ?? 'No phone'}',
        (record['status'] ?? 'active').toString().toUpperCase(),
      ),
      'Daily Books' => (
        'Daily book • ${_date(record['bookDate'])}',
        '${_branchName(record['branchId'])} • ${(record['status'] ?? '-').toString().toUpperCase()}',
        _money(record['closingBalance']),
      ),
      _ => (
        'Sales return',
        '${record['returnNumber'] ?? 'Return'} • ${_originalInvoice(record['originalSaleId'])} • ${_date(record['returnDate'])}',
        _money(record['totalAmount']),
      ),
    };

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFFFF7ED),
          child: Icon(_moduleIcon, color: secondaryColor, size: 20),
        ),
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: primaryColor,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: tertiaryColor, fontSize: 12),
          ),
        ),
        trailing: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 115),
          child: Text(
            trailing,
            textAlign: TextAlign.end,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: primaryColor,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
        onTap: () => _openRecordDetails(record),
      ),
    );
  }

  IconData get _moduleIcon => switch (_module) {
    'Suppliers' => Icons.local_shipping_outlined,
    'Purchases' => Icons.shopping_bag_outlined,
    'Stock Receipts' => Icons.inventory_2_outlined,
    'Stock Transfers' => Icons.swap_horiz,
    'Expenses' => Icons.money_off_outlined,
    'Labour' => Icons.engineering_outlined,
    'Daily Books' => Icons.menu_book_outlined,
    _ => Icons.assignment_return_outlined,
  };

  Future<void> _openRecordDetails(Map<String, dynamic> record) async {
    if (_module == 'Suppliers') {
      final supplierId = _id(record['_id']);
      final history = _purchases
          .where((purchase) => _id(purchase['supplierId']) == supplierId)
          .toList();
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(record['name']?.toString() ?? 'Supplier'),
          content: SizedBox(
            width: 420,
            child: ListView(
              shrinkWrap: true,
              children: [
                Text('Code: ${record['supplierCode'] ?? '-'}'),
                Text('Phone: ${record['phone'] ?? '-'}'),
                Text('Email: ${record['email'] ?? '-'}'),
                Text('Address: ${record['address'] ?? '-'}'),
                const Divider(height: 22),
                const Text(
                  'Purchase history',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                if (history.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Text('No purchase history.'),
                  ),
                ...history.map(
                  (purchase) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      purchase['invoiceNumber']?.toString() ?? 'Purchase',
                    ),
                    subtitle: Text(
                      '${_date(purchase['purchaseDate'])} • ${_branchName(purchase['branchId'])}',
                    ),
                    trailing: Text(_money(purchase['totalAmount'])),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
      return;
    }

    if (_module == 'Stock Receipts') {
      final receiptId = _id(record['_id']);
      try {
        final items = await _operationsService.getStockReceiptItems(receiptId);
        if (!mounted) return;
        await _showItemsDialog(
          'Received items',
          items,
          description:
              '${_branchName(record['branchId'])} • ${_date(record['receiptDate'])} • ${record['status'] ?? '-'}${record['notes']?.toString().trim().isNotEmpty == true ? ' • ${record['notes']}' : ''}',
        );
      } catch (error) {
        if (mounted) _message(error.toString());
      }
      return;
    }

    if (_module == 'Stock Transfers') {
      final transferId = _id(record['_id']);
      try {
        final items = await _operationsService.getStockTransferItems(
          transferId,
        );
        if (!mounted) return;
        await _showItemsDialog('Transferred items', items);
      } catch (error) {
        if (mounted) _message(error.toString());
      }
      return;
    }

    if (_module == 'Labour') {
      final labourId = _id(record['_id']);
      final transactions = _labourTransactions
          .where((item) => _id(item['labourId']) == labourId)
          .toList();
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(record['name']?.toString() ?? 'Labour'),
          content: SizedBox(
            width: 420,
            child: ListView(
              shrinkWrap: true,
              children: [
                Text(
                  '${record['labourType'] ?? '-'} • ${_branchName(record['branchId'])}',
                ),
                Text(
                  'Daily rate: ${record['dailyRate'] == null ? '-' : _money(record['dailyRate'])}',
                ),
                const Divider(height: 22),
                const Text(
                  'Daily income and amount taken',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                if (transactions.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text('No recorded transactions.'),
                  ),
                ...transactions.map(
                  (item) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '${item['transactionType'] ?? 'Transaction'} • ${_money(item['amount'])}',
                    ),
                    subtitle: Text(_date(item['transactionDate'])),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(context);
                _labourTransactionForm(record);
              },
              icon: const Icon(Icons.add),
              label: const Text('Record transaction'),
            ),
          ],
        ),
      );
      return;
    }

    if (_module == 'Daily Books') {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Daily book • ${_date(record['bookDate'])}'),
          content: SizedBox(
            width: 420,
            child: ListView(
              shrinkWrap: true,
              children: [
                _metric('Branch', _branchName(record['branchId'])),
                _metric('Opening balance', _money(record['openingBalance'])),
                _metric('Total sales', _money(record['totalSales'])),
                _metric('Cash sales', _money(record['cashSales'])),
                _metric('Credit sales', _money(record['creditSales'])),
                _metric('Cash received', _money(record['cashReceived'])),
                _metric('UPI received', _money(record['upiReceived'])),
                _metric('Bank received', _money(record['bankReceived'])),
                _metric('Other received', _money(record['otherReceived'])),
                _metric(
                  'Customer collections',
                  _money(record['totalCollections']),
                ),
                _metric('Cash refunded', _money(record['cashRefunded'])),
                _metric('UPI refunded', _money(record['upiRefunded'])),
                _metric('Bank refunded', _money(record['bankRefunded'])),
                _metric('Other refunded', _money(record['otherRefunded'])),
                _metric('Total refunds', _money(record['totalRefunds'])),
                _metric('Expenses', _money(record['totalExpenses'])),
                _metric(
                  'Labour withdrawals',
                  _money(record['labourWithdrawals']),
                ),
                _metric('Sales returns', _money(record['totalSalesReturns'])),
                _metric('Closing balance', _money(record['closingBalance'])),
                Text('Status: ${record['status'] ?? '-'}'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
      return;
    }

    if (_module == 'Purchases') {
      final purchaseId = _id(record['_id']);
      try {
        final results = await Future.wait([
          _operationsService.getPurchaseItems(purchaseId),
          _operationsService.getStockReceiptsByPurchase(purchaseId),
        ]);
        if (!mounted) return;
        final receipts = results[1];
        final linkage = receipts.isEmpty
            ? 'No linked stock receipt was returned.'
            : 'Linked receipt: ${receipts.map((receipt) => '${_date(receipt['receiptDate'])} • ${receipt['status'] ?? '-'}').join(', ')}';
        await _showItemsDialog(
          'Purchase items',
          results[0],
          description: linkage,
        );
      } catch (error) {
        if (mounted) _message(error.toString());
      }
      return;
    }

    if (_module == 'Sales Returns') {
      final returnId = _id(record['_id']);
      try {
        final details = await _operationsService.getSalesReturnById(returnId);
        if (!mounted) return;
        final originalSale = details['originalSaleId'];
        final items = details['items'] is List
            ? (details['items'] as List)
                  .whereType<Map>()
                  .map((item) => Map<String, dynamic>.from(item))
                  .toList()
            : <Map<String, dynamic>>[];
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('Return ${details['returnNumber'] ?? ''}'),
            content: SizedBox(
              width: 420,
              child: ListView(
                shrinkWrap: true,
                children: [
                  Text('Invoice: ${_originalInvoice(originalSale)}'),
                  Text(
                    'Customer: ${details['customerId'] is Map ? (details['customerId'] as Map)['name'] ?? '-' : 'Customer'}',
                  ),
                  Text('Return date: ${_date(details['returnDate'])}'),
                  Text('Branch: ${_branchName(details['returnBranchId'])}'),
                  Text('Returned total: ${_money(details['totalAmount'])}'),
                  Text(
                    'Refund: ${details['refundMode'] ?? 'none'} • ${_money(details['refundAmount'])}',
                  ),
                  if (details['reason']?.toString().trim().isNotEmpty == true)
                    Text('Reason: ${details['reason']}'),
                  const Divider(height: 22),
                  const Text(
                    'Returned items',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  ...items.map(
                    (item) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(_productName(item['productId'])),
                      subtitle: Text(
                        '${item['quantity'] ?? '-'} ${item['unit'] ?? ''}',
                      ),
                      trailing: item['lineTotal'] == null
                          ? null
                          : Text(_money(item['lineTotal'])),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      } catch (error) {
        if (mounted) _message(error.toString());
      }
      return;
    }

    if (_module == 'Expenses') {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(record['expenseCategory']?.toString() ?? 'Expense'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Amount: ${_money(record['amount'])}'),
              Text('Date: ${_date(record['expenseDate'])}'),
              Text('Branch: ${_branchName(record['branchId'])}'),
              Text('Payment mode: ${record['paymentMode'] ?? '-'}'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }
  }

  Widget _metric(String label, String value) => ListTile(
    dense: true,
    contentPadding: EdgeInsets.zero,
    title: Text(label, style: const TextStyle(color: tertiaryColor)),
    trailing: Text(
      value,
      style: const TextStyle(color: primaryColor, fontWeight: FontWeight.w700),
    ),
  );

  Future<void> _showItemsDialog(
    String title,
    List<Map<String, dynamic>> items, {
    String? description,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 420,
          child: items.isEmpty
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('No items recorded.'),
                    if (description != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(description),
                      ),
                  ],
                )
              : ListView(
                  shrinkWrap: true,
                  children: [
                    if (description != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          description,
                          style: const TextStyle(color: tertiaryColor),
                        ),
                      ),
                    ...items.map(
                      (item) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(_productName(item['productId'])),
                        subtitle: Text(
                          '${item['quantity'] ?? '-'} ${item['unit'] ?? ''}',
                        ),
                        trailing: item['lineTotal'] == null
                            ? null
                            : Text(_money(item['lineTotal'])),
                      ),
                    ),
                  ],
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _openCreateForm() async {
    switch (_module) {
      case 'Suppliers':
        await _supplierForm();
        return;
      case 'Purchases':
        await _purchaseForm();
        return;
      case 'Stock Receipts':
        await _receiptForm();
        return;
      case 'Stock Transfers':
        await _transferForm();
        return;
      case 'Expenses':
        await _expenseForm();
        return;
      case 'Labour':
        await _labourForm();
        return;
      case 'Sales Returns':
        await _returnForm();
        return;
      case 'Daily Books':
        return;
    }
  }

  Future<void> _supplierForm() async {
    final code = TextEditingController();
    final name = TextEditingController();
    final phone = TextEditingController();
    final email = TextEditingController();
    final address = TextEditingController();
    final gst = TextEditingController();
    final notes = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add supplier'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _input(code, 'Supplier code', required: true),
                _input(name, 'Name', required: true),
                _input(phone, 'Phone'),
                _input(email, 'Email'),
                _input(address, 'Address'),
                _input(gst, 'GST number'),
                _input(notes, 'Notes'),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              formKey.currentState?.validate() ?? false,
            ),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (accepted == true) {
      await _submit(
        () => _operationsService.createSupplier({
          'supplierCode': code.text.trim(),
          'name': name.text.trim(),
          'status': 'active',
          if (phone.text.trim().isNotEmpty) 'phone': phone.text.trim(),
          if (email.text.trim().isNotEmpty) 'email': email.text.trim(),
          if (address.text.trim().isNotEmpty) 'address': address.text.trim(),
          if (gst.text.trim().isNotEmpty) 'gstNumber': gst.text.trim(),
          if (notes.text.trim().isNotEmpty) 'notes': notes.text.trim(),
        }),
      );
    }
    for (final controller in [code, name, phone, email, address, gst, notes]) {
      controller.dispose();
    }
  }

  Future<void> _purchaseForm() async {
    if (_suppliers.isEmpty || _branches.isEmpty || _products.isEmpty) {
      _message(
        'Purchases require at least one supplier, active branch, and product.',
      );
      return;
    }
    final invoice = TextEditingController();
    final quantity = TextEditingController(text: '1');
    final price = TextEditingController(text: '0');
    final tax = TextEditingController(text: '0');
    String? supplierId = _suppliers.first['_id']?.toString();
    String? branchId = _selectedBranchId.isNotEmpty
        ? _selectedBranchId
        : _branches.first['_id']?.toString();
    String? productId = _products.first['_id']?.toString();
    String paymentStatus = 'pending';
    DateTime purchaseDate = DateTime.now();
    final purchaseItems = <Map<String, dynamic>>[];
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('New purchase'),
            content: SizedBox(
              width: 460,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: supplierId,
                      decoration: const InputDecoration(labelText: 'Supplier'),
                      items: _suppliers
                          .map(
                            (s) => DropdownMenuItem(
                              value: s['_id']?.toString(),
                              child: Text(s['name']?.toString() ?? 'Supplier'),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setDialogState(() => supplierId = value),
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: branchId,
                      decoration: const InputDecoration(
                        labelText: 'Receiving branch',
                      ),
                      items: _branches
                          .map(
                            (b) => DropdownMenuItem(
                              value: b['_id']?.toString(),
                              child: Text(_branchName(b)),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setDialogState(() => branchId = value),
                    ),
                    _input(invoice, 'Supplier invoice number', required: true),
                    _dateSelector(purchaseDate, () async {
                      final value = await _pickDate(purchaseDate);
                      if (value != null) {
                        setDialogState(() => purchaseDate = value);
                      }
                    }),
                    DropdownButtonFormField<String>(
                      initialValue: productId,
                      decoration: const InputDecoration(labelText: 'Product'),
                      items: _products
                          .map(
                            (p) => DropdownMenuItem(
                              value: p['_id']?.toString(),
                              child: Text(p['name']?.toString() ?? 'Product'),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setDialogState(() => productId = value),
                    ),
                    _input(quantity, 'Quantity', numeric: true, required: true),
                    _input(
                      price,
                      'Purchase price',
                      numeric: true,
                      required: true,
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () {
                          final q = _number(quantity.text);
                          final unitPrice = _number(price.text);
                          if (productId == null || q <= 0 || unitPrice < 0) {
                            return;
                          }
                          final product = _products.firstWhere(
                            (item) => item['_id']?.toString() == productId,
                          );
                          purchaseItems.add({
                            'productId': productId,
                            'quantity': q,
                            'unit': product['unit']?.toString() ?? 'unit',
                            'purchasePrice': unitPrice,
                            'lineTotal': q * unitPrice,
                          });
                          quantity.clear();
                          price.clear();
                          setDialogState(() {});
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('Add item'),
                      ),
                    ),
                    ...purchaseItems.map(
                      (item) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(_productName(item['productId'])),
                        subtitle: Text(
                          '${item['quantity']} ${item['unit']} × ${_money(item['purchasePrice'])}',
                        ),
                        trailing: Text(_money(item['lineTotal'])),
                      ),
                    ),
                    _input(tax, 'Tax amount', numeric: true),
                    DropdownButtonFormField<String>(
                      initialValue: paymentStatus,
                      decoration: const InputDecoration(
                        labelText: 'Payment status',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'pending',
                          child: Text('Pending'),
                        ),
                        DropdownMenuItem(
                          value: 'partial',
                          child: Text('Partial'),
                        ),
                        DropdownMenuItem(value: 'paid', child: Text('Paid')),
                      ],
                      onChanged: (value) => setDialogState(
                        () => paymentStatus = value ?? 'pending',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Create purchase'),
              ),
            ],
          );
        },
      ),
    );
    if (accepted == true) {
      final taxAmount = _number(tax.text);
      if (invoice.text.trim().isEmpty ||
          purchaseItems.isEmpty ||
          supplierId == null ||
          branchId == null) {
        _message('Complete the purchase details and add at least one item.');
      } else {
        final subtotal = purchaseItems.fold<double>(
          0,
          (sum, item) => sum + _number(item['lineTotal']),
        );
        await _submit(
          () => _operationsService.createPurchase(
            purchaseData: {
              'supplierId': supplierId!,
              'branchId': branchId!,
              'purchaseDate': purchaseDate.toIso8601String(),
              'invoiceNumber': invoice.text.trim(),
              'subtotal': subtotal,
              'taxAmount': taxAmount,
              'totalAmount': subtotal + taxAmount,
              'paymentStatus': paymentStatus,
            },
            items: purchaseItems,
          ),
        );
      }
    }
    for (final controller in [invoice, quantity, price, tax]) {
      controller.dispose();
    }
  }

  Future<void> _receiptForm() async {
    if (_branches.isEmpty || _products.isEmpty) {
      _message('A branch and product are required to receive stock.');
      return;
    }
    final quantity = TextEditingController(text: '1');
    final notes = TextEditingController();
    String? branchId = _selectedBranchId.isNotEmpty
        ? _selectedBranchId
        : _branches.first['_id']?.toString();
    String? productId = _products.first['_id']?.toString();
    final receiptItems = <Map<String, dynamic>>[];
    DateTime receiptDate = DateTime.now();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Receive stock'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: branchId,
                decoration: const InputDecoration(
                  labelText: 'Receiving branch',
                ),
                items: _branches
                    .map(
                      (b) => DropdownMenuItem(
                        value: b['_id']?.toString(),
                        child: Text(_branchName(b)),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setDialogState(() => branchId = value),
              ),
              DropdownButtonFormField<String>(
                initialValue: productId,
                decoration: const InputDecoration(labelText: 'Product'),
                items: _products
                    .map(
                      (p) => DropdownMenuItem(
                        value: p['_id']?.toString(),
                        child: Text(p['name']?.toString() ?? 'Product'),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setDialogState(() => productId = value),
              ),
              _dateSelector(receiptDate, () async {
                final value = await _pickDate(receiptDate);
                if (value != null) setDialogState(() => receiptDate = value);
              }),
              _input(quantity, 'Quantity', numeric: true, required: true),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    final q = _number(quantity.text);
                    if (productId == null || q <= 0) return;
                    final product = _products.firstWhere(
                      (item) => item['_id']?.toString() == productId,
                    );
                    receiptItems.add({
                      'productId': productId,
                      'quantity': q,
                      'unit': product['unit']?.toString() ?? 'unit',
                    });
                    quantity.text = '1';
                    setDialogState(() {});
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Add item'),
                ),
              ),
              ...receiptItems.map(
                (item) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(_productName(item['productId'])),
                  subtitle: Text('${item['quantity']} ${item['unit']}'),
                ),
              ),
              _input(notes, 'Notes / source'),
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'This backend operation immediately increases stock.',
                  style: TextStyle(color: tertiaryColor, fontSize: 12),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Receive'),
            ),
          ],
        ),
      ),
    );
    if (accepted == true) {
      if (receiptItems.isEmpty || branchId == null) {
        _message(
          'Select a receiving branch and add at least one positive item quantity.',
        );
      } else {
        await _submit(
          () => _operationsService.createStockReceipt(
            receiptData: {
              'branchId': branchId!,
              'receiptDate': receiptDate.toIso8601String(),
              'status': 'received',
              if (notes.text.trim().isNotEmpty) 'notes': notes.text.trim(),
            },
            items: receiptItems,
          ),
        );
      }
    }
    quantity.dispose();
    notes.dispose();
  }

  Future<void> _transferForm() async {
    if (_branches.length < 2 || _products.isEmpty) {
      _message('A transfer requires two branches and a product.');
      return;
    }
    final quantity = TextEditingController(text: '1');
    String? fromBranchId = _selectedBranchId.isNotEmpty
        ? _selectedBranchId
        : _branches.first['_id']?.toString();
    String? toBranchId = _branches
        .firstWhere(
          (branch) => branch['_id']?.toString() != fromBranchId,
        )['_id']
        ?.toString();
    String? productId = _products.first['_id']?.toString();
    final transferItems = <Map<String, dynamic>>[];
    DateTime transferDate = DateTime.now();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Transfer stock'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: fromBranchId,
                decoration: const InputDecoration(labelText: 'Source branch'),
                items: _branches
                    .map(
                      (b) => DropdownMenuItem(
                        value: b['_id']?.toString(),
                        child: Text(_branchName(b)),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setDialogState(() {
                  fromBranchId = value;
                  if (toBranchId == value) {
                    toBranchId = _branches
                        .firstWhere(
                          (branch) => branch['_id']?.toString() != value,
                        )['_id']
                        ?.toString();
                  }
                }),
              ),
              DropdownButtonFormField<String>(
                initialValue: toBranchId,
                decoration: const InputDecoration(
                  labelText: 'Destination branch',
                ),
                items: _branches
                    .where((b) => b['_id']?.toString() != fromBranchId)
                    .map(
                      (b) => DropdownMenuItem(
                        value: b['_id']?.toString(),
                        child: Text(_branchName(b)),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setDialogState(() => toBranchId = value),
              ),
              DropdownButtonFormField<String>(
                initialValue: productId,
                decoration: const InputDecoration(labelText: 'Product'),
                items: _products
                    .map(
                      (p) => DropdownMenuItem(
                        value: p['_id']?.toString(),
                        child: Text(p['name']?.toString() ?? 'Product'),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setDialogState(() => productId = value),
              ),
              _dateSelector(transferDate, () async {
                final value = await _pickDate(transferDate);
                if (value != null) setDialogState(() => transferDate = value);
              }),
              _input(quantity, 'Quantity', numeric: true, required: true),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    final q = _number(quantity.text);
                    if (productId == null ||
                        q <= 0 ||
                        transferItems.any(
                          (item) => item['productId'] == productId,
                        )) {
                      return;
                    }
                    final product = _products.firstWhere(
                      (item) => item['_id']?.toString() == productId,
                    );
                    transferItems.add({
                      'productId': productId,
                      'quantity': q,
                      'unit': product['unit']?.toString() ?? 'unit',
                    });
                    quantity.text = '1';
                    setDialogState(() {});
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Add item'),
                ),
              ),
              ...transferItems.map(
                (item) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(_productName(item['productId'])),
                  subtitle: Text('${item['quantity']} ${item['unit']}'),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'The backend completes both stock movements immediately; no acceptance route exists.',
                  style: TextStyle(color: tertiaryColor, fontSize: 12),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Transfer'),
            ),
          ],
        ),
      ),
    );
    if (accepted == true) {
      if (transferItems.isEmpty ||
          fromBranchId == null ||
          toBranchId == null ||
          fromBranchId == toBranchId) {
        _message(
          'Select different source/destination branches and add at least one item.',
        );
      } else {
        await _submit(
          () => _operationsService.createStockTransfer(
            transferData: {
              'fromBranchId': fromBranchId!,
              'toBranchId': toBranchId!,
              'transferDate': transferDate.toIso8601String(),
            },
            items: transferItems,
          ),
        );
      }
    }
    quantity.dispose();
  }

  Future<void> _expenseForm() async {
    if (_branches.isEmpty) {
      _message('No branch is available for this expense.');
      return;
    }
    final category = TextEditingController();
    final amount = TextEditingController();
    String? branchId = _selectedBranchId.isNotEmpty
        ? _selectedBranchId
        : _branches.first['_id']?.toString();
    String mode = 'cash';
    DateTime expenseDate = DateTime.now();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add expense'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: branchId,
                decoration: const InputDecoration(labelText: 'Branch'),
                items: _branches
                    .map(
                      (b) => DropdownMenuItem(
                        value: b['_id']?.toString(),
                        child: Text(_branchName(b)),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setDialogState(() => branchId = value),
              ),
              _input(category, 'Category / description', required: true),
              _dateSelector(expenseDate, () async {
                final value = await _pickDate(expenseDate);
                if (value != null) setDialogState(() => expenseDate = value);
              }),
              _input(amount, 'Amount', numeric: true, required: true),
              DropdownButtonFormField<String>(
                initialValue: mode,
                decoration: const InputDecoration(labelText: 'Payment mode'),
                items: const [
                  DropdownMenuItem(value: 'cash', child: Text('Cash')),
                  DropdownMenuItem(value: 'upi', child: Text('UPI')),
                  DropdownMenuItem(value: 'bank', child: Text('Bank')),
                  DropdownMenuItem(value: 'other', child: Text('Other')),
                ],
                onChanged: (value) =>
                    setDialogState(() => mode = value ?? 'cash'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (accepted == true) {
      final value = _number(amount.text);
      if (branchId == null || category.text.trim().isEmpty || value <= 0) {
        _message('Enter an expense category and positive amount.');
      } else {
        await _submit(
          () => _operationsService.createExpense({
            'branchId': branchId!,
            'expenseDate': expenseDate.toIso8601String(),
            'expenseCategory': category.text.trim(),
            'amount': value,
            'paymentMode': mode,
          }),
        );
      }
    }
    category.dispose();
    amount.dispose();
  }

  Future<void> _labourForm() async {
    if (_branches.isEmpty) {
      _message('No branch is available for this labour record.');
      return;
    }
    final name = TextEditingController();
    final type = TextEditingController();
    final phone = TextEditingController();
    final rate = TextEditingController();
    String? branchId = _selectedBranchId.isNotEmpty
        ? _selectedBranchId
        : _branches.first['_id']?.toString();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add labour record'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: branchId,
                decoration: const InputDecoration(labelText: 'Branch'),
                items: _branches
                    .map(
                      (b) => DropdownMenuItem(
                        value: b['_id']?.toString(),
                        child: Text(_branchName(b)),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setDialogState(() => branchId = value),
              ),
              _input(name, 'Name', required: true),
              _input(type, 'Labour type', required: true),
              _input(phone, 'Phone'),
              _input(rate, 'Daily rate', numeric: true),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
    if (accepted == true) {
      if (branchId == null ||
          name.text.trim().isEmpty ||
          type.text.trim().isEmpty) {
        _message('Enter name, labour type, and branch.');
      } else {
        await _submit(
          () => _operationsService.createLabour({
            'branchId': branchId!,
            'name': name.text.trim(),
            'labourType': type.text.trim(),
            'status': 'active',
            if (phone.text.trim().isNotEmpty) 'phone': phone.text.trim(),
            if (rate.text.trim().isNotEmpty) 'dailyRate': _number(rate.text),
          }),
        );
      }
    }
    for (final controller in [name, type, phone, rate]) {
      controller.dispose();
    }
  }

  Future<void> _labourTransactionForm(Map<String, dynamic> labour) async {
    final amount = TextEditingController();
    final description = TextEditingController();
    String transactionType = 'earning';
    DateTime transactionDate = DateTime.now();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Labour transaction • ${labour['name'] ?? 'Labour'}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: transactionType,
                decoration: const InputDecoration(labelText: 'Transaction'),
                items: const [
                  DropdownMenuItem(
                    value: 'earning',
                    child: Text('Daily income / deposit'),
                  ),
                  DropdownMenuItem(
                    value: 'withdrawal',
                    child: Text('Amount taken'),
                  ),
                ],
                onChanged: (value) =>
                    setDialogState(() => transactionType = value ?? 'earning'),
              ),
              _input(amount, 'Amount', numeric: true, required: true),
              _dateSelector(transactionDate, () async {
                final value = await _pickDate(transactionDate);
                if (value != null) {
                  setDialogState(() => transactionDate = value);
                }
              }),
              _input(description, 'Description'),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Branch: ${_branchName(labour['branchId'])}',
                  style: const TextStyle(color: tertiaryColor, fontSize: 12),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Record'),
            ),
          ],
        ),
      ),
    );
    if (accepted == true) {
      final value = _number(amount.text);
      final labourId = _id(labour['_id']);
      if (value <= 0 || labourId.isEmpty) {
        _message('Enter a positive amount.');
      } else {
        await _submit(
          () => _operationsService.createLabourTransaction({
            'labourId': labourId,
            'transactionDate': transactionDate.toIso8601String(),
            'transactionType': transactionType,
            'amount': value,
            if (description.text.trim().isNotEmpty)
              'description': description.text.trim(),
          }),
        );
      }
    }
    amount.dispose();
    description.dispose();
  }

  Future<void> _returnForm() async {
    if (_sales.isEmpty || _branches.isEmpty) {
      _message('A sale and return branch are required.');
      return;
    }
    final query = TextEditingController();
    final reason = TextEditingController();
    final refundAmount = TextEditingController();
    String? saleId = _sales.first['_id']?.toString();
    String? branchId = _selectedBranchId.isNotEmpty
        ? _selectedBranchId
        : _branches.first['_id']?.toString();
    String refundMode = 'none';
    DateTime returnDate = DateTime.now();
    Map<String, dynamic>? returnable;
    Map<String, TextEditingController> quantities = {};
    bool loadingReturnable = true;
    try {
      if (saleId != null) {
        returnable = await _operationsService.getReturnableSale(saleId);
      }
    } catch (_) {
      loadingReturnable = false;
    }
    loadingReturnable = false;
    if (!mounted) return;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final matchingSales = _sales.where((sale) {
            final text =
                '${sale['invoiceNumber'] ?? ''} ${sale['customerName'] ?? ''} ${sale['customerPhone'] ?? ''}'
                    .toLowerCase();
            return query.text.trim().isEmpty ||
                text.contains(query.text.trim().toLowerCase());
          }).toList();
          final returnableItems = (returnable?['items'] as List? ?? [])
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
          return AlertDialog(
            title: const Text('Create sales return'),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: query,
                      decoration: const InputDecoration(
                        labelText: 'Search customer or invoice',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (_) => setDialogState(() {}),
                    ),
                    DropdownButtonFormField<String>(
                      initialValue:
                          matchingSales.any(
                            (sale) => sale['_id']?.toString() == saleId,
                          )
                          ? saleId
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Original invoice',
                      ),
                      items: matchingSales
                          .map(
                            (sale) => DropdownMenuItem(
                              value: sale['_id']?.toString(),
                              child: Text(
                                '${sale['invoiceNumber'] ?? 'Invoice'} • ${sale['customerName'] ?? 'Customer'}',
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) async {
                        saleId = value;
                        returnable = null;
                        loadingReturnable = true;
                        setDialogState(() {});
                        if (value != null) {
                          try {
                            returnable = await _operationsService
                                .getReturnableSale(value);
                          } catch (error) {
                            if (mounted) _message(error.toString());
                          }
                        }
                        loadingReturnable = false;
                        setDialogState(() {});
                      },
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: branchId,
                      decoration: const InputDecoration(
                        labelText: 'Return branch',
                      ),
                      items: _branches
                          .map(
                            (b) => DropdownMenuItem(
                              value: b['_id']?.toString(),
                              child: Text(_branchName(b)),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setDialogState(() => branchId = value),
                    ),
                    _dateSelector(returnDate, () async {
                      final value = await _pickDate(returnDate);
                      if (value != null) {
                        setDialogState(() => returnDate = value);
                      }
                    }),
                    if (loadingReturnable)
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(),
                      ),
                    if (!loadingReturnable && returnableItems.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(8),
                        child: Text('No returnable sale items.'),
                      ),
                    ...returnableItems.map((item) {
                      final itemId =
                          item['originalSaleItemId']?.toString() ?? '';
                      final controller = quantities.putIfAbsent(
                        itemId,
                        () => TextEditingController(),
                      );
                      return Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${_productName(item['productId'])}\nRemaining ${item['remainingReturnableQuantity']} ${item['unit'] ?? ''}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          SizedBox(
                            width: 105,
                            child: TextField(
                              controller: controller,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Return qty',
                              ),
                            ),
                          ),
                        ],
                      );
                    }),
                    DropdownButtonFormField<String>(
                      initialValue: refundMode,
                      decoration: const InputDecoration(
                        labelText: 'Refund / adjustment mode',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'none',
                          child: Text('No refund'),
                        ),
                        DropdownMenuItem(
                          value: 'credit_adjustment',
                          child: Text('Customer credit adjustment'),
                        ),
                        DropdownMenuItem(
                          value: 'cash',
                          child: Text('Cash refund'),
                        ),
                        DropdownMenuItem(
                          value: 'upi',
                          child: Text('UPI refund'),
                        ),
                        DropdownMenuItem(
                          value: 'bank',
                          child: Text('Bank refund'),
                        ),
                        DropdownMenuItem(
                          value: 'other',
                          child: Text('Other refund'),
                        ),
                      ],
                      onChanged: (value) =>
                          setDialogState(() => refundMode = value ?? 'none'),
                    ),
                    _input(
                      refundAmount,
                      'Refund amount (only when backend permits)',
                      numeric: true,
                    ),
                    _input(reason, 'Reason'),
                    if (returnable?['invoice'] is Map)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'Current due: ${_money((returnable!['invoice'] as Map)['currentOutstanding'])} • Excess: ${_money((returnable!['invoice'] as Map)['excessAmount'])}',
                          style: const TextStyle(
                            color: tertiaryColor,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Create return'),
              ),
            ],
          );
        },
      ),
    );
    if (accepted == true && saleId != null && branchId != null) {
      final returnableItems = (returnable?['items'] as List? ?? [])
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      final items = <Map<String, dynamic>>[];
      for (final item in returnableItems) {
        final itemId = item['originalSaleItemId']?.toString() ?? '';
        final quantity = _number(quantities[itemId]?.text);
        if (quantity > 0) {
          items.add({
            'originalSaleItemId': itemId,
            'quantity': quantity,
            'unit': item['unit'],
          });
        }
      }
      if (items.isEmpty) {
        _message('Enter at least one positive quantity to return.');
      } else {
        await _submit(
          () => _operationsService.createSalesReturn({
            'originalSaleId': saleId!,
            'returnBranchId': branchId!,
            'returnDate': returnDate.toIso8601String(),
            'items': items,
            'refundMode': refundMode,
            'refundAmount': _number(refundAmount.text),
            if (reason.text.trim().isNotEmpty) 'reason': reason.text.trim(),
          }),
        );
      }
    }
    query.dispose();
    reason.dispose();
    refundAmount.dispose();
    for (final controller in quantities.values) {
      controller.dispose();
    }
  }

  Widget _dateSelector(DateTime date, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(top: 9),
    child: Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.calendar_today_outlined, size: 17),
        label: Text('Date: ${_date(date)}'),
      ),
    ),
  );

  Future<DateTime?> _pickDate(DateTime initialDate) => showDatePicker(
    context: context,
    initialDate: initialDate,
    firstDate: DateTime(2000),
    lastDate: DateTime(2100),
  );

  Widget _input(
    TextEditingController controller,
    String label, {
    bool numeric = false,
    bool required = false,
  }) => Padding(
    padding: const EdgeInsets.only(top: 9),
    child: TextFormField(
      controller: controller,
      keyboardType: numeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      validator: required
          ? (value) => value == null || value.trim().isEmpty ? 'Required' : null
          : null,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
    ),
  );

  Future<void> _submit(Future<Map<String, dynamic>> Function() action) async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      await action();
      if (!mounted) return;
      _message('Saved successfully.');
      await _loadData();
    } catch (error) {
      if (mounted) _message(error.toString());
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
