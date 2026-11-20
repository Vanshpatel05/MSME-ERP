import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/stock_transfer_model.dart';
import '../../providers/branch_provider.dart';
import '../../providers/operations_provider.dart';
import '../../providers/product_provider.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/responsive_scaffold.dart';
import '../../widgets/responsive_field_row.dart';

class StockTransfersScreen extends StatefulWidget {
  const StockTransfersScreen({super.key});

  @override
  State<StockTransfersScreen> createState() => _StockTransfersScreenState();
}

class _StockTransfersScreenState extends State<StockTransfersScreen> {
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
    final ops = context.read<OperationsProvider>();
    ops.loadStockTransfers(
      branchId: branchId != null && branchId != 'all' ? branchId : null,
    );
    context.read<ProductProvider>().loadProducts();
  }

  void _showNewTransferDialog() {
    final formKey = GlobalKey<FormState>();
    final branches = context.read<BranchProvider>().branches;
    final products = context.read<ProductProvider>().products;

    if (branches.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('At least 2 branches are required for stock transfer.'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    String sourceBranchId = branches[0].id;
    String destBranchId = branches[1].id;
    String? selectedProductId = products.isNotEmpty ? products.first.id : null;
    final qtyController = TextEditingController(text: '10');
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.sync_alt, color: AppColors.primary),
                SizedBox(width: 8),
                Flexible(child: Text('New Stock Transfer')),
              ],
            ),
            content: SizedBox(
              width: 500,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ResponsiveFieldRow(
                            breakpoint: 480,
                            fields: [
                              DropdownButtonFormField<String>(
                                value: sourceBranchId,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'From Branch (Source) *',
                                ),
                                items: branches
                                    .map(
                                      (b) => DropdownMenuItem(
                                        value: b.id,
                                        child: Text(b.code),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    setDialogState(() {
                                      sourceBranchId = v;
                                      if (sourceBranchId == destBranchId) {
                                        destBranchId = branches
                                            .firstWhere((b) => b.id != v)
                                            .id;
                                      }
                                    });
                                  }
                                },
                              ),
                              DropdownButtonFormField<String>(
                                value: destBranchId,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'To Branch (Destination) *',
                                ),
                                items: branches
                                    .map(
                                      (b) => DropdownMenuItem(
                                        value: b.id,
                                        child: Text(b.code),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    setDialogState(() => destBranchId = v);
                                  }
                                },
                                validator: (v) => v == sourceBranchId
                                    ? 'Destination must differ'
                                    : null,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<String>(
                            value: selectedProductId,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Product to Transfer *',
                            ),
                            items: products
                                .map(
                                  (p) => DropdownMenuItem(
                                    value: p.id,
                                    child: Text(
                                      '${p.name} (${p.productCode})',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) =>
                                setDialogState(() => selectedProductId = v),
                            validator: (v) => v == null ? 'Select product' : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: qtyController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Quantity to Transfer *',
                              prefixIcon: Icon(Icons.numbers),
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Enter quantity';
                              }
                              final val = double.tryParse(v.trim());
                              if (val == null || val <= 0) {
                                return 'Must be greater than 0';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: const Color(0xFFFDE68A)),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.info_outline,
                                  size: 16,
                                  color: Color(0xFFB45309),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'This transfer creates a PENDING record. Source stock is reserved immediately. Destination branch must ACCEPT to complete the transfer and increase their stock.',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF92400E),
                                    ),
                                  ),
                                ),
                              ],
                            ),
),
                        ],
                      ),
                    ),
                  ),
                ),
              actions: [
              TextButton(
                onPressed: isSaving
                    ? null
                    : () => Navigator.of(dialogCtx).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton.icon(
                onPressed: isSaving
                    ? null
                    : () async {
                        if (formKey.currentState?.validate() ?? false) {
                          setDialogState(() => isSaving = true);
                          try {
                            final items = [
                              {
                                'productId': selectedProductId,
                                'quantity': double.parse(
                                  qtyController.text.trim(),
                                ),
                              },
                            ];
                            await context
                                .read<OperationsProvider>()
                                .createStockTransfer(
                                  sourceBranchId: sourceBranchId,
                                  destinationBranchId: destBranchId,
                                  transferDate: DateTime.now(),
                                  items: items,
                                );
                            if (mounted) {
                              Navigator.of(dialogCtx).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Stock transfer recorded successfully',
                                  ),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            }
                          } catch (e) {
                            setDialogState(() => isSaving = false);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Error: $e'),
                                  backgroundColor: AppColors.danger,
                                ),
                              );
                            }
                          }
                        }
                      },
                icon: isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check),
                label: Text(isSaving ? 'Transferring...' : 'Transfer Stock'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ops = context.watch<OperationsProvider>();
    final rawTransfers = ops.stockTransfers;
    final transfers = _searchQuery.isEmpty
        ? rawTransfers
        : rawTransfers
              .where(
                (t) =>
                    t.transferNumber.toLowerCase().contains(_searchQuery) ||
                    (t.sourceBranch?.code.toLowerCase().contains(
                          _searchQuery,
                        ) ??
                        false) ||
                    (t.destinationBranch?.code.toLowerCase().contains(
                          _searchQuery,
                        ) ??
                        false),
              )
              .toList();

    return ResponsiveScaffold(
      title: 'Stock Transfer',
      currentRoute: '/stock-transfers',
      floatingActionButton: FloatingActionButton(
        heroTag: 'newStockTransferFAB',
        onPressed: _showNewTransferDialog,
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        tooltip: 'New Transfer',
        child: const Icon(Icons.add, size: 28),
      ),
      body: Builder(
        builder: (context) {
          if (ops.isLoading && transfers.isEmpty) {
            return const LoadingIndicator(
              message: 'Loading stock transfers...',
            );
          }

          if (ops.errorMessage != null) {
            return ErrorStateWidget(
              message: ops.errorMessage!,
              onRetry: _loadData,
            );
          }

          if (transfers.isEmpty) {
            return EmptyStateWidget(
              icon: Icons.sync_alt_outlined,
              title: 'No Stock Transfers',
              subtitle:
                  'No stock transfer records found between Highway and Ganj Bazaar branches.',
              actionLabel: 'New Transfer',
              onAction: _showNewTransferDialog,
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
                    hintText: 'Search transfers by number or branch...',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async => _loadData(),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: transfers.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final st = transfers[index];
                      return _buildTransferCard(st);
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

  Widget _buildTransferCard(StockTransferModel st) {
    final branchProvider = context.read<BranchProvider>();
    final currentBranchId = branchProvider.selectedBranchId;
    final isDestination = currentBranchId != null && st.isDestinationBranch(currentBranchId);
    final canAccept = isDestination && st.isPending;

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
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  st.transferNumber,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.primary,
                  ),
                ),
                _buildStatusBadge(st.status),
                Text(
                  Formatters.formatDateTime(st.transferDate),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
            const Divider(height: 18),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _branchTag(st.sourceBranch?.code ?? 'Source', isSource: true),
                const Icon(
                  Icons.arrow_forward,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                _branchTag(
                  st.destinationBranch?.code ?? 'Destination',
                  isSource: false,
                ),
              ],
            ),
            if (st.items != null && st.items!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Column(
                  children: st.items!.map((item) {
                    final qtyText = '${item.quantity} ${item.product?.unit ?? 'Nos'}';
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              item.product?.name ?? 'Transfer Item',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Flexible(
                            child: Text(
                              qtyText,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.right,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
            if (canAccept) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _acceptTransfer(st),
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: const Text('Accept Transfer'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bg;
    Color fg;
    String label;
    switch (status.toLowerCase()) {
      case 'completed':
        bg = const Color(0xFFDCFCE7);
        fg = const Color(0xFF15803D);
        label = 'COMPLETED';
        break;
      case 'cancelled':
        bg = const Color(0xFFFEF2F2);
        fg = const Color(0xFFDC2626);
        label = 'CANCELLED';
        break;
      case 'pending':
      default:
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFB45309);
        label = 'PENDING';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: fg,
        ),
      ),
    );
  }

  Future<void> _acceptTransfer(StockTransferModel st) async {
    final ops = context.read<OperationsProvider>();
    try {
      await ops.acceptStockTransfer(st.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Stock transfer accepted successfully. Destination stock updated.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  Widget _branchTag(String code, {required bool isSource}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isSource ? const Color(0xFFF1F5F9) : const Color(0xFFEDE9FE),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isSource ? Icons.outbox : Icons.move_to_inbox,
            size: 14,
            color: isSource ? AppColors.textSecondary : const Color(0xFF6D28D9),
          ),
          const SizedBox(width: 6),
          Text(
            code,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: isSource ? AppColors.textPrimary : const Color(0xFF6D28D9),
            ),
          ),
        ],
      ),
    );
  }
}
