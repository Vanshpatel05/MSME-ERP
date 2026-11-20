import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/sale_model.dart';
import '../../models/sales_return_model.dart';
import '../../providers/branch_provider.dart';
import '../../providers/sales_return_provider.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/responsive_scaffold.dart';
import '../../widgets/currency_text.dart';

class SalesReturnScreen extends StatefulWidget {
  final String? initialSaleId;

  const SalesReturnScreen({super.key, this.initialSaleId});

  @override
  State<SalesReturnScreen> createState() => _SalesReturnScreenState();
}

class _SalesReturnScreenState extends State<SalesReturnScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  DateTime? _filterDate;

  // Return Form State
  String? _selectedReturnBranchId;
  String _refundMode = 'none'; // 'none', 'cash', 'upi', 'bank', 'credit_adjustment'
  final _notesController = TextEditingController();
  final Map<String, double> _returnQuantities = {};
  final Map<String, TextEditingController> _quantityControllers = {};
  final Map<String, String> _returnReasons = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _init();
    });
  }

  void _init() {
    final branchProvider = context.read<BranchProvider>();
    if (branchProvider.branches.isNotEmpty) {
      _selectedReturnBranchId =
          branchProvider.selectedBranch?.id ?? branchProvider.branches.first.id;
    }
    context.read<SalesReturnProvider>().loadReturnsHistory();

    if (widget.initialSaleId != null && widget.initialSaleId!.isNotEmpty) {
      _loadSale(widget.initialSaleId!);
    } else {
      context.read<SalesReturnProvider>().loadRecentSales();
    }
  }

  void _loadSale(String saleId) {
    _returnQuantities.clear();
    for (final c in _quantityControllers.values) {
      c.dispose();
    }
    _quantityControllers.clear();
    _returnReasons.clear();
    _notesController.clear();
    _refundMode = 'credit_adjustment';

    context.read<SalesReturnProvider>().loadReturnableSale(saleId).then((_) {
      final returnable = context.read<SalesReturnProvider>().currentReturnableSale;
      if (returnable != null && mounted) {
        final branchProvider = context.read<BranchProvider>();
        final fBranch = returnable.sale.fulfillmentBranchId;
        final sBranch = returnable.sale.sellingBranchId;
        final preferredBranch = fBranch.isNotEmpty ? fBranch : sBranch;

        if (branchProvider.branches.any((b) => b.id == preferredBranch)) {
          setState(() {
            _selectedReturnBranchId = preferredBranch;
            _refundMode = 'credit_adjustment';
          });
        }

        for (final item in returnable.items) {
          _returnQuantities[item.saleItemId] = 0.0;
          _quantityControllers[item.saleItemId] = TextEditingController(text: '0');
          _returnReasons[item.saleItemId] = 'Customer return';
        }
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _notesController.dispose();
    for (final c in _quantityControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _onPerformSearch() {
    final query = _searchController.text.trim();
    context.read<SalesReturnProvider>().searchSalesForReturn(
      query,
      date: _filterDate,
    );
  }

  void _onClearSearch() {
    _searchController.clear();
    setState(() {
      _filterDate = null;
    });
    context.read<SalesReturnProvider>().loadRecentSales();
  }

  Future<void> _pickFilterDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _filterDate ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) {
      setState(() {
        _filterDate = picked;
      });
      _onPerformSearch();
    }
  }

  void _setQuantity(ReturnableItemModel item, double newQty) {
    final clamped = newQty.clamp(0.0, item.remainingReturnableQuantity);
    setState(() {
      _returnQuantities[item.saleItemId] = clamped;
      final text = clamped == clamped.roundToDouble()
          ? clamped.toInt().toString()
          : clamped.toStringAsFixed(2);
      final controller = _quantityControllers[item.saleItemId];
      if (controller != null && controller.text != text) {
        controller.text = text;
      }
    });
  }

  double _calculateTotalReturnAmount(ReturnableSaleModel returnable) {
    double total = 0.0;
    for (final item in returnable.items) {
      final qty = _returnQuantities[item.saleItemId] ?? 0.0;
      total += qty * item.sellingPrice;
    }
    return total;
  }

  int _calculateSelectedItemsCount(ReturnableSaleModel returnable) {
    int count = 0;
    for (final item in returnable.items) {
      final qty = _returnQuantities[item.saleItemId] ?? 0.0;
      if (qty > 0) count++;
    }
    return count;
  }

  Map<String, List<SaleModel>> _groupSalesByDate(List<SaleModel> sales) {
    final Map<String, List<SaleModel>> grouped = {};
    for (final sale in sales) {
      final dateKey = Formatters.formatDate(sale.saleDate);
      grouped.putIfAbsent(dateKey, () => []).add(sale);
    }
    return grouped;
  }

  Future<void> _submitReturn(ReturnableSaleModel returnable) async {
    final itemsToReturn = <Map<String, dynamic>>[];

    for (final item in returnable.items) {
      final qty = _returnQuantities[item.saleItemId] ?? 0.0;
      if (qty > 0) {
        if (qty > item.remainingReturnableQuantity) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Return quantity for ${item.productName} cannot exceed available ${item.remainingReturnableQuantity} ${item.unit}',
              ),
              backgroundColor: AppColors.error,
            ),
          );
          return;
        }

        itemsToReturn.add({
          'originalSaleItemId': item.saleItemId,
          'quantity': qty,
          'returnPrice': item.sellingPrice,
          'unit': item.unit,
          'returnReason': _returnReasons[item.saleItemId] ?? 'Customer return',
        });
      }
    }

    if (itemsToReturn.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please specify a return quantity greater than 0 for at least one item.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final branchId = _selectedReturnBranchId ??
        (context.read<BranchProvider>().branches.isNotEmpty
            ? context.read<BranchProvider>().branches.first.id
            : returnable.sale.fulfillmentBranchId);

    if (branchId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a receiving branch for returned stock.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    try {
      final res = await context.read<SalesReturnProvider>().submitReturn(
        originalSaleId: returnable.sale.id,
        returnBranchId: branchId,
        returnDate: DateTime.now(),
        items: itemsToReturn,
        refundMode: _refundMode,
        notes: _notesController.text.trim().isNotEmpty
            ? _notesController.text.trim()
            : null,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: CurrencyText(
              'Sales return ${res.returnNumber ?? ''} recorded successfully! Total: ${Formatters.currency(res.totalReturnAmount)}',
            ),
            backgroundColor: AppColors.success,
          ),
        );
        context.read<SalesReturnProvider>().clearSelectedSale();
        context.read<SalesReturnProvider>().loadReturnsHistory();
        _tabController.animateTo(1);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Return failed: ${e.toString()}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final returnProvider = context.watch<SalesReturnProvider>();
    final branchProvider = context.watch<BranchProvider>();

    return ResponsiveScaffold(
      title: 'Return Goods',
      currentRoute: '/sales-returns',
      body: Column(
        children: [
          Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelPadding: const EdgeInsets.symmetric(horizontal: 20),
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.primary,
              indicatorWeight: 3,
              tabs: const [
                Tab(
                  icon: Icon(Icons.assignment_return_outlined, size: 20),
                  text: 'Process Return',
                ),
                Tab(
                  icon: Icon(Icons.history, size: 20),
                  text: 'Return History',
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // TAB 1: Process Return
                returnProvider.isLoadingReturnable
                    ? const LoadingIndicator(
                        message: 'Loading invoice items & returnable quantities...',
                      )
                    : returnProvider.currentReturnableSale != null
                        ? SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 20,
                            ),
                            child: Center(
                              child: Container(
                                constraints: const BoxConstraints(maxWidth: 920),
                                child: _buildInvoiceReturnView(
                                  returnProvider.currentReturnableSale!,
                                  branchProvider,
                                  returnProvider,
                                ),
                              ),
                            ),
                          )
                        : SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 20,
                            ),
                            child: Center(
                              child: Container(
                                constraints: const BoxConstraints(maxWidth: 920),
                                child: _buildSearchAndSelectSection(
                                  returnProvider,
                                  branchProvider,
                                ),
                              ),
                            ),
                          ),

                // TAB 2: Returns History
                returnProvider.isLoading
                    ? const LoadingIndicator(
                        message: 'Loading return history...',
                      )
                    : returnProvider.errorMessage != null
                        ? ErrorStateWidget(
                            message: returnProvider.errorMessage!,
                            onRetry: () =>
                                returnProvider.loadReturnsHistory(),
                          )
                        : returnProvider.returnsHistory.isEmpty
                            ? const EmptyStateWidget(
                                icon: Icons.assignment_return_outlined,
                                title: 'No Returns Recorded',
                                message:
                                    'Completed sales returns will appear here.',
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.all(20),
                                itemCount:
                                    returnProvider.returnsHistory.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, i) {
                                  final ret =
                                      returnProvider.returnsHistory[i];
                                  return _buildReturnHistoryCard(
                                    ret,
                                    branchProvider,
                                  );
                                },
                              ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndSelectSection(
    SalesReturnProvider returnProvider,
    BranchProvider branchProvider,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Search Header Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x06000000),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.search,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Select Invoice to Return Goods',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Search by invoice number, customer name, phone number, or date',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 16),

              // Search Inputs
              LayoutBuilder(
                builder: (context, constraints) {
                  final isNarrow = constraints.maxWidth < 640;

                  final searchTextField = TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText:
                          'Invoice #, Customer Name, or Phone...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                _onPerformSearch();
                              },
                            )
                          : null,
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onSubmitted: (_) => _onPerformSearch(),
                  );

                  final datePickerButton = OutlinedButton.icon(
                    onPressed: _pickFilterDate,
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text(
                      _filterDate == null
                          ? 'Filter by Date'
                          : Formatters.formatDate(_filterDate!),
                      style: TextStyle(
                        color: _filterDate == null
                            ? AppColors.textSecondary
                            : AppColors.primary,
                        fontWeight: _filterDate == null
                            ? FontWeight.normal
                            : FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 13,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      side: BorderSide(
                        color: _filterDate == null
                            ? AppColors.border
                            : AppColors.primary,
                      ),
                    ),
                  );

                  final clearDateButton = _filterDate != null
                      ? IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          tooltip: 'Clear Date Filter',
                          onPressed: () {
                            setState(() {
                              _filterDate = null;
                            });
                            _onPerformSearch();
                          },
                        )
                      : const SizedBox.shrink();

                  final searchActionButton = ElevatedButton.icon(
                    onPressed: _onPerformSearch,
                    icon: const Icon(Icons.search, size: 18),
                    label: const Text('Search'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 13,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  );

                  if (isNarrow) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        searchTextField,
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(child: datePickerButton),
                            if (_filterDate != null) clearDateButton,
                            const SizedBox(width: 8),
                            searchActionButton,
                          ],
                        ),
                      ],
                    );
                  }

                  return Row(
                    children: [
                      Expanded(flex: 3, child: searchTextField),
                      const SizedBox(width: 10),
                      datePickerButton,
                      if (_filterDate != null) clearDateButton,
                      const SizedBox(width: 10),
                      searchActionButton,
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Search Results Section Grouped by Date
        if (returnProvider.isSearching) ...[
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: LoadingIndicator(message: 'Searching matching invoices...'),
          ),
        ] else if (returnProvider.searchResults.isEmpty) ...[
          EmptyStateWidget(
            icon: Icons.receipt_long_outlined,
            title: 'No Invoices Found',
            message: _searchController.text.isNotEmpty || _filterDate != null
                ? 'No invoices matched your search criteria. Try a different query or date.'
                : 'No recent invoices available.',
            actionLabel: (_searchController.text.isNotEmpty || _filterDate != null)
                ? 'View Recent Invoices'
                : null,
            onAction: (_searchController.text.isNotEmpty || _filterDate != null)
                ? _onClearSearch
                : null,
          ),
        ] else ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Invoices (${returnProvider.searchResults.length} found):',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              if (_searchController.text.isNotEmpty || _filterDate != null)
                TextButton.icon(
                  onPressed: _onClearSearch,
                  icon: const Icon(Icons.clear_all, size: 16),
                  label: const Text('Clear Search Filter'),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Date Grouped Invoices List
          ..._buildGroupedInvoicesList(
            returnProvider.searchResults,
            branchProvider,
          ),
        ],
      ],
    );
  }

  List<Widget> _buildGroupedInvoicesList(
    List<SaleModel> sales,
    BranchProvider branchProvider,
  ) {
    final grouped = _groupSalesByDate(sales);
    final widgets = <Widget>[];

    grouped.forEach((dateString, daySales) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 8),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      dateString,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${daySales.length} ${daySales.length == 1 ? 'sale' : 'sales'}',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(child: Divider(height: 1)),
            ],
          ),
        ),
      );

      for (final sale in daySales) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _buildInvoiceSelectCard(sale, branchProvider),
          ),
        );
      }
    });

    return widgets;
  }

  Widget _buildInvoiceSelectCard(
    SaleModel sale,
    BranchProvider branchProvider,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x04000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 560;

          final invoiceInfo = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      sale.invoiceNumber,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      Formatters.formatDate(sale.saleDate),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Customer: ${sale.effectiveCustomerName} ${sale.customerPhone != null && sale.customerPhone!.isNotEmpty ? '(${sale.customerPhone})' : ''}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                'Branch: ${branchProvider.getBranchName(sale.sellingBranchId)} • ${sale.paymentType.toUpperCase()}',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textMuted,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          );

          final invoiceFinancialsAndAction = Column(
            crossAxisAlignment:
                isNarrow ? CrossAxisAlignment.start : CrossAxisAlignment.end,
            children: [
              CurrencyText(
                Formatters.currency(sale.totalAmount),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: () => _loadSale(sale.id),
                icon: const Icon(Icons.assignment_return, size: 15),
                label: const Text('Return Goods'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF97316),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ],
          );

          if (isNarrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                invoiceInfo,
                const SizedBox(height: 10),
                const Divider(height: 1),
                const SizedBox(height: 8),
                invoiceFinancialsAndAction,
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: invoiceInfo),
              const SizedBox(width: 14),
              invoiceFinancialsAndAction,
            ],
          );
        },
      ),
    );
  }

  Widget _buildInvoiceReturnView(
    ReturnableSaleModel returnable,
    BranchProvider branchProvider,
    SalesReturnProvider returnProvider,
  ) {
    final sale = returnable.sale;
    final totalReturnAmt = _calculateTotalReturnAmount(returnable);
    final selectedCount = _calculateSelectedItemsCount(returnable);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Back / Change Invoice Button
        Row(
          children: [
            OutlinedButton.icon(
              onPressed: () {
                returnProvider.clearSelectedSale();
                returnProvider.loadRecentSales();
              },
              icon: const Icon(Icons.arrow_back, size: 16),
              label: const Text('Change / Search Another Invoice'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                side: const BorderSide(color: AppColors.border),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // INVOICE CARD HEADER
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x06000000),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'SALES RETURN INVOICE',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: Color(0xFFF97316),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          sale.invoiceNumber,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${Formatters.formatDate(sale.saleDate)} • Branch: ${branchProvider.getBranchName(sale.sellingBranchId)}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      sale.paymentType.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 14),

              // Customer & Financial Badges
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.person_outline,
                          size: 15,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            sale.effectiveCustomerName,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: CurrencyText(
                      'Total: ${Formatters.currency(returnable.currentInvoiceTotal)}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.successLight,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: CurrencyText(
                      'Paid: ${Formatters.currency(returnable.totalPaid)}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.success,
                      ),
                    ),
                  ),
                  if (returnable.currentOutstanding > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warningLight,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: CurrencyText(
                        'Due: ${Formatters.currency(returnable.currentOutstanding)}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.warning,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // INVOICE GOODS ITEMS (TABLE STYLE)
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x06000000),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Invoice Goods',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '${returnable.items.length} ${returnable.items.length == 1 ? 'item' : 'items'}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 14),

              if (returnable.items.isEmpty ||
                  returnable.items.every(
                    (it) => it.remainingReturnableQuantity <= 0,
                  ))
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'All goods from this invoice have already been returned.',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: returnable.items.length,
                  separatorBuilder: (_, __) => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Divider(height: 1),
                  ),
                  itemBuilder: (context, i) {
                    final item = returnable.items[i];
                    return _buildCleanInvoiceItemRow(item);
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // SETTLEMENT & RECEIVING BRANCH SECTION
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x06000000),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Return Settlement',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),

              LayoutBuilder(
                builder: (context, constraints) {
                  final isNarrow = constraints.maxWidth < 600;

                  final branchDropdown = DropdownButtonFormField<String>(
                    value: branchProvider.branches.any(
                            (b) => b.id == _selectedReturnBranchId)
                        ? _selectedReturnBranchId
                        : (branchProvider.branches.isNotEmpty
                            ? branchProvider.branches.first.id
                            : null),
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Receiving Stock Branch *',
                      helperText: 'Inventory stock is increased at this branch',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: branchProvider.branches.map((b) {
                      return DropdownMenuItem(
                        value: b.id,
                        child: Text(
                          '${b.code} (${b.name})',
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedReturnBranchId = val);
                      }
                    },
                  );

                  final refundModeDropdown = DropdownButtonFormField<String>(
                    value: ['credit_adjustment', 'cash', 'upi'].contains(_refundMode)
                        ? _refundMode
                        : 'credit_adjustment',
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Adjustment / Refund Mode *',
                      helperText:
                          'Credit Khata or payout cash/UPI refund to customer',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'credit_adjustment',
                        child: Text(
                          'Credit Customer Account (Khata Balance)',
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'cash',
                        child: Text(
                          'Cash Refund (Paid to Customer)',
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'upi',
                        child: Text(
                          'UPI Refund (Paid to Customer)',
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _refundMode = val);
                      }
                    },
                  );

                  if (isNarrow) {
                    return Column(
                      children: [
                        branchDropdown,
                        const SizedBox(height: 14),
                        refundModeDropdown,
                      ],
                    );
                  }

                  return Row(
                    children: [
                      Expanded(child: branchDropdown),
                      const SizedBox(width: 14),
                      Expanded(child: refundModeDropdown),
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Return Reason / Notes (Optional)',
                  hintText: 'e.g. Returned unused stock',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 18),
              const Divider(height: 1),
              const SizedBox(height: 18),

              // Total Summary Banner
              LayoutBuilder(
                builder: (context, bannerConstraints) {
                  final isNarrowBanner = bannerConstraints.maxWidth < 420;
                  final summaryText = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Return Amount ($selectedCount ${selectedCount == 1 ? 'item' : 'items'}):',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (_refundMode != 'none') ...[
                        const SizedBox(height: 2),
                        Text(
                          'Refund Mode: ${_refundMode.toUpperCase()}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  );

                  final summaryAmount = CurrencyText(
                    Formatters.currency(totalReturnAmt),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFF97316),
                    ),
                  );

                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFFF97316).withValues(alpha: 0.35),
                      ),
                    ),
                    child: isNarrowBanner
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              summaryText,
                              const SizedBox(height: 8),
                              summaryAmount,
                            ],
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(child: summaryText),
                              const SizedBox(width: 12),
                              summaryAmount,
                            ],
                          ),
                  );
                },
              ),
              const SizedBox(height: 18),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: returnProvider.isSubmitting || selectedCount == 0
                      ? null
                      : () => _submitReturn(returnable),
                  icon: returnProvider.isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_circle_outline, size: 18),
                  label: Text(
                    returnProvider.isSubmitting
                        ? 'Processing Return...'
                        : selectedCount == 0
                            ? 'Select return quantity above'
                            : 'Confirm Return (${Formatters.currency(totalReturnAmt)})',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF97316),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey.shade300,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Clean invoice item row (Product | Sold Qty | Rate | Return Stepper | Return Value)
  Widget _buildCleanInvoiceItemRow(ReturnableItemModel item) {
    final maxReturnable = item.remainingReturnableQuantity;
    final currentQty = _returnQuantities[item.saleItemId] ?? 0.0;
    final calculatedReturnAmount = currentQty * item.sellingPrice;
    final isFullyReturned = maxReturnable <= 0;
    final isSelected = currentQty > 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 600;

        if (isWide) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // 1. Product Name & Unit
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.productName,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: isFullyReturned
                                ? AppColors.textMuted
                                : AppColors.textPrimary,
                          ),
                        ),
                        if (item.productCode.isNotEmpty)
                          Text(
                            item.productCode,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),

                  // 2. Purchased Qty (Fixed)
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          Formatters.quantityWithUnit(item.soldQuantity, item.unit),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        if (item.alreadyReturnedQuantity > 0)
                          Text(
                            '(${Formatters.number(item.alreadyReturnedQuantity)} ret)',
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),

                  // 3. Price / Rate
                  Expanded(
                    flex: 2,
                    child: CurrencyText(
                      Formatters.currency(item.sellingPrice),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // 4. Return Quantity Option (+ / - Stepper)
                  if (isFullyReturned)
                    const Expanded(
                      flex: 3,
                      child: Text(
                        'Fully returned',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else
                    Expanded(
                      flex: 3,
                      child: _buildCompactStepper(item, maxReturnable, currentQty),
                    ),
                  const SizedBox(width: 8),

                  // 5. Calculated Return Price
                  SizedBox(
                    width: 90,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: CurrencyText(
                        Formatters.currency(calculatedReturnAmount),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: isSelected
                              ? const Color(0xFFF97316)
                              : AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (isSelected) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: SizedBox(
                    height: 34,
                    child: TextFormField(
                      initialValue:
                          _returnReasons[item.saleItemId] ?? 'Customer return',
                      decoration: const InputDecoration(
                        hintText: 'Reason for return (Optional)...',
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        border: OutlineInputBorder(),
                      ),
                      style: const TextStyle(fontSize: 12),
                      onChanged: (val) =>
                          _returnReasons[item.saleItemId] = val,
                    ),
                  ),
                ),
              ],
            ],
          );
        }

        // Mobile Layout (< 600px)
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    item.productName,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: isFullyReturned
                          ? AppColors.textMuted
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CurrencyText(
                  '${Formatters.currency(item.sellingPrice)}/${item.unit}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Purchased: ${Formatters.quantityWithUnit(item.soldQuantity, item.unit)}${item.alreadyReturnedQuantity > 0 ? ' • Returned earlier: ${Formatters.number(item.alreadyReturnedQuantity)}' : ''} • Max: ${Formatters.number(maxReturnable)}',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 8),

            if (isFullyReturned)
              const Text(
                'Fully returned',
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.error,
                  fontWeight: FontWeight.w600,
                ),
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildCompactStepper(item, maxReturnable, currentQty),
                  CurrencyText(
                    Formatters.currency(calculatedReturnAmount),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: isSelected
                          ? const Color(0xFFF97316)
                          : AppColors.textMuted,
                    ),
                  ),
                ],
              ),

            if (isSelected) ...[
              const SizedBox(height: 8),
              SizedBox(
                height: 32,
                child: TextFormField(
                  initialValue:
                      _returnReasons[item.saleItemId] ?? 'Customer return',
                  decoration: const InputDecoration(
                    hintText: 'Reason for return (Optional)...',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    border: OutlineInputBorder(),
                  ),
                  style: const TextStyle(fontSize: 11.5),
                  onChanged: (val) => _returnReasons[item.saleItemId] = val,
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildCompactStepper(
    ReturnableItemModel item,
    double maxReturnable,
    double currentQty,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: currentQty > 0 ? () => _setQuantity(item, currentQty - 1) : null,
          borderRadius: BorderRadius.circular(4),
          child: Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: currentQty > 0
                  ? AppColors.primary
                  : AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Icon(
              Icons.remove,
              size: 16,
              color: currentQty > 0 ? Colors.white : AppColors.textMuted,
            ),
          ),
        ),
        Container(
          width: 44,
          height: 26,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          child: TextFormField(
            controller: _quantityControllers[item.saleItemId],
            textAlign: TextAlign.center,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            decoration: const InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: 4, horizontal: 2),
              border: OutlineInputBorder(),
            ),
            onChanged: (val) {
              final parsed = double.tryParse(val.trim());
              if (parsed != null) {
                final clamped = parsed.clamp(0.0, maxReturnable);
                setState(() {
                  _returnQuantities[item.saleItemId] = clamped;
                });
              }
            },
          ),
        ),
        InkWell(
          onTap: currentQty < maxReturnable
              ? () => _setQuantity(item, currentQty + 1)
              : null,
          borderRadius: BorderRadius.circular(4),
          child: Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: currentQty < maxReturnable
                  ? AppColors.primary
                  : AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Icon(
              Icons.add,
              size: 16,
              color: currentQty < maxReturnable
                  ? Colors.white
                  : AppColors.textMuted,
            ),
          ),
        ),
        const SizedBox(width: 6),
        InkWell(
          onTap: () => _setQuantity(item, maxReturnable),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(3),
            ),
            child: const Text(
              'Max',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReturnHistoryCard(
    SalesReturnModel ret,
    BranchProvider branchProvider,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 600;

        final details = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF97316).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.assignment_return,
                color: Color(0xFFF97316),
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Customer Name
                  Text(
                    ret.effectiveCustomerName,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),

                  // 2. Invoice Number & Return Date
                  Text(
                    'Invoice: ${ret.effectiveInvoiceNumber} • ${Formatters.formatDate(ret.returnDate)}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),

                  // 3. Return ID & Branch Badge
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          ret.returnNumber ?? 'Sales Return',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      Text(
                        'Branch: ${branchProvider.getBranchName(ret.returnBranchId)}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),

                  if (ret.notes != null && ret.notes!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Note: ${ret.notes}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                        fontStyle: FontStyle.italic,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ],
        );

        Widget refundBadge() {
          final mode = ret.refundMode.toLowerCase();
          if (mode == 'credit_adjustment') {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                'Credited to Khata',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            );
          } else if (mode == 'cash') {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(4),
              ),
              child: CurrencyText(
                'Cash Refund: ${Formatters.currency(ret.refundAmount > 0 ? ret.refundAmount : ret.totalReturnAmount)}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.danger,
                ),
              ),
            );
          } else if (mode == 'upi') {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(4),
              ),
              child: CurrencyText(
                'UPI Refund: ${Formatters.currency(ret.refundAmount > 0 ? ret.refundAmount : ret.totalReturnAmount)}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.danger,
                ),
              ),
            );
          } else if (ret.refundAmount > 0) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(4),
              ),
              child: CurrencyText(
                'Refund: ${Formatters.currency(ret.refundAmount)}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.danger,
                ),
              ),
            );
          }
          return const SizedBox.shrink();
        }

        final totals = Column(
          crossAxisAlignment:
              isNarrow ? CrossAxisAlignment.start : CrossAxisAlignment.end,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Return: ',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                CurrencyText(
                  Formatters.currency(ret.totalReturnAmount),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFF97316),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            refundBadge(),
          ],
        );

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x04000000),
                blurRadius: 6,
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: isNarrow
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    details,
                    const SizedBox(height: 10),
                    const Divider(height: 1),
                    const SizedBox(height: 8),
                    Align(alignment: Alignment.centerRight, child: totals),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: details),
                    const SizedBox(width: 12),
                    totals,
                  ],
                ),
        );
      },
    );
  }
}
