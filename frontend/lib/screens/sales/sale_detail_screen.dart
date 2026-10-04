import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/sale_model.dart';
import '../../models/sales_return_model.dart';
import '../../providers/branch_provider.dart';
import '../../providers/sale_provider.dart';
import '../../repositories/sales_return_repository.dart';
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

  void _showReturnGoodsDialog(SaleModel sale) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return _ReturnGoodsDialog(
          sale: sale,
          onSuccess: () {
            _loadSale();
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
                        onPressed: () => _showReturnGoodsDialog(sale),
                        icon: const Icon(Icons.assignment_return, size: 16),
                        label: const Text('Return Goods'),
                      ),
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
                          _buildInvoiceHeader(sale, branchProvider),
                          const Divider(height: 36),

                          // Invoice Metadata & Customer Info
                          _buildCustomerAndMetaRow(sale, branchProvider),
                          const SizedBox(height: 28),

                          // Line Items Table
                          _buildItemsTable(sale),
                          const Divider(height: 36),

                          // Financial Breakdown & Outstanding
                          _buildFinancialSummary(sale),
                          const SizedBox(height: 28),

                          // Payments Received History
                          _buildPaymentsHistory(sale),

                          if (sale.notes != null && sale.notes!.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceMuted,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.notes,
                                    size: 18,
                                    color: AppColors.textMuted,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Notes: ${sale.notes}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildInvoiceHeader(SaleModel sale, BranchProvider branchProvider) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Center(
            child: Text(
              'DCD',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'DIPIKA CEMENT DEPO',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Building Materials, Cement, Sand, Tiles & Chemicals',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              Text(
                'Selling Branch: ${branchProvider.getBranchName(sale.sellingBranchId)}',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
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
            const SizedBox(height: 6),
            Text(
              sale.invoiceNumber,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCustomerAndMetaRow(
    SaleModel sale,
    BranchProvider branchProvider,
  ) {
    final fulBranch = branchProvider.getBranchName(sale.fulfillmentBranchId);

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
              Text(
                sale.effectiveCustomerName,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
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
        // Fulfillment & Payment Info
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Payment Type: ${sale.paymentType.toUpperCase()}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.right,
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Text(
                    'Status: ',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                  _buildPaymentStatusChip(sale.paymentStatus),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Fulfillment Branch:\n$fulBranch',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.right,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildItemsTable(SaleModel sale) {
    final items = sale.items ?? [];

    if (items.isEmpty) {
      return const Center(child: Text('No line items recorded.'));
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 560),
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
              final pName = item.product?.name ?? 'Item ${item.productId}';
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
                if (sale.discount > 0)
                  _buildCalcLine(
                    'Discount',
                    '- ${Formatters.currency(sale.discount)}',
                  ),
                _buildCalcLine(
                  'Taxable Amount',
                  Formatters.currency(sale.taxableAmount),
                ),
                if (sale.cgstAmount > 0)
                  _buildCalcLine('CGST', Formatters.currency(sale.cgstAmount)),
                if (sale.sgstAmount > 0)
                  _buildCalcLine('SGST', Formatters.currency(sale.sgstAmount)),
                if (sale.igstAmount > 0)
                  _buildCalcLine('IGST', Formatters.currency(sale.igstAmount)),
                if (sale.deliveryCharges > 0)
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
                      child: Text(
                        '${Formatters.formatDateTime(p.paymentDate)} • Mode: ${p.paymentMode.toUpperCase()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5),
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

class _ReturnGoodsDialog extends StatefulWidget {
  final SaleModel sale;
  final VoidCallback onSuccess;

  const _ReturnGoodsDialog({
    required this.sale,
    required this.onSuccess,
  });

  @override
  State<_ReturnGoodsDialog> createState() => _ReturnGoodsDialogState();
}

class _ReturnGoodsDialogState extends State<_ReturnGoodsDialog> {
  bool _isLoading = true;
  String? _errorMessage;
  ReturnableSaleModel? _returnable;

  final Map<String, double> _returnQuantities = {};
  final Map<String, bool> _selectedItems = {};
  final Map<String, String> _returnReasons = {};

  late String _returnBranchId;
  String _refundMode = 'none';
  final TextEditingController _notesController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _returnBranchId = widget.sale.fulfillmentBranchId.isNotEmpty
        ? widget.sale.fulfillmentBranchId
        : widget.sale.sellingBranchId;
    _loadReturnableData();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadReturnableData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final repository = context.read<SalesReturnRepository>();
      final data = await repository.getReturnableSale(widget.sale.id);

      if (!mounted) return;

      for (final item in data.items) {
        _returnQuantities[item.saleItemId] = item.remainingReturnableQuantity;
        _selectedItems[item.saleItemId] = false;
        _returnReasons[item.saleItemId] = 'Customer return';
      }

      setState(() {
        _returnable = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  double get _totalReturnAmount {
    if (_returnable == null) return 0.0;
    double total = 0.0;
    for (final item in _returnable!.items) {
      if (_selectedItems[item.saleItemId] == true) {
        final qty = _returnQuantities[item.saleItemId] ?? 0.0;
        total += qty * item.sellingPrice;
      }
    }
    return total;
  }

  int get _selectedCount {
    return _selectedItems.values.where((v) => v).length;
  }

  Future<void> _submitReturn() async {
    final returnable = _returnable;
    if (returnable == null) return;

    final itemsToReturn = <Map<String, dynamic>>[];
    for (final item in returnable.items) {
      if (_selectedItems[item.saleItemId] == true) {
        final qty = _returnQuantities[item.saleItemId] ?? 0.0;
        if (qty <= 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Quantity for ${item.productName} must be greater than zero.',
              ),
              backgroundColor: AppColors.error,
            ),
          );
          return;
        }
        if (qty > item.remainingReturnableQuantity) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Quantity for ${item.productName} exceeds returnable limit of ${item.remainingReturnableQuantity}.',
              ),
              backgroundColor: AppColors.error,
            ),
          );
          return;
        }

        itemsToReturn.add({
          'originalSaleItemId': item.saleItemId,
          'quantity': qty,
          'returnReason': _returnReasons[item.saleItemId] ?? 'Customer return',
        });
      }
    }

    if (itemsToReturn.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one item to return.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final repository = context.read<SalesReturnRepository>();
      await repository.createSalesReturn(
        originalSaleId: widget.sale.id,
        returnBranchId: _returnBranchId,
        returnDate: DateTime.now(),
        items: itemsToReturn,
        refundMode: _refundMode,
        notes: _notesController.text.trim().isNotEmpty
            ? _notesController.text.trim()
            : null,
      );

      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onSuccess();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Sales return processed successfully! Stock and customer account updated.',
          ),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Return failed: ${e.toString()}'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final branchProvider = context.watch<BranchProvider>();
    final isRegisteredCustomer =
        widget.sale.customerId != null && widget.sale.customerId!.isNotEmpty;

    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.warning.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.assignment_return,
              color: AppColors.warning,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Return Goods — ${widget.sale.invoiceNumber}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Customer: ${widget.sale.effectiveCustomerName}',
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
        width: 540,
        child: _isLoading
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            : _errorMessage != null
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _errorMessage!,
                          style: const TextStyle(color: AppColors.error),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _loadReturnableData,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  )
                : _returnable == null ||
                        _returnable!.items.every(
                            (it) => it.remainingReturnableQuantity <= 0)
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 30),
                        child: Center(
                          child: Text(
                            'All items from this invoice have already been returned.',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      )
                    : SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Select items to return (returned at original sold price):',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            ..._returnable!.items
                                .where((it) =>
                                    it.remainingReturnableQuantity > 0)
                                .map((item) {
                              final isSelected =
                                  _selectedItems[item.saleItemId] ?? false;
                              final qty = _returnQuantities[item.saleItemId] ??
                                  item.remainingReturnableQuantity;
                              final lineTotal = qty * item.sellingPrice;

                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFFFFF7ED)
                                      : Colors.grey.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: isSelected
                                        ? const Color(0xFFF97316)
                                        : Colors.grey.shade300,
                                    width: isSelected ? 1.5 : 1,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Checkbox(
                                          value: isSelected,
                                          activeColor: const Color(0xFFF97316),
                                          onChanged: (val) {
                                            setState(() {
                                              _selectedItems[
                                                  item.saleItemId] =
                                                  val ?? false;
                                            });
                                          },
                                        ),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.productName,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 13,
                                                ),
                                              ),
                                              Text(
                                                'Sold at ₹${item.sellingPrice.toStringAsFixed(2)} / ${item.unit}  •  Sold: ${item.soldQuantity}  •  Returnable: ${item.remainingReturnableQuantity}',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.grey.shade700,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (isSelected) ...[
                                      const Divider(height: 12),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Row(
                                            children: [
                                              const Text(
                                                'Return Qty: ',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              IconButton(
                                                icon: const Icon(
                                                  Icons.remove_circle_outline,
                                                  size: 20,
                                                ),
                                                padding: EdgeInsets.zero,
                                                constraints:
                                                    const BoxConstraints(),
                                                onPressed: qty > 1
                                                    ? () {
                                                        setState(() {
                                                          _returnQuantities[
                                                                  item.saleItemId] =
                                                              qty - 1;
                                                        });
                                                      }
                                                    : null,
                                              ),
                                              Container(
                                                width: 56,
                                                margin:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                ),
                                                child: TextFormField(
                                                  initialValue: qty
                                                      .toStringAsFixed(qty
                                                                  .truncateToDouble() ==
                                                              qty
                                                          ? 0
                                                          : 2),
                                                  textAlign: TextAlign.center,
                                                  keyboardType:
                                                      const TextInputType
                                                          .numberWithOptions(
                                                    decimal: true,
                                                  ),
                                                  decoration:
                                                      const InputDecoration(
                                                    isDense: true,
                                                    contentPadding:
                                                        EdgeInsets.symmetric(
                                                      vertical: 6,
                                                      horizontal: 4,
                                                    ),
                                                  ),
                                                  onChanged: (val) {
                                                    final parsed =
                                                        double.tryParse(
                                                            val.trim());
                                                    if (parsed != null &&
                                                        parsed > 0 &&
                                                        parsed <=
                                                            item.remainingReturnableQuantity) {
                                                      setState(() {
                                                        _returnQuantities[
                                                                item.saleItemId] =
                                                            parsed;
                                                      });
                                                    }
                                                  },
                                                ),
                                              ),
                                              IconButton(
                                                icon: const Icon(
                                                  Icons.add_circle_outline,
                                                  size: 20,
                                                ),
                                                padding: EdgeInsets.zero,
                                                constraints:
                                                    const BoxConstraints(),
                                                onPressed: qty <
                                                        item.remainingReturnableQuantity
                                                    ? () {
                                                        setState(() {
                                                          _returnQuantities[
                                                                  item.saleItemId] =
                                                              (qty + 1).clamp(
                                                                  0,
                                                                  item.remainingReturnableQuantity);
                                                        });
                                                      }
                                                    : null,
                                              ),
                                              Text(
                                                ' ${item.unit}',
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.grey,
                                                ),
                                              ),
                                            ],
                                          ),
                                          Text(
                                            '₹ ${lineTotal.toStringAsFixed(2)}',
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFFF97316),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            }),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              value: branchProvider.branches.any(
                                      (b) => b.id == _returnBranchId)
                                  ? _returnBranchId
                                  : (branchProvider.branches.isNotEmpty
                                      ? branchProvider.branches.first.id
                                      : null),
                              decoration: const InputDecoration(
                                labelText: 'Receiving Stock Branch *',
                              ),
                              items: branchProvider.branches.map((b) {
                                return DropdownMenuItem(
                                  value: b.id,
                                  child: Text('${b.code} (${b.name})'),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _returnBranchId = val);
                                }
                              },
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              value: _refundMode,
                              decoration: const InputDecoration(
                                labelText: 'Refund / Adjustment Mode *',
                              ),
                              items: [
                                const DropdownMenuItem(
                                  value: 'none',
                                  child: Text(
                                    'No Immediate Refund (Adjust later)',
                                  ),
                                ),
                                if (isRegisteredCustomer)
                                  const DropdownMenuItem(
                                    value: 'credit_adjustment',
                                    child: Text(
                                      'Credit Customer Account (Balance Adjustment)',
                                    ),
                                  ),
                                const DropdownMenuItem(
                                  value: 'cash',
                                  child: Text('Cash Refund'),
                                ),
                                const DropdownMenuItem(
                                  value: 'upi',
                                  child: Text('UPI Refund'),
                                ),
                              ],
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _refundMode = val);
                                }
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _notesController,
                              decoration: const InputDecoration(
                                labelText: 'Return Reason / Notes (Optional)',
                                hintText: 'e.g. Customer returned unused goods',
                              ),
                            ),
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Total Return Amount ($_selectedCount selected):',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Text(
                                    '₹ ${_totalReturnAmount.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 16,
                                      color: Color(0xFFF97316),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed:
              _isSubmitting || _selectedCount == 0 ? null : _submitReturn,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFF97316),
          ),
          child: _isSubmitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(
                  'Confirm Return (₹ ${_totalReturnAmount.toStringAsFixed(2)})',
                ),
        ),
      ],
    );
  }
}
