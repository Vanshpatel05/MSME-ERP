import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/sale_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/branch_provider.dart';
import '../../repositories/sale_repository.dart';
import '../../providers/sale_provider.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/responsive_scaffold.dart';
import '../../widgets/currency_text.dart';

class SaleDetailScreen extends StatefulWidget {
  final String saleId;

  const SaleDetailScreen({super.key, required this.saleId});

  @override
  State<SaleDetailScreen> createState() => _SaleDetailScreenState();
}

class _SaleDetailScreenState extends State<SaleDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSale();
    });
  }

  void _loadSale() {
    context.read<SaleProvider>().loadSaleDetail(widget.saleId);
  }

  void _showReceivePaymentDialog(SaleModel sale) {
    final outstanding = sale.outstandingAmount ?? sale.totalAmount;
    final amountCtrl = TextEditingController(
      text: outstanding.toStringAsFixed(2),
    );
    final refCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String mode = 'cash';
    final branchProvider = context.read<BranchProvider>();
    String branchId = branchProvider.branches.isNotEmpty
        ? branchProvider.branches.first.id
        : sale.sellingBranchId;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDlgState) {
            return AlertDialog(
              title: Text('Receive Payment for ${sale.invoiceNumber}'),
              content: SizedBox(
                width: 380,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.primaryDark.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Outstanding Amount:',
                              style: TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                            Text(
                              '₹ ${outstanding.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: amountCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Payment Amount (₹) *',
                          prefixText: '₹ ',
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
                          DropdownMenuItem(value: 'upi', child: Text('UPI')),
                          DropdownMenuItem(
                            value: 'bank',
                            child: Text('Bank Transfer'),
                          ),
                          DropdownMenuItem(value: 'other', child: Text('Other')),
                        ],
                        onChanged: (val) {
                          if (val != null) setDlgState(() => mode = val);
                        },
                      ),
                      if (mode == 'upi') ...[
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: refCtrl,
                          decoration: const InputDecoration(
                            labelText: 'UPI Reference / UTR Number',
                            hintText: 'e.g. 3124xxxxxxxx',
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: notesCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Payment Note / Remark (Optional)',
                          hintText: 'Optional remark',
                        ),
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
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final amount =
                        double.tryParse(amountCtrl.text.trim()) ?? 0.0;
                    if (amount <= 0) return;
                    Navigator.pop(ctx);
                    try {
                      await context.read<SaleProvider>().receivePayment(
                        saleId: sale.id,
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
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Payment recorded successfully!'),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      }
                    } catch (e) {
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
                  child: const Text('Record Payment'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final saleProvider = context.watch<SaleProvider>();
    final branchProvider = context.watch<BranchProvider>();
    final sale = saleProvider.selectedSale;

    return ResponsiveScaffold(
      title: 'Invoice Details',
      currentRoute: '/sales',
      actions: [
        IconButton(
          tooltip: 'Refresh',
          icon: const Icon(Icons.refresh),
          onPressed: _loadSale,
        ),
      ],
      body: saleProvider.isDetailLoading
          ? const LoadingIndicator(message: 'Loading invoice...')
          : saleProvider.errorMessage != null
          ? ErrorStateWidget(
              message: saleProvider.errorMessage!,
              onRetry: _loadSale,
            )
          : sale == null
          ? const Center(child: Text('Sale not found.'))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top bar navigation & action buttons
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 10,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () => context.go('/sales'),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sale.invoiceNumber,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'Sale Date: ${Formatters.formatDateTime(sale.saleDate)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      if ((sale.outstandingAmount ?? 0.0) > 0)
                        ElevatedButton.icon(
                          onPressed: () => _showReceivePaymentDialog(sale),
                          icon: const Icon(Icons.payments, size: 16),
                          label: const Text('Receive Payment'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                          ),
                        ),
                      OutlinedButton.icon(
                        onPressed: () => context.push('/sales-returns?saleId=${sale.id}'),
                        icon: const Icon(Icons.assignment_return, size: 16),
                        label: const Text('Return Goods'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => context.go('/sales/edit/${sale.id}'),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('Edit Invoice'),
                      ),
                      if (context.watch<AuthProvider>().user?.role.toLowerCase() == 'admin') ...[
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (c) => AlertDialog(
                                title: const Text('Delete Sale (Admin)'),
                                content: Text('Are you sure you want to delete invoice ${sale.invoiceNumber}? This action cannot be undone.'),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white),
                                    onPressed: () => Navigator.pop(c, true),
                                    child: const Text('Delete Sale'),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true) {
                              try {
                                await context.read<SaleRepository>().deleteSale(sale.id);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Sale deleted successfully'), backgroundColor: AppColors.success),
                                  );
                                  context.go('/sales');
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Delete failed: $e'), backgroundColor: AppColors.danger),
                                  );
                                }
                              }
                            }
                          },
                          icon: const Icon(Icons.delete_outline, size: 16, color: AppColors.danger),
                          label: const Text('Delete Sale', style: TextStyle(color: AppColors.danger)),
                          style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.danger)),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Printable Invoice Card
                  Center(
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 860),
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x08000000),
                            blurRadius: 16,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Invoice Business Header
                          _buildInvoiceHeader(sale),
                          const Divider(height: 36),

                          // Invoice Metadata & Customer Info
                          _buildCustomerAndMetaRow(sale, branchProvider),
                          if (sale.deliveryAddress != null &&
                              sale.deliveryAddress!.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            _buildDeliveryAddress(sale.deliveryAddress!),
                          ],
                          const SizedBox(height: 28),

                          // Line Items Table
                          _buildItemsTable(sale),
                          const Divider(height: 36),

                          // Financial Breakdown & Outstanding
                          _buildFinancialSummary(sale),
                          const SizedBox(height: 28),

                          // Payments Received History
                          _buildPaymentsHistory(sale),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildInvoiceHeader(SaleModel sale) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'DIPIKA CEMENT DEPO',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                  color: AppColors.primaryDark,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'TAX INVOICE',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              sale.paymentType.toUpperCase(),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            _buildPaymentStatusChip(sale.paymentStatus),
          ],
        ),
      ],
    );
  }

  Widget _buildCustomerAndMetaRow(
    SaleModel sale,
    BranchProvider branchProvider,
  ) {
    final sellingBranch = branchProvider.getBranchName(sale.sellingBranchId);
    final fulfillmentBranch =
        branchProvider.getBranchName(sale.fulfillmentBranchId);
    final isCrossBranch = sale.sellingBranchId != sale.fulfillmentBranchId;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Billed To
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'BILLED TO:',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 4),
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: InkWell(
                  onTap: sale.customerId != null
                      ? () => context.go('/customer-ledger?customer=${sale.customerId}')
                      : null,
                  borderRadius: BorderRadius.circular(4),
                  child: Text(
                    sale.effectiveCustomerName,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: sale.customerId != null
                          ? AppColors.primary
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
              if (sale.customerPhone != null &&
                  sale.customerPhone!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  'Phone: ${sale.customerPhone!}',
                  style: const TextStyle(fontSize: 12.5),
                ),
              ],
              if (sale.site != null) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Site: ${sale.site!.siteName} (${sale.site!.siteAddress})',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        // Branch info (shown once; fulfilled-by only when cross-branch)
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Selling Branch: $sellingBranch',
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              if (isCrossBranch) ...[
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const Icon(
                      Icons.local_shipping_outlined,
                      size: 14,
                      color: AppColors.info,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Fulfilled by: $fulfillmentBranch',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.info,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDeliveryAddress(String address) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.location_on_outlined,
            size: 16,
            color: AppColors.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'DELIVERY ADDRESS',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  address,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemsTable(SaleModel sale) {
    final items = sale.items ?? [];

    if (items.isEmpty) {
      return const Center(child: Text('No line items recorded.'));
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: width >= 560 ? 560.0 : width,
            ),
            child: Table(
              border: TableBorder(
                horizontalInside: BorderSide(
                  color: AppColors.border.withValues(alpha: 0.6),
                ),
              ),
              columnWidths: const {
                0: FlexColumnWidth(4),
                1: FlexColumnWidth(3.5),
                2: FlexColumnWidth(2.5),
                3: FlexColumnWidth(3.5),
              },
              children: [
            const TableRow(
              decoration: BoxDecoration(color: Color(0xFFF8FAFC)),
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                  child: Text(
                    'ITEM & CODE',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                  child: Text(
                    'RATE',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textMuted,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                  child: Text(
                    'QTY',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textMuted,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                  child: Text(
                    'TOTAL',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textMuted,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
            ...items.map((item) {
              final pName = item.product?.name ?? 'Sale Item';
              final pCode = item.product?.productCode ?? '';

              return TableRow(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pName,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (pCode.isNotEmpty)
                          Text(
                            pCode,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 8,
                    ),
                    child: CurrencyText(
                      Formatters.currency(item.sellingPrice),
                      style: const TextStyle(fontSize: 13),
                      textAlign: TextAlign.right,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 8,
                    ),
                    child: Text(
                      Formatters.quantityWithUnit(item.quantity, item.unit),
                      style: const TextStyle(fontSize: 13),
                      textAlign: TextAlign.right,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 8,
                    ),
                    child: CurrencyText(
                      Formatters.currency(item.lineTotal),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  },
);
}

  Widget _buildFinancialSummary(SaleModel sale) {
    final paid = sale.paidAmount ?? (sale.isPaid ? sale.totalAmount : 0.0);
    final outstanding = sale.outstandingAmount ?? (sale.totalAmount - paid);

    return LayoutBuilder(
      builder: (context, constraints) {
        return Align(
          alignment: Alignment.centerRight,
          child: SizedBox(
            width: constraints.maxWidth < 340 ? constraints.maxWidth : 340,
            child: Column(
              children: [
                _buildCalcLine('Subtotal', Formatters.currency(sale.subtotal)),
                _buildCalcLine(
                  'Discount',
                  '- ${Formatters.currency(sale.discount)}',
                ),
                _buildCalcLine(
                  'Taxable Amount',
                  Formatters.currency(sale.taxableAmount),
                ),
                _buildCalcLine('CGST', Formatters.currency(sale.cgstAmount)),
                _buildCalcLine('SGST', Formatters.currency(sale.sgstAmount)),
                _buildCalcLine('IGST', Formatters.currency(sale.igstAmount)),
                _buildCalcLine(
                  'Delivery Charges',
                  Formatters.currency(sale.deliveryCharges),
                ),
                const Divider(height: 16),
                _buildCalcLine(
                  'Total Amount',
                  Formatters.currency(sale.totalAmount),
                  isBold: true,
                  fontSize: 16,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 6),
                _buildCalcLine(
                  'Amount Paid',
                  Formatters.currency(paid),
                  color: AppColors.success,
                ),
                _buildCalcLine(
                  'Balance Due / Outstanding',
                  Formatters.currency(outstanding),
                  isBold: true,
                  color: outstanding > 0 ? AppColors.error : AppColors.success,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCalcLine(
    String label,
    String value, {
    bool isBold = false,
    double fontSize = 13,
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
                color: color ?? AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentsHistory(SaleModel sale) {
    final payments = sale.payments ?? [];
    if (payments.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Payments Received History',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: payments.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final p = payments[i];
              return Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle,
                      size: 16,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            Formatters.formatDateTime(p.paymentDate),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Mode: ${p.paymentMode.toUpperCase()}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    CurrencyText(
                      Formatters.currency(p.amount),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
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
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: fg),
      ),
    );
  }
}
