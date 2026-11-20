import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/sale_model.dart';
import '../../providers/product_provider.dart';
import '../../repositories/sale_repository.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/responsive_scaffold.dart';
import '../../widgets/currency_text.dart';

class EditSaleScreen extends StatefulWidget {
  final String saleId;

  const EditSaleScreen({super.key, required this.saleId});

  @override
  State<EditSaleScreen> createState() => _EditSaleScreenState();
}

class _EditSaleScreenState extends State<EditSaleScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  SaleModel? _sale;

  String _selectedPaymentType = 'cash';
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _chargesController = TextEditingController();
  final TextEditingController _discountController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final List<Map<String, dynamic>> _editableItems = [];
  bool _isSaving = false;
  bool _enableRoundOff = true;
  bool _roundToNearestRupee = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSale();
      context.read<ProductProvider>().loadProducts();
    });
  }

  @override
  void dispose() {
    _addressController.dispose();
    _chargesController.dispose();
    _discountController.dispose();
    _notesController.dispose();
    for (final item in _editableItems) {
      (item['qtyController'] as TextEditingController?)?.dispose();
      (item['priceController'] as TextEditingController?)?.dispose();
      (item['gstController'] as TextEditingController?)?.dispose();
    }
    super.dispose();
  }

  Future<void> _loadSale() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final repo = context.read<SaleRepository>();
      final sale = await repo.getSaleById(widget.saleId);

      if (!mounted) return;

      _selectedPaymentType = sale.paymentType.toLowerCase();
      _addressController.text = sale.deliveryAddress ?? '';
      _chargesController.text = sale.deliveryCharges > 0
          ? (sale.deliveryCharges.truncateToDouble() == sale.deliveryCharges
              ? sale.deliveryCharges.toInt().toString()
              : sale.deliveryCharges.toString())
          : '';
      _discountController.text = sale.discount > 0
          ? (sale.discount.truncateToDouble() == sale.discount
              ? sale.discount.toInt().toString()
              : sale.discount.toString())
          : '';
      _notesController.text = sale.notes ?? '';

      if (sale.roundOff != 0) {
        _enableRoundOff = true;
      }

      double defaultGstRate = 0.0;
      if (sale.taxableAmount > 0 && sale.taxAmount > 0) {
        defaultGstRate = (sale.taxAmount / sale.taxableAmount) * 100;
      } else if (sale.subtotal > 0 && sale.taxAmount > 0) {
        defaultGstRate = (sale.taxAmount / sale.subtotal) * 100;
      }
      final defaultGstStr = defaultGstRate > 0
          ? (defaultGstRate == defaultGstRate.roundToDouble()
              ? defaultGstRate.toInt().toString()
              : defaultGstRate.toStringAsFixed(1))
          : '0';

      _editableItems.clear();
      for (final i in (sale.items ?? [])) {
        final qStr = i.quantity == i.quantity.roundToDouble()
            ? i.quantity.toInt().toString()
            : i.quantity.toString();
        final pStr = i.sellingPrice == i.sellingPrice.roundToDouble()
            ? i.sellingPrice.toInt().toString()
            : i.sellingPrice.toString();

        _editableItems.add({
          'productId': i.productId,
          'productName': i.product?.name ?? 'Product',
          'unit': i.unit,
          'qtyController': TextEditingController(text: qStr),
          'priceController': TextEditingController(text: pStr),
          'gstController': TextEditingController(text: defaultGstStr),
        });
      }

      setState(() {
        _sale = sale;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  void _showAddProductModal() {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Select Product from Catalogue'),
          content: SizedBox(
            width: 440,
            height: 400,
            child: Consumer<ProductProvider>(
              builder: (context, productProvider, _) {
                final products = productProvider.products;
                if (products.isEmpty) {
                  return const Center(
                    child: Text('No products available in catalogue.'),
                  );
                }
                return ListView.separated(
                  itemCount: products.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final p = products[i];
                    final pStr = p.sellingPrice == p.sellingPrice.roundToDouble()
                        ? p.sellingPrice.toInt().toString()
                        : p.sellingPrice.toString();

                    return ListTile(
                      title: Text(
                        p.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        'Code: ${p.productCode} • Price: ${Formatters.currency(p.sellingPrice)} / ${p.unit}',
                      ),
                      trailing: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () {
                          setState(() {
                            _editableItems.add({
                              'productId': p.id,
                              'productName': p.name,
                              'unit': p.unit,
                              'qtyController': TextEditingController(text: '1'),
                              'priceController':
                                  TextEditingController(text: pStr),
                              'gstController':
                                  TextEditingController(text: '0'),
                            });
                          });
                          Navigator.pop(ctx);
                        },
                        child: const Text('Add'),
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
    );
  }

  // ---------------------------------------------------------------------------
  // SALE SUMMARY CALCULATIONS
  // ---------------------------------------------------------------------------

  double get _subtotal {
    double total = 0.0;
    for (final item in _editableItems) {
      final qCtrl = item['qtyController'] as TextEditingController;
      final pCtrl = item['priceController'] as TextEditingController;
      final gCtrl = item['gstController'] as TextEditingController;
      final q = double.tryParse(qCtrl.text.trim()) ?? 0.0;
      final p = double.tryParse(pCtrl.text.trim()) ?? 0.0;
      final gst = double.tryParse(gCtrl.text.trim()) ?? 0.0;
      final rate = gst > 0 ? (p / (1 + (gst / 100))) : p;
      total += q * rate;
    }
    return total;
  }

  double get _discount {
    final value = double.tryParse(_discountController.text.trim()) ?? 0.0;
    if (value < 0) return 0.0;
    if (value > _subtotal) return _subtotal;
    return value;
  }

  double get _taxableAmount {
    final value = _subtotal - _discount;
    return value < 0 ? 0.0 : value;
  }

  double get _totalGst {
    if (_subtotal == 0) return 0.0;
    double total = 0.0;
    for (final item in _editableItems) {
      final qCtrl = item['qtyController'] as TextEditingController;
      final pCtrl = item['priceController'] as TextEditingController;
      final gCtrl = item['gstController'] as TextEditingController;
      final q = double.tryParse(qCtrl.text.trim()) ?? 0.0;
      final p = double.tryParse(pCtrl.text.trim()) ?? 0.0;
      final gst = double.tryParse(gCtrl.text.trim()) ?? 0.0;
      final rate = gst > 0 ? (p / (1 + (gst / 100))) : p;
      double itemTaxable = q * rate;
      if (_discount > 0 && _subtotal > 0) {
        final ratio = itemTaxable / _subtotal;
        itemTaxable -= (_discount * ratio);
      }
      total += itemTaxable * (gst / 100);
    }
    return total;
  }

  double get _cgstAmount => _totalGst / 2;
  double get _sgstAmount => _totalGst / 2;

  double get _deliveryCharges {
    final value = double.tryParse(_chargesController.text.trim()) ?? 0.0;
    return value < 0 ? 0.0 : value;
  }

  double get _rawGrandTotal => _taxableAmount + _totalGst + _deliveryCharges;

  double get _roundOff {
    if (!_enableRoundOff) return 0.0;
    final raw = _rawGrandTotal;
    if (_roundToNearestRupee) {
      final rounded = raw.roundToDouble();
      return double.parse((rounded - raw).toStringAsFixed(2));
    } else {
      final rounded = double.parse(raw.toStringAsFixed(2));
      return double.parse((rounded - raw).toStringAsFixed(3));
    }
  }

  double get _grandTotal {
    if (!_enableRoundOff) return _rawGrandTotal;
    final raw = _rawGrandTotal;
    if (_roundToNearestRupee) {
      return raw.roundToDouble();
    } else {
      return double.parse(raw.toStringAsFixed(2));
    }
  }

  Future<void> _submitUpdate() async {
    final sale = _sale;
    if (sale == null) return;

    if (_editableItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invoice must contain at least one item.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final subtotal = _subtotal;
    final discount = _discount;
    final taxableAmount = _taxableAmount;
    final taxAmount = _totalGst;
    final cgst = _cgstAmount;
    final sgst = _sgstAmount;
    final delivery = _deliveryCharges;
    final roundOff = _roundOff;
    final finalTotal = _grandTotal;

    if (finalTotal <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Payment amount must be greater than zero'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final itemsPayload = <Map<String, dynamic>>[];
    for (final item in _editableItems) {
      final q = double.tryParse(
            (item['qtyController'] as TextEditingController).text.trim(),
          ) ??
          1.0;
      final p = double.tryParse(
            (item['priceController'] as TextEditingController).text.trim(),
          ) ??
          0.0;
      final gst = double.tryParse(
            (item['gstController'] as TextEditingController).text.trim(),
          ) ??
          0.0;
      final rate = gst > 0 ? (p / (1 + (gst / 100))) : p;
      final lineTaxable = q * rate;

      itemsPayload.add({
        'productId': item['productId'],
        'productName': item['productName'],
        'quantity': q,
        'unit': item['unit'] ?? 'Nos',
        'sellingPrice': p,
        'lineTotal': lineTaxable,
        'taxRate': gst,
      });
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final saleData = <String, dynamic>{
        'sellingBranchId': sale.sellingBranchId,
        'fulfillmentBranchId': sale.fulfillmentBranchId,
        'saleDate': sale.saleDate.toIso8601String(),
        'paymentType': _selectedPaymentType,
        'paymentStatus':
            _selectedPaymentType == 'credit' ? 'pending' : 'paid',
        'customerName': sale.customerName,
        'customerPhone': sale.customerPhone,
        'customerId': sale.customerId,
        'subtotal': subtotal,
        'discount': discount,
        'taxableAmount': taxableAmount,
        'cgstAmount': cgst,
        'sgstAmount': sgst,
        'igstAmount': 0.0,
        'taxAmount': taxAmount,
        'deliveryCharges': delivery,
        'roundOff': roundOff,
        'totalAmount': finalTotal,
        'invoiceRequired': sale.invoiceRequired,
        'deliveryAddress': _addressController.text.trim().isNotEmpty
            ? _addressController.text.trim()
            : (sale.deliveryAddress ?? 'Store Pickup'),
        'notes': _notesController.text.trim().isNotEmpty
            ? _notesController.text.trim()
            : null,
      };

      final paymentData = _selectedPaymentType != 'credit'
          ? {
              'amount': finalTotal,
              'amountPaid': finalTotal,
              'paymentMode':
                  _selectedPaymentType == 'upi' ? 'upi' : 'cash',
              'paymentDate': sale.saleDate.toIso8601String(),
              'branchId': sale.sellingBranchId,
            }
          : null;

      final updatedSale = await context.read<SaleRepository>().updateSale(
            saleId: sale.id,
            saleData: saleData,
            items: itemsPayload,
            paymentData: paymentData,
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Invoice updated successfully! Inventory, orders, daily book, and ledger synchronized.',
          ),
          backgroundColor: AppColors.success,
        ),
      );
      final targetId = updatedSale.id.isNotEmpty ? updatedSale.id : sale.id;
      context.go('/sales/$targetId');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Update failed: ${e.toString()}'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const ResponsiveScaffold(
        title: 'Edit Invoice',
        currentRoute: '/sales',
        body: LoadingIndicator(message: 'Loading invoice for editing...'),
      );
    }

    if (_errorMessage != null || _sale == null) {
      return ResponsiveScaffold(
        title: 'Edit Invoice',
        currentRoute: '/sales',
        body: ErrorStateWidget(
          message: _errorMessage ?? 'Invoice not found',
          onRetry: _loadSale,
        ),
      );
    }

    return ResponsiveScaffold(
      title: 'Edit Invoice',
      currentRoute: '/sales',
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Back Button (Works reliably in GoRouter)
                OutlinedButton.icon(
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/sales/${widget.saleId}');
                    }
                  },
                  icon: const Icon(Icons.arrow_back, size: 16),
                  label: const Text('Back to Invoice Details'),
                ),
                const SizedBox(height: 16),

                // 1. ITEMS EDIT TABLE CARD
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
                            'Invoice Items',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: _showAddProductModal,
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('Add Product'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Divider(height: 1),
                      const SizedBox(height: 14),

                      if (_editableItems.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(
                            child: Text(
                              'No items in invoice. Click "Add Product".',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ),
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _editableItems.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, idx) {
                            final item = _editableItems[idx];
                            final qCtrl = item['qtyController']
                                as TextEditingController;
                            final pCtrl = item['priceController']
                                as TextEditingController;
                            final gCtrl = item['gstController']
                                as TextEditingController;
                            final qVal =
                                double.tryParse(qCtrl.text.trim()) ?? 0.0;
                            final pVal =
                                double.tryParse(pCtrl.text.trim()) ?? 0.0;
                            final gVal =
                                double.tryParse(gCtrl.text.trim()) ?? 0.0;
                            final rate = gVal > 0
                                ? (pVal / (1 + (gVal / 100)))
                                : pVal;
                            final lineTotal = qVal * rate;

                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFFE2E8F0),
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x06000000),
                                    blurRadius: 4,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Product Header: Name & Unit (no rate pill box)
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFF7ED),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: const Icon(
                                          Icons.inventory_2_outlined,
                                          color: Color(0xFFEA580C),
                                          size: 18,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item['productName'].toString(),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13,
                                                color: Color(0xFF1E293B),
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              'Unit: ${item['unit']}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: Color(0xFF64748B),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          size: 20,
                                          color: Colors.redAccent,
                                        ),
                                        tooltip: 'Remove',
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(
                                          minWidth: 32,
                                          minHeight: 32,
                                        ),
                                        onPressed: () {
                                          setState(() {
                                            qCtrl.dispose();
                                            pCtrl.dispose();
                                            gCtrl.dispose();
                                            _editableItems.removeAt(idx);
                                          });
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),

                                  // Input Controls Row
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // Quantity Column
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Qty',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              InkWell(
                                                onTap: () {
                                                  final currentQ =
                                                      double.tryParse(qCtrl.text
                                                              .trim()) ??
                                                          1.0;
                                                  if (currentQ > 1) {
                                                    setState(() {
                                                      qCtrl.text = (currentQ - 1)
                                                          .toString();
                                                    });
                                                  }
                                                },
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                                child: Container(
                                                  width: 32,
                                                  height: 36,
                                                  decoration: BoxDecoration(
                                                    color:
                                                        const Color(0xFFEA580C),
                                                    borderRadius:
                                                        BorderRadius.circular(6),
                                                  ),
                                                  child: const Icon(
                                                    Icons.remove,
                                                    size: 16,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              SizedBox(
                                                width: 50,
                                                height: 36,
                                                child: TextField(
                                                  controller: qCtrl,
                                                  textAlign: TextAlign.center,
                                                  keyboardType:
                                                      const TextInputType
                                                          .numberWithOptions(
                                                    decimal: true,
                                                  ),
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w700,
                                                    color: Color(0xFF1E293B),
                                                  ),
                                                  decoration: InputDecoration(
                                                    isDense: true,
                                                    contentPadding:
                                                        const EdgeInsets
                                                            .symmetric(
                                                      horizontal: 4,
                                                      vertical: 8,
                                                    ),
                                                    border: OutlineInputBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              6),
                                                      borderSide:
                                                          const BorderSide(
                                                        color: Color(0xFFCBD5E1),
                                                      ),
                                                    ),
                                                    enabledBorder:
                                                        OutlineInputBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              6),
                                                      borderSide:
                                                          const BorderSide(
                                                        color: Color(0xFFCBD5E1),
                                                      ),
                                                    ),
                                                  ),
                                                  onChanged: (_) =>
                                                      setState(() {}),
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              InkWell(
                                                onTap: () {
                                                  final currentQ =
                                                      double.tryParse(qCtrl.text
                                                              .trim()) ??
                                                          0.0;
                                                  setState(() {
                                                    qCtrl.text = (currentQ + 1)
                                                        .toString();
                                                  });
                                                },
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                                child: Container(
                                                  width: 32,
                                                  height: 36,
                                                  decoration: BoxDecoration(
                                                    color:
                                                        const Color(0xFFEA580C),
                                                    borderRadius:
                                                        BorderRadius.circular(6),
                                                  ),
                                                  child: const Icon(
                                                    Icons.add,
                                                    size: 16,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      const SizedBox(width: 14),

                                      // Price Column with Rate above it
                                      Expanded(
                                        flex: 3,
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                const Text(
                                                  'Price ',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: Color(0xFF64748B),
                                                  ),
                                                ),
                                                Flexible(
                                                  child: Text(
                                                    '(Rate: ${Formatters.currency(rate)})',
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 10.5,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: Color(0xFFEA580C),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            SizedBox(
                                              height: 36,
                                              child: TextField(
                                                controller: pCtrl,
                                                keyboardType:
                                                    const TextInputType
                                                        .numberWithOptions(
                                                  decimal: true,
                                                ),
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w700,
                                                  color: Color(0xFF1E293B),
                                                ),
                                                decoration: InputDecoration(
                                                  hintText: 'Enter price',
                                                  hintStyle: const TextStyle(
                                                    fontSize: 12,
                                                    color: Color(0xFF94A3B8),
                                                  ),
                                                  isDense: true,
                                                  contentPadding:
                                                      const EdgeInsets
                                                          .symmetric(
                                                    horizontal: 10,
                                                    vertical: 8,
                                                  ),
                                                  border: OutlineInputBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6),
                                                    borderSide:
                                                        const BorderSide(
                                                      color: Color(0xFFCBD5E1),
                                                    ),
                                                  ),
                                                  enabledBorder:
                                                      OutlineInputBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6),
                                                    borderSide:
                                                        const BorderSide(
                                                      color: Color(0xFFCBD5E1),
                                                    ),
                                                  ),
                                                ),
                                                onChanged: (_) =>
                                                    setState(() {}),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 10),

                                      // GST % Column
                                      Expanded(
                                        flex: 2,
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'GST %',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF64748B),
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            SizedBox(
                                              height: 36,
                                              child: TextField(
                                                controller: gCtrl,
                                                keyboardType:
                                                    const TextInputType
                                                        .numberWithOptions(
                                                  decimal: true,
                                                ),
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w700,
                                                  color: Color(0xFF1E293B),
                                                ),
                                                decoration: InputDecoration(
                                                  hintText: 'e.g. 5',
                                                  hintStyle: const TextStyle(
                                                    fontSize: 12,
                                                    color: Color(0xFF94A3B8),
                                                  ),
                                                  isDense: true,
                                                  contentPadding:
                                                      const EdgeInsets
                                                          .symmetric(
                                                    horizontal: 10,
                                                    vertical: 8,
                                                  ),
                                                  border: OutlineInputBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6),
                                                    borderSide:
                                                        const BorderSide(
                                                      color: Color(0xFFCBD5E1),
                                                    ),
                                                  ),
                                                  enabledBorder:
                                                      OutlineInputBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6),
                                                    borderSide:
                                                        const BorderSide(
                                                      color: Color(0xFFCBD5E1),
                                                    ),
                                                  ),
                                                ),
                                                onChanged: (_) =>
                                                    setState(() {}),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  const Divider(
                                      height: 1, color: Color(0xFFE2E8F0)),
                                  const SizedBox(height: 8),

                                  // Line Total Row
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'Line Total',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                      CurrencyText(
                                        Formatters.currency(lineTotal),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 14,
                                          color: Color(0xFF1E293B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // 2. SETTLEMENT & BILL SUMMARY CARD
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
                        'Settlement & Bill Details',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),

                      DropdownButtonFormField<String>(
                        value: ['cash', 'credit', 'upi']
                                .contains(_selectedPaymentType)
                            ? _selectedPaymentType
                            : 'cash',
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Payment Type *',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'cash',
                            child: Text('Cash'),
                          ),
                          DropdownMenuItem(
                            value: 'credit',
                            child: Text('Credit Khata'),
                          ),
                          DropdownMenuItem(
                            value: 'upi',
                            child: Text('UPI / QR'),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedPaymentType = val);
                          }
                        },
                      ),
                      const SizedBox(height: 14),

                      TextFormField(
                        controller: _discountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Discount (₹)',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 14),

                      TextFormField(
                        controller: _chargesController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Delivery Charges (₹)',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 14),

                      TextFormField(
                        controller: _addressController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Delivery Address',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),

                      TextFormField(
                        controller: _notesController,
                        decoration: const InputDecoration(
                          labelText: 'Invoice Notes / Remarks (Optional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Full Sale Summary Breakdown (Same as Create Sale)
                      _buildSaleSummaryCard(),
                      const SizedBox(height: 18),

                      // Update Button
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: _isSaving ? null : _submitUpdate,
                          icon: _isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.check_circle_outline,
                                  size: 18),
                          label: Text(
                            _isSaving ? 'Updating...' : 'Update Invoice',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFF97316),
                            foregroundColor: Colors.white,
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
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSaleSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Sale Summary',
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          _summaryRow('Subtotal', Formatters.currency(_subtotal)),
          const SizedBox(height: 8),
          _summaryRow('Discount', '- ${Formatters.currency(_discount)}'),
          const SizedBox(height: 8),
          _summaryRow('Taxable Amount', Formatters.currency(_taxableAmount)),
          const SizedBox(height: 8),
          _summaryRow('CGST', Formatters.currency(_cgstAmount)),
          const SizedBox(height: 8),
          _summaryRow('SGST', Formatters.currency(_sgstAmount)),
          const SizedBox(height: 8),
          _summaryRow('Total GST', Formatters.currency(_totalGst)),
          const SizedBox(height: 8),
          _summaryRow('Delivery Charges', Formatters.currency(_deliveryCharges)),
          if (_enableRoundOff && _roundOff.abs() > 0.0001) ...[
            const SizedBox(height: 8),
            _summaryRow(
              'Round Off',
              '${_roundOff >= 0 ? '+' : ''}${_roundOff.toStringAsFixed(2)}',
            ),
          ],
          const SizedBox(height: 8),
          InkWell(
            onTap: () {
              setState(() {
                _roundToNearestRupee = !_roundToNearestRupee;
              });
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      _roundToNearestRupee
                          ? Icons.check_box
                          : Icons.check_box_outline_blank,
                      size: 15,
                      color: Colors.white70,
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Round off to nearest ₹',
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
                Text(
                  _roundToNearestRupee ? 'ON' : 'OFF',
                  style: TextStyle(
                    color: _roundToNearestRupee
                        ? Colors.white
                        : Colors.white54,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Divider(
              color: Colors.white.withValues(alpha: 0.15),
              height: 1,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Grand Total',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              CurrencyText(
                Formatters.currency(_grandTotal),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF94A3B8),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
