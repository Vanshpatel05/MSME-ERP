import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/stock_receipt_model.dart';
import '../../providers/branch_provider.dart';
import '../../providers/operations_provider.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/responsive_scaffold.dart';

class StockReceiptsScreen extends StatefulWidget {
  const StockReceiptsScreen({super.key});

  @override
  State<StockReceiptsScreen> createState() => _StockReceiptsScreenState();
}

class _StockReceiptsScreenState extends State<StockReceiptsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _loadData() {
    final branchId = context.read<BranchProvider>().selectedBranchId;
    context.read<OperationsProvider>().loadStockReceipts(
      branchId: branchId != null && branchId != 'all' ? branchId : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ops = context.watch<OperationsProvider>();
    final rawReceipts = ops.stockReceipts;
    final receipts = _searchQuery.isEmpty
        ? rawReceipts
        : rawReceipts
              .where(
                (r) =>
                    (r.branch?.code.toLowerCase().contains(_searchQuery) ??
                        false) ||
                    (r.purchaseId?.toLowerCase().contains(_searchQuery) ??
                        false),
              )
              .toList();

    return ResponsiveScaffold(
      title: 'Stock Receipts Log',
      currentRoute: '/stock-receipts',
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Refresh Receipts',
          onPressed: _loadData,
        ),
      ],
      body: Builder(
        builder: (context) {
          if (ops.isLoading && receipts.isEmpty) {
            return const LoadingIndicator(message: 'Loading stock receipts...');
          }

          if (ops.errorMessage != null) {
            return ErrorStateWidget(
              message: ops.errorMessage!,
              onRetry: _loadData,
            );
          }

          if (receipts.isEmpty) {
            return EmptyStateWidget(
              icon: Icons.receipt_long_outlined,
              title: 'No Stock Receipts',
              subtitle:
                  'Stock receipts are automatically generated when inward purchases or stock adjustments occur.',
              actionLabel: 'Refresh',
              onAction: _loadData,
            );
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                child: TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(
                    hintText: 'Search receipts by branch or purchase ID...',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async => _loadData(),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: receipts.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final sr = receipts[index];
                      return _buildReceiptCard(sr);
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildReceiptCard(StockReceiptModel sr) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Icon(Icons.inventory, color: AppColors.primary, size: 20),
                Text(
                  'Receipt • ${Formatters.formatDateTime(sr.receiptDate)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Branch: ${sr.branch?.code ?? sr.branchId}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            if (sr.purchaseId != null) ...[
              const SizedBox(height: 6),
              Text(
                'Source Inward Purchase: ${sr.purchaseId}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            if (sr.items != null && sr.items!.isNotEmpty) ...[
              const Divider(height: 18),
              const Text(
                'RECEIVED ITEMS:',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              ...sr.items!.map((item) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.product?.name ?? 'Stock Item',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${item.quantity} ${item.product?.unit ?? 'Nos'}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}
