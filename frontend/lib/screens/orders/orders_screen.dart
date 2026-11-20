import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/order_model.dart';
import '../../models/sale_model.dart';
import '../../providers/branch_provider.dart';
import '../../providers/operations_provider.dart';
import '../../providers/sale_provider.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/responsive_scaffold.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _statusFilter = 'all';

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
    context.read<OperationsProvider>().loadOrders(
      branchId: branchId != null && branchId != 'all' ? branchId : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ops = context.watch<OperationsProvider>();
    final branchProvider = context.watch<BranchProvider>();
    final rawOrders = ops.orders;

    final query = _searchController.text.trim().toLowerCase();
    final orders = rawOrders.where((o) {
      final matchesQuery =
          query.isEmpty ||
          o.orderNumber.toLowerCase().contains(query) ||
          (o.customer?.name.toLowerCase().contains(query) ?? false) ||
          o.deliveryAddress.toLowerCase().contains(query);

      final matchesStatus =
          _statusFilter == 'all' ||
          o.deliveryStatus.toLowerCase() == _statusFilter.toLowerCase();

      return matchesQuery && matchesStatus;
    }).toList();

    return ResponsiveScaffold(
      title: 'Orders & Deliveries',
      currentRoute: '/orders',
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Refresh Orders',
          onPressed: _loadData,
        ),
      ],
      body: Column(
        children: [
          // Filter Toolbar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final searchField = TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText:
                        'Search orders by order #, customer, or address...',
                    prefixIcon: const Icon(
                      Icons.search,
                      size: 20,
                      color: AppColors.textMuted,
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              setState(() {
                                _searchController.clear();
                              });
                            },
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 16,
                    ),
                    isDense: true,
                  ),
                  onChanged: (_) => setState(() {}),
                );
                final filters = Wrap(
                  spacing: 8,
                  children: [
                    _filterChip(
                      label: 'All (${rawOrders.length})',
                      isSelected: _statusFilter == 'all',
                      onSelected: () => setState(() => _statusFilter = 'all'),
                    ),
                    _filterChip(
                      label: 'Pending',
                      isSelected: _statusFilter.toLowerCase() == 'pending',
                      onSelected: () =>
                          setState(() => _statusFilter = 'pending'),
                    ),
                    _filterChip(
                      label: 'Dispatched',
                      isSelected: _statusFilter.toLowerCase() == 'dispatched',
                      onSelected: () =>
                          setState(() => _statusFilter = 'dispatched'),
                    ),
                    _filterChip(
                      label: 'Delivered',
                      isSelected: _statusFilter.toLowerCase() == 'delivered',
                      onSelected: () =>
                          setState(() => _statusFilter = 'delivered'),
                    ),
                  ],
                );

                if (constraints.maxWidth < 820) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      searchField,
                      const SizedBox(height: 10),
                      filters,
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: searchField),
                    const SizedBox(width: 14),
                    filters,
                  ],
                );
              },
            ),
          ),

          // Main Orders List
          Expanded(
            child: Builder(
              builder: (context) {
                if (ops.isLoading) {
                  return const LoadingIndicator(
                    message: 'Loading orders & delivery status...',
                  );
                }

                if (ops.errorMessage != null) {
                  return ErrorStateWidget(
                    message: ops.errorMessage!,
                    onRetry: _loadData,
                  );
                }

                if (orders.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: () async => _loadData(),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: 400,
                          child: EmptyStateWidget(
                            icon: Icons.local_shipping_outlined,
                            title: 'No Orders Found',
                            subtitle: query.isNotEmpty
                                ? 'No orders match your search criteria.'
                                : 'No orders linked to sales in ${branchProvider.selectedBranchName}.',
                            actionLabel: 'Refresh',
                            onAction: _loadData,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async => _loadData(),
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    itemCount: orders.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final order = orders[index];
                      return _buildOrderCard(order);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(OrderModel order) {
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
            // Party name is the main heading
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.customer?.name ?? 'Walk-in Customer',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          if (order.sale?.invoiceNumber != null &&
                              order.sale!.invoiceNumber.isNotEmpty)
                            'Inv ${order.sale!.invoiceNumber}',
                          order.orderNumber,
                          Formatters.formatDateTime(order.orderDate),
                        ].join('  •  '),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (order.customer?.phone != null &&
                          order.customer!.phone!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          order.customer!.phone!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                _statusBadge(order.deliveryStatus),
              ],
            ),
            const SizedBox(height: 12),

            // Delivery address & status details
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (order.deliveryAddress.isNotEmpty)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.local_shipping_outlined,
                        size: 16,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          order.deliveryAddress,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                if (order.isDelivered) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.check_circle,
                        color: Color(0xFF15803D),
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Delivered${order.actualDeliveryDate != null ? ' on ${Formatters.formatDateTime(order.actualDeliveryDate!)}' : ''}${order.notes != null && order.notes!.isNotEmpty ? ' • ${order.notes}' : ''}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF15803D),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ] else if (order.fulfillmentBranch != null &&
                    order.fulfillmentBranch!.id != order.sellingBranchId) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.store_outlined,
                        size: 14,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Fulfilled by ${order.fulfillmentBranch!.code}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),

                // Financial Overview & Actions
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (order.totalAmount > 0)
                              Text(
                                'Total: ${Formatters.currency(order.totalAmount)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            if (order.deliveryCharge > 0)
                              Text(
                                'Delivery Fee: ${Formatters.currency(order.deliveryCharge)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            if (order.outstandingAmount > 0.001)
                              Text(
                                'Due: ${Formatters.currency(order.outstandingAmount)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFDC2626),
                                ),
                              )
                            else if (order.isFullyPaid)
                              const Text(
                                '✓ Fully Settled',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF15803D),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _paymentStatusBadge(
                        order.effectivePaymentStatus,
                        order.outstandingAmount,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Action Buttons
                Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    if (!order.isDelivered)
                      ElevatedButton.icon(
                        onPressed: () => _showMarkDeliveredDialog(order),
                        icon: const Icon(Icons.local_shipping, size: 16),
                        label: const Text('Mark Delivered'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F766E),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                        ),
                      ),
                    if (!order.isFullyPaid)
                      ElevatedButton.icon(
                        onPressed: () => _showReceivePaymentDialog(order),
                        icon: const Icon(Icons.payments, size: 16),
                        label: const Text('Receive Payment'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF16A34A),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                        ),
                      ),
                    OutlinedButton.icon(
                      onPressed: () => context.go('/sales/${order.saleId}'),
                      icon: const Icon(Icons.receipt_long, size: 16),
                      label: const Text('View Invoice'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                      ),
                    ),
                  ],
                ),
            if (order.items.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ITEMS (${order.items.length})',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    ...order.items.map((item) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                item.product?.name ?? 'Product Item',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            Text(
                              'Qty: ${item.quantity}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _showReceivePaymentDialog(OrderModel order) async {
    SaleModel? targetSale = order.sale;

    if (targetSale == null) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );
      try {
        final saleProvider = context.read<SaleProvider>();
        await saleProvider.loadSaleDetail(order.saleId);
        targetSale = saleProvider.selectedSale;
      } catch (_) {
      } finally {
        if (mounted) Navigator.of(context, rootNavigator: true).pop();
      }
    }

    if (!mounted) return;

    final defaultAmount = targetSale != null
        ? (targetSale.outstandingAmount ?? targetSale.totalAmount)
        : (order.outstandingAmount > 0
            ? order.outstandingAmount
            : order.deliveryCharge);

    final amountCtrl = TextEditingController(
      text: defaultAmount > 0 ? defaultAmount.toStringAsFixed(2) : '',
    );
    final refCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String mode = 'cash';
    final branchProvider = context.read<BranchProvider>();
    String branchId = branchProvider.selectedBranchId != null &&
            branchProvider.selectedBranchId != 'all' &&
            branchProvider.selectedBranchId!.isNotEmpty
        ? branchProvider.selectedBranchId!
        : (branchProvider.branches.isNotEmpty
            ? branchProvider.branches.first.id
            : order.sellingBranchId);

    bool isSubmitting = false;

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDlgState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.payments,
                      color: Color(0xFF15803D),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Receive Payment',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'For ${order.orderNumber}${targetSale != null ? ' (${targetSale.invoiceNumber})' : ''}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (targetSale != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Total Sale',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  Text(
                                    Formatters.currency(targetSale.totalAmount),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Paid So Far',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  Text(
                                    Formatters.currency(
                                      targetSale.paidAmount ?? 0,
                                    ),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF15803D),
                                    ),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  const Text(
                                    'Outstanding Due',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  Text(
                                    Formatters.currency(
                                      targetSale.outstandingAmount ??
                                          targetSale.totalAmount,
                                    ),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFDC2626),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      TextFormField(
                        controller: amountCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Payment Amount (₹) *',
                          prefixText: '₹ ',
                          hintText: 'Enter amount to collect',
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        value: mode,
                        decoration: const InputDecoration(
                          labelText: 'Payment Mode *',
                        ),
                        items: const [
                          DropdownMenuItem(value: 'cash', child: Text('Cash')),
                          DropdownMenuItem(value: 'upi', child: Text('UPI / QR')),
                          DropdownMenuItem(
                            value: 'bank',
                            child: Text('Bank Transfer / NEFT'),
                          ),
                          DropdownMenuItem(
                            value: 'other',
                            child: Text('Cheque / Other'),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) setDlgState(() => mode = val);
                        },
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        value: branchId,
                        decoration: const InputDecoration(
                          labelText: 'Receiving Branch *',
                        ),
                        items: branchProvider.branches.map((b) {
                          return DropdownMenuItem(
                            value: b.id,
                            child: Text('${b.code} (${b.address ?? b.name})'),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) setDlgState(() => branchId = val);
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: refCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Reference Number / UPI Transaction ID',
                          hintText: 'Optional (e.g. UTR123456)',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: notesCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Payment Notes',
                          hintText: 'Optional notes (e.g. Received on delivery)',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                ElevatedButton.icon(
                  icon: isSubmitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check, size: 18),
                  label: Text(isSubmitting ? 'Recording...' : 'Record Payment'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          final amount =
                              double.tryParse(amountCtrl.text.trim()) ?? 0.0;
                          if (amount <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Please enter a valid amount greater than 0',
                                ),
                                backgroundColor: AppColors.error,
                              ),
                            );
                            return;
                          }

                          setDlgState(() => isSubmitting = true);
                          try {
                            await context.read<SaleProvider>().receivePayment(
                              saleId: order.saleId,
                              amount: amount,
                              paymentMode: mode,
                              paymentDate: DateTime.now(),
                              branchId: branchId,
                              referenceNumber: refCtrl.text.trim().isNotEmpty
                                  ? refCtrl.text.trim()
                                  : null,
                              notes: notesCtrl.text.trim().isNotEmpty
                                  ? notesCtrl.text.trim()
                                  : null,
                            );

                            if (ctx.mounted) Navigator.pop(ctx);

                            _loadData();

                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Payment of ₹${amount.toStringAsFixed(2)} recorded successfully!',
                                  ),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            }
                          } catch (e) {
                            setDlgState(() => isSubmitting = false);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(e.toString()),
                                  backgroundColor: AppColors.error,
                                ),
                              );
                            }
                          }
                        },
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showMarkDeliveredDialog(OrderModel order) async {
    final notesCtrl = TextEditingController(text: order.notes ?? '');
    DateTime deliveryDate = DateTime.now();
    bool alsoCollectPayment = !order.isFullyPaid;
    bool isSubmitting = false;

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDlgState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.local_shipping,
                      color: Color(0xFF15803D),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Mark Order as Delivered',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          order.orderNumber,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 400,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (order.customer != null) ...[
                              Text(
                                order.customer!.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                            ],
                            Text(
                              'Destination: ${order.deliveryAddress}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            if (order.items.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                '${order.items.length} items confirmed for delivery',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Actual Delivery Date & Time',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          Formatters.formatDateTime(deliveryDate),
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: OutlinedButton(
                          onPressed: () async {
                            final pickedDate = await showDatePicker(
                              context: context,
                              initialDate: deliveryDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2030),
                            );
                            if (pickedDate != null) {
                              setDlgState(() {
                                deliveryDate = DateTime(
                                  pickedDate.year,
                                  pickedDate.month,
                                  pickedDate.day,
                                  deliveryDate.hour,
                                  deliveryDate.minute,
                                );
                              });
                            }
                          },
                          child: const Text('Change Date'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: notesCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Delivery Remarks / Receiver Info',
                          hintText: 'e.g. Received by supervisor Ramesh at site',
                        ),
                      ),
                      if (!order.isFullyPaid) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFFDE68A)),
                          ),
                          child: CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: alsoCollectPayment,
                            title: const Text(
                              'Receive Payment Immediately',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF92400E),
                              ),
                            ),
                            subtitle: Text(
                              order.outstandingAmount > 0
                                  ? 'Due Balance: ${Formatters.currency(order.outstandingAmount)}'
                                  : 'Collect cash or UPI payment on delivery',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFFB45309),
                              ),
                            ),
                            activeColor: const Color(0xFFD97706),
                            onChanged: (val) {
                              setDlgState(
                                () => alsoCollectPayment = val ?? false,
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                ElevatedButton.icon(
                  icon: isSubmitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_circle, size: 18),
                  label: Text(
                    isSubmitting ? 'Updating...' : 'Confirm Delivery',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          setDlgState(() => isSubmitting = true);
                          try {
                            final updated = await context
                                .read<OperationsProvider>()
                                .markOrderDelivered(
                                  order.id,
                                  actualDeliveryDate: deliveryDate,
                                  notes: notesCtrl.text.trim().isNotEmpty
                                      ? notesCtrl.text.trim()
                                      : null,
                                );

                            if (ctx.mounted) Navigator.pop(ctx);

                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Order ${order.orderNumber} marked as delivered!',
                                  ),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            }

                            if (alsoCollectPayment && mounted) {
                              _showReceivePaymentDialog(updated);
                            }
                          } catch (e) {
                            setDlgState(() => isSubmitting = false);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(e.toString()),
                                  backgroundColor: AppColors.error,
                                ),
                              );
                            }
                          }
                        },
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _filterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onSelected,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: AppColors.primary,
      backgroundColor: const Color(0xFFF1F5F9),
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : AppColors.textPrimary,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        fontSize: 12,
      ),
      onSelected: (_) => onSelected(),
    );
  }

  Widget _statusBadge(String status) {
    Color bg = const Color(0xFFF1F5F9);
    Color fg = const Color(0xFF475569);

    switch (status.toLowerCase()) {
      case 'delivered':
        bg = const Color(0xFFDCFCE7);
        fg = const Color(0xFF15803D);
        break;
      case 'dispatched':
        bg = const Color(0xFFE0F2FE);
        fg = const Color(0xFF0369A1);
        break;
      case 'pending':
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFB45309);
        break;
      case 'cancelled':
        bg = const Color(0xFFFEE2E2);
        fg = const Color(0xFFDC2626);
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _paymentStatusBadge(String status, double due) {
    Color bg = const Color(0xFFF1F5F9);
    Color fg = const Color(0xFF475569);
    String label = status.toUpperCase();

    switch (status.toLowerCase()) {
      case 'paid':
        bg = const Color(0xFFDCFCE7);
        fg = const Color(0xFF15803D);
        label = 'PAID';
        break;
      case 'partial':
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFB45309);
        label = 'PARTIAL';
        break;
      case 'unpaid':
      case 'cod':
      case 'credit':
        bg = const Color(0xFFFEE2E2);
        fg = const Color(0xFFDC2626);
        label = status.toUpperCase();
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }
}
