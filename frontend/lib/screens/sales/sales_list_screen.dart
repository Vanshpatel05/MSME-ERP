import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/sale_model.dart';
import '../../providers/branch_provider.dart';
import '../../providers/sale_provider.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/responsive_scaffold.dart';
import '../../widgets/currency_text.dart';

class SalesListScreen extends StatefulWidget {
  const SalesListScreen({super.key});

  @override
  State<SalesListScreen> createState() => _SalesListScreenState();
}

class _SalesListScreenState extends State<SalesListScreen> {
  DateTime? _selectedDate;
  late final SaleProvider _saleProvider;
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _saleProvider = context.read<SaleProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _saleProvider.setDateFilter(null);
      _loadSales();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _loadSales() {
    final branchId = context.read<BranchProvider>().selectedBranchId;
    context.read<SaleProvider>().loadSales(branchId: branchId);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );

    if (picked != null) {
      setState(() => _selectedDate = picked);
      context.read<SaleProvider>().setDateFilter(picked);
    }
  }

  void _clearDateFilter() {
    setState(() => _selectedDate = null);
    context.read<SaleProvider>().setDateFilter(null);
  }

  void _clearAllFilters() {
    setState(() {
      _selectedDate = null;
      _searchController.clear();
    });
    _saleProvider.setSearchQuery('');
    _saleProvider.setPaymentStatusFilter(null);
    _saleProvider.setPaymentTypeFilter(null);
    _saleProvider.setDateFilter(null);
  }

  bool _hasActiveFilters(SaleProvider provider) =>
      _selectedDate != null ||
      _searchController.text.isNotEmpty ||
      (provider.paymentStatusFilter != null &&
          provider.paymentStatusFilter!.isNotEmpty) ||
      (provider.paymentTypeFilter != null &&
          provider.paymentTypeFilter!.isNotEmpty);

  bool _isSameDay(DateTime a, DateTime b) {
    final la = a.toLocal();
    final lb = b.toLocal();
    return la.year == lb.year && la.month == lb.month && la.day == lb.day;
  }

  @override
  Widget build(BuildContext context) {
    final saleProvider = context.watch<SaleProvider>();
    final branchProvider = context.watch<BranchProvider>();
    final sales = saleProvider.sales;

    return ResponsiveScaffold(
      title: 'Sales & Invoices',
      currentRoute: '/sales',
      floatingActionButton: FloatingActionButton(
        heroTag: 'createSaleFAB',
        onPressed: () => context.go('/sales/create'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add, size: 28),
      ),
      body: Column(
        children: [
          // Filter Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: saleProvider.setSearchQuery,
                        decoration: const InputDecoration(
                          hintText:
                              'Search by Invoice #, Customer Name, or Phone...',
                          prefixIcon: Icon(
                            Icons.search,
                            size: 20,
                            color: AppColors.textMuted,
                          ),
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    IconButton(
                      tooltip: 'Refresh',
                      icon: const Icon(Icons.refresh, size: 20),
                      onPressed: _loadSales,
                    ),
                    IconButton(
                      tooltip: 'Filter by date',
                      icon: Icon(
                        _selectedDate == null
                            ? Icons.calendar_month_outlined
                            : Icons.calendar_month,
                        size: 20,
                        color: _selectedDate == null
                            ? AppColors.textMuted
                            : AppColors.primary,
                      ),
                      onPressed: _pickDate,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      const Text(
                        'Status: ',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      _buildFilterChip(
                        'All',
                        null,
                        saleProvider.sales.length,
                        saleProvider.setPaymentStatusFilter,
                        saleProvider,
                      ),
                      _buildFilterChip(
                        'Paid',
                        'paid',
                        null,
                        saleProvider.setPaymentStatusFilter,
                        saleProvider,
                      ),
                      _buildFilterChip(
                        'Partial',
                        'partial',
                        null,
                        saleProvider.setPaymentStatusFilter,
                        saleProvider,
                      ),
                      _buildFilterChip(
                        'Pending',
                        'pending',
                        null,
                        saleProvider.setPaymentStatusFilter,
                        saleProvider,
                      ),
                      const SizedBox(width: 16),
                      const Text(
                        'Type: ',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      _buildTypeChip('All', null, saleProvider),
                      _buildTypeChip('Cash', 'cash', saleProvider),
                      _buildTypeChip('Credit', 'credit', saleProvider),
                      _buildTypeChip('COD', 'cod', saleProvider),
                      if (_selectedDate != null) ...[
                        const SizedBox(width: 10),
                        _buildDateFilterChip(),
                      ],
                      if (_hasActiveFilters(saleProvider)) ...[
                        const SizedBox(width: 10),
                        _buildClearFilterChip(),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Content
          Expanded(
            child: saleProvider.isLoading
                ? const LoadingIndicator(message: 'Loading sales...')
                : saleProvider.errorMessage != null
                ? ErrorStateWidget(
                    message: saleProvider.errorMessage!,
                    onRetry: _loadSales,
                  )
                : sales.isEmpty
                ? RefreshIndicator(
                    onRefresh: () async => _loadSales(),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: 400,
                          child: EmptyStateWidget(
                            icon: Icons.receipt_long_outlined,
                            title: 'No sales found',
                            message:
                                'No sales match your current search or branch filter.',
                            actionLabel: 'Create First Sale',
                            onAction: () => context.go('/sales/create'),
                          ),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () async => _loadSales(),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(24),
                      children: _buildGroupedByDate(sales, branchProvider),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(
    String label,
    String? value,
    int? count,
    void Function(String?) onSelected,
    SaleProvider provider,
  ) {
    final current = provider.paymentStatusFilter;
    final isSelected = value == null
        ? (current == null || current.isEmpty)
        : current == value;

    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) => onSelected(value),
        selectedColor: AppColors.primary.withValues(alpha: 0.12),
        checkmarkColor: AppColors.primary,
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: isSelected ? AppColors.primary : AppColors.textSecondary,
        ),
      ),
    );
  }

  Widget _buildTypeChip(String label, String? value, SaleProvider provider) {
    final current = provider.paymentTypeFilter;
    final isSelected = value == null
        ? (current == null || current.isEmpty)
        : current == value;

    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) => provider.setPaymentTypeFilter(value),
        selectedColor: AppColors.primary.withValues(alpha: 0.12),
        checkmarkColor: AppColors.primary,
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: isSelected ? AppColors.primary : AppColors.textSecondary,
        ),
      ),
    );
  }

  Widget _buildDateFilterChip() {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.calendar_month,
              size: 13,
              color: AppColors.primary,
            ),
            const SizedBox(width: 4),
            Text(
              Formatters.formatDate(_selectedDate!),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 4),
            InkWell(
              onTap: _clearDateFilter,
              borderRadius: BorderRadius.circular(10),
              child: const Padding(
                padding: EdgeInsets.all(2),
                child: Icon(Icons.close, size: 14, color: AppColors.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClearFilterChip() {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ActionChip(
        label: const Text(
          'Clear filters',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.error,
          ),
        ),
        avatar: const Icon(Icons.clear_all, size: 14, color: AppColors.error),
        onPressed: _clearAllFilters,
      ),
    );
  }

  List<Widget> _buildGroupedByDate(
    List<SaleModel> sales,
    BranchProvider branchProvider,
  ) {
    final widgets = <Widget>[];
    DateTime? lastDate;

    for (final sale in sales) {
      if (lastDate == null || !_isSameDay(sale.saleDate, lastDate)) {
        if (lastDate != null) widgets.add(const SizedBox(height: 20));
        widgets.add(_buildDateHeader(sale.saleDate));
        widgets.add(const SizedBox(height: 10));
        lastDate = sale.saleDate;
      } else {
        widgets.add(const SizedBox(height: 12));
      }
      widgets.add(_buildSaleCard(sale, branchProvider));
    }

    return widgets;
  }

  Widget _buildDateHeader(DateTime date) {
    return Row(
      children: [
        const Icon(
          Icons.calendar_today,
          size: 13,
          color: AppColors.textMuted,
        ),
        const SizedBox(width: 6),
        Text(
          Formatters.formatDate(date),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildSaleCard(SaleModel sale, BranchProvider branchProvider) {
    final fulfillmentBranchName = branchProvider.getBranchName(
      sale.fulfillmentBranchId,
    );
    final isCrossBranch = sale.sellingBranchId != sale.fulfillmentBranchId;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () => context.go('/sales/${sale.id}'),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.receipt_long,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sale.effectiveCustomerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (sale.customerPhone != null &&
                            sale.customerPhone!.isNotEmpty)
                          Text(
                            sale.customerPhone!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      CurrencyText(
                        Formatters.currency(sale.totalAmount),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      _buildPaymentStatusChip(sale.paymentStatus),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 10),
              // Date, branches, payment type and invoice # at the bottom
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 14,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    Formatters.formatDate(sale.saleDate),
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                  if (isCrossBranch) ...[
                    const SizedBox(width: 8),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.infoLight,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.local_shipping_outlined,
                              size: 12,
                              color: AppColors.info,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                'Fulfilled by: $fulfillmentBranchName',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.info,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  _buildPaymentTypeChip(sale.paymentType),
                  const SizedBox(width: 10),
                  Text(
                    sale.invoiceNumber,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentTypeChip(String type) {
    Color color;
    switch (type.toLowerCase()) {
      case 'credit':
        color = Colors.purple;
        break;
      case 'cod':
        color = Colors.orange;
        break;
      default:
        color = Colors.blue;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        type.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  Widget _buildPaymentStatusChip(String status) {
    Color bg;
    Color fg;
    switch (status.toLowerCase()) {
      case 'paid':
        bg = AppColors.successLight;
        fg = AppColors.success;
        break;
      case 'partial':
        bg = AppColors.warningLight;
        fg = AppColors.warning;
        break;
      default:
        bg = AppColors.errorLight;
        fg = AppColors.error;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
