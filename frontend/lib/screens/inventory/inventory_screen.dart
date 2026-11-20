import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/inventory_model.dart';
import '../../providers/branch_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/responsive_scaffold.dart';
import '../../widgets/responsive_field_row.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _loadData() {
    final branchId = context.read<BranchProvider>().selectedBranchId;
    context.read<InventoryProvider>().loadInventory(
      branchId: branchId != null && branchId != 'all' ? branchId : null,
    );
  }

  void _showTransactionHistoryDialog(InventoryModel item) {
    context.read<InventoryProvider>().loadTransactions(
      branchId: item.branchId,
      productId: item.productId,
    );

    showDialog(
      context: context,
      builder: (ctx) => Consumer<InventoryProvider>(
        builder: (context, provider, _) {
          return AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.history, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.product?.name ?? 'Product Stock Audit',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Audit Trail • ${item.branch?.code ?? 'Branch'}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 580,
              height: 400,
              child: Builder(
                builder: (_) {
                  if (provider.isLoadingTransactions) {
                    return const LoadingIndicator(
                      message: 'Loading transaction ledger...',
                    );
                  }

                  final transactions = provider.transactions;
                  if (transactions.isEmpty) {
                    return const Center(
                      child: Text(
                        'No recorded inventory movement logs for this item.',
                      ),
                    );
                  }

                  return ListView.separated(
                    itemCount: transactions.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, idx) {
                      final tx = transactions[idx];
                      final isPositive = tx.quantityChange > 0;
                      return ListTile(
                        dense: true,
                        title: Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              tx.transactionType.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: isPositive
                                    ? AppColors.success
                                    : AppColors.danger,
                              ),
                            ),
                            Text(
                              Formatters.formatDateTime(tx.createdAt),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        subtitle: Text(
                          'Before: ${tx.previousQuantity} | After: ${tx.newQuantity} | Ref: ${tx.referenceId ?? '-'}',
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: Text(
                          '${isPositive ? '+' : ''}${tx.quantityChange}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: isPositive
                                ? AppColors.success
                                : AppColors.danger,
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final inventoryProvider = context.watch<InventoryProvider>();
    final branchProvider = context.watch<BranchProvider>();
    final items = inventoryProvider.items;

    return ResponsiveScaffold(
      title: 'Branch Inventory & Stock',
      currentRoute: '/inventory',
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Refresh Inventory',
          onPressed: _loadData,
        ),
      ],
      body: Column(
        children: [
          // Filter & Search Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ResponsiveFieldRow(
                  breakpoint: 560,
                  fields: [
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText:
                            'Search stock by product name, code or category...',
                        prefixIcon: const Icon(
                          Icons.search,
                          size: 20,
                          color: AppColors.textMuted,
                        ),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  inventoryProvider.setSearchQuery('');
                                },
                              )
                            : null,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 16,
                        ),
                        isDense: true,
                      ),
                      onChanged: (val) => inventoryProvider.setSearchQuery(val),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        branchProvider.isAllBranches
                            ? 'All Branches (${items.length} Items)'
                            : '${branchProvider.selectedBranch?.code} (${items.length} Items)',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Status Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _statusChip(
                        label: 'All Stock',
                        filterKey: 'all',
                        currentFilter: inventoryProvider.stockStatusFilter,
                        onSelected: () =>
                            inventoryProvider.setStockStatusFilter('all'),
                      ),
                      const SizedBox(width: 8),
                      _statusChip(
                        label: 'Available (> 0)',
                        filterKey: 'available',
                        currentFilter: inventoryProvider.stockStatusFilter,
                        onSelected: () =>
                            inventoryProvider.setStockStatusFilter('available'),
                      ),
                      const SizedBox(width: 8),
                      _statusChip(
                        label: 'Low Stock (0 - 5)',
                        filterKey: 'low',
                        currentFilter: inventoryProvider.stockStatusFilter,
                        onSelected: () =>
                            inventoryProvider.setStockStatusFilter('low'),
                      ),
                      const SizedBox(width: 8),
                      _statusChip(
                        label: 'Negative Stock (< 0)',
                        filterKey: 'negative',
                        currentFilter: inventoryProvider.stockStatusFilter,
                        badgeColor: AppColors.danger,
                        onSelected: () =>
                            inventoryProvider.setStockStatusFilter('negative'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Inventory Table / List
          Expanded(
            child: Builder(
              builder: (context) {
                if (inventoryProvider.isLoading) {
                  return const LoadingIndicator(
                    message: 'Loading branch inventory...',
                  );
                }

                if (inventoryProvider.errorMessage != null) {
                  return ErrorStateWidget(
                    message: inventoryProvider.errorMessage!,
                    onRetry: _loadData,
                  );
                }

                if (items.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: () async => _loadData(),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: 400,
                          child: EmptyStateWidget(
                            icon: Icons.warehouse_outlined,
                            title: 'No Stock Records Found',
                            subtitle: inventoryProvider.searchQuery.isNotEmpty
                                ? 'No inventory items match your search query.'
                                : 'No stock records for the selected branch filter.',
                            actionLabel: 'Refresh',
                            onAction: _loadData,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 1024;

                    if (!isWide) {
                      return RefreshIndicator(
                        onRefresh: () async => _loadData(),
                        child: ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          itemCount: items.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final item = items[index];
                            final qty = item.availableQuantity;
                            return Card(
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                                side: const BorderSide(color: AppColors.border),
                              ),
                                child: ListTile(
                                  title: Text(
                                    item.product?.name ?? 'Product Item',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${item.product?.productCode ?? '-'} • Branch: ${item.branch?.code ?? '-'}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    _stockBadge(
                                      qty,
                                      item.product?.unit ?? 'Nos',
                                    ),
                                  ],
                                ),
                                trailing: IconButton(
                                  icon: const Icon(Icons.history, size: 20),
                                  onPressed: () =>
                                      _showTransactionHistoryDialog(item),
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    }

                    // Desktop Table
                    return RefreshIndicator(
                      onRefresh: () async => _loadData(),
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(20),
                        child: Card(
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: const BorderSide(color: AppColors.border),
                          ),
                          child: SizedBox(
                            width: double.infinity,
                            child: DataTable(
                              headingRowColor: WidgetStateProperty.all(
                                const Color(0xFFF8FAFC),
                              ),
                              columns: const [
                                DataColumn(
                                  label: Text(
                                    'CODE',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                DataColumn(
                                  label: Text(
                                    'PRODUCT NAME',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                DataColumn(
                                  label: Text(
                                    'CATEGORY',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                DataColumn(
                                  label: Text(
                                    'BRANCH',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                DataColumn(
                                  label: Text(
                                    'AVAILABLE STOCK',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  numeric: true,
                                ),
                                DataColumn(
                                  label: Text(
                                    'STATUS',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                DataColumn(
                                  label: Text(
                                    'AUDIT',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                              rows: items.map((item) {
                                final qty = item.availableQuantity;
                                final unit = item.product?.unit ?? 'Nos';

                                return DataRow(
                                  cells: [
                                    DataCell(
                                      Text(
                                        item.product?.productCode ?? '-',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                      DataCell(
                                        Text(
                                          item.product?.name ?? 'Product Item',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    DataCell(
                                      Text(
                                        item.product?.stockGroup ?? 'General',
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                    DataCell(_branchBadge(item.branch?.code)),
                                    DataCell(
                                      // CRITICAL: Accurate stock display preserving negative numbers!
                                      Text(
                                        '${Formatters.number(qty)} $unit',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                          color: qty < 0
                                              ? AppColors.danger
                                              : (qty <= 5
                                                    ? const Color(0xFFD97706)
                                                    : AppColors.success),
                                        ),
                                      ),
                                    ),
                                    DataCell(_stockStatusLabel(qty)),
                                    DataCell(
                                      IconButton(
                                        icon: const Icon(
                                          Icons.history,
                                          size: 18,
                                          color: AppColors.primary,
                                        ),
                                        tooltip: 'View Stock Ledger & Audit',
                                        onPressed: () =>
                                            _showTransactionHistoryDialog(item),
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusChip({
    required String label,
    required String filterKey,
    required String currentFilter,
    required VoidCallback onSelected,
    Color? badgeColor,
  }) {
    final isSelected = currentFilter == filterKey;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: badgeColor ?? AppColors.primary,
      backgroundColor: const Color(0xFFF1F5F9),
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : AppColors.textPrimary,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        fontSize: 12,
      ),
      onSelected: (_) => onSelected(),
    );
  }

  Widget _branchBadge(String? code) {
    Color bg = const Color(0xFFF1F5F9);
    Color fg = const Color(0xFF475569);

    if (code?.contains('01') == true) {
      bg = AppColors.dcd01Badge.withValues(alpha: 0.15);
      fg = AppColors.dcd01Badge;
    } else if (code?.contains('02') == true) {
      bg = AppColors.dcd02Badge.withValues(alpha: 0.15);
      fg = AppColors.dcd02Badge;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        code ?? 'General',
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _stockStatusLabel(double qty) {
    if (qty < 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Text(
          'Negative Stock',
          style: TextStyle(
            color: AppColors.danger,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    } else if (qty == 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Text(
          'Out of Stock',
          style: TextStyle(
            color: Color(0xFF64748B),
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    } else if (qty <= 5) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF3C7),
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Text(
          'Low Stock',
          style: TextStyle(
            color: Color(0xFFB45309),
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFDCFCE7),
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Text(
          'In Stock',
          style: TextStyle(
            color: Color(0xFF15803D),
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }
  }

  Widget _stockBadge(double qty, String unit) {
    Color col = qty < 0
        ? AppColors.danger
        : (qty <= 5 ? const Color(0xFFB45309) : AppColors.success);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: col.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '${Formatters.number(qty)} $unit',
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: col),
      ),
    );
  }
}
