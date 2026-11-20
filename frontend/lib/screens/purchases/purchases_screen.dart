import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../providers/branch_provider.dart';
import '../../providers/operations_provider.dart';
import '../../providers/product_provider.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/responsive_scaffold.dart';
import '../../widgets/responsive_field_row.dart';
import '../../widgets/currency_text.dart';

class PurchasesScreen extends StatefulWidget {
  const PurchasesScreen({super.key});

  @override
  State<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends State<PurchasesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _loadData() {
    final branchId = context.read<BranchProvider>().selectedBranchId;
    final ops = context.read<OperationsProvider>();
    ops.loadPurchases(
      branchId: branchId != null && branchId != 'all' ? branchId : null,
    );
    ops.loadSuppliers();
    context.read<ProductProvider>().loadProducts();
  }

  void _showNewSupplierDialog() {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final codeController = TextEditingController();
    final phoneController = TextEditingController();
    final addressController = TextEditingController();
    final gstController = TextEditingController();
    final panController = TextEditingController();
    final balanceController = TextEditingController(text: '0');
    final notesController = TextEditingController();
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.business_center_outlined, color: AppColors.primary),
                SizedBox(width: 8),
                Text('Add New Supplier'),
              ],
            ),
            content: SizedBox(
              width: 480,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          labelText:
                              'Supplier / Mill Name * (e.g. UltraTech Cement Ltd)',
                        ),
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),
                      ResponsiveFieldRow(
                        fields: [
                          TextFormField(
                            controller: codeController,
                            decoration: const InputDecoration(
                              labelText: 'Supplier Code (e.g. SUP-01)',
                            ),
                          ),
                          TextFormField(
                            controller: phoneController,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Phone (10 digits)',
                            ),
                            validator: (v) {
                              if (v != null &&
                                  v.trim().isNotEmpty &&
                                  v.trim().length != 10) {
                                return 'Must be 10 digits';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: addressController,
                        maxLines: 2,
                        decoration: const InputDecoration(labelText: 'Address'),
                      ),
                      const SizedBox(height: 12),
                      ResponsiveFieldRow(
                        fields: [
                          TextFormField(
                            controller: gstController,
                            decoration: const InputDecoration(
                              labelText: 'GST Number',
                            ),
                          ),
                          TextFormField(
                            controller: panController,
                            decoration: const InputDecoration(
                              labelText: 'PAN Number',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ResponsiveFieldRow(
                        fields: [
                          TextFormField(
                            controller: balanceController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Opening Balance (₹)',
                            ),
                          ),
                          TextFormField(
                            controller: notesController,
                            decoration: const InputDecoration(
                              labelText: 'Notes',
                            ),
                          ),
                        ],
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
                            await context
                                .read<OperationsProvider>()
                                .createSupplier(
                                  name: nameController.text.trim(),
                                  supplierCode:
                                      codeController.text.trim().isEmpty
                                      ? null
                                      : codeController.text.trim(),
                                  phone: phoneController.text.trim().isEmpty
                                      ? null
                                      : phoneController.text.trim(),
                                  address: addressController.text.trim().isEmpty
                                      ? null
                                      : addressController.text.trim(),
                                  gstNumber: gstController.text.trim().isEmpty
                                      ? null
                                      : gstController.text.trim(),
                                  pan: panController.text.trim().isEmpty
                                      ? null
                                      : panController.text.trim(),
                                  openingBalance:
                                      double.tryParse(
                                        balanceController.text.trim(),
                                      ) ??
                                      0.0,
                                  notes: notesController.text.trim().isEmpty
                                      ? null
                                      : notesController.text.trim(),
                                );
                            if (mounted) {
                              Navigator.of(dialogCtx).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Supplier created successfully',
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
                label: Text(isSaving ? 'Saving...' : 'Create Supplier'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showNewPurchaseDialog() {
    final formKey = GlobalKey<FormState>();
    final ops = context.read<OperationsProvider>();
    final suppliers = ops.suppliers;
    final branches = context.read<BranchProvider>().branches;
    final products = context.read<ProductProvider>().products;

    if (suppliers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one supplier first.'),
          backgroundColor: AppColors.warning,
        ),
      );
      _showNewSupplierDialog();
      return;
    }

    String? selectedSupplierId = suppliers.first.id;
    String? selectedBranchId = branches.isNotEmpty ? branches.first.id : null;
    String? selectedProductId = products.isNotEmpty ? products.first.id : null;
    final qtyController = TextEditingController(text: '100');
    final unitPriceController = TextEditingController(
      text: products.isNotEmpty
          ? products.first.sellingPrice.toStringAsFixed(2)
          : '350',
    );
    final billNoController = TextEditingController();
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final qty = double.tryParse(qtyController.text.trim()) ?? 0.0;
          final price = double.tryParse(unitPriceController.text.trim()) ?? 0.0;
          final lineTotal = qty * price;

          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.shopping_bag_outlined, color: AppColors.primary),
                SizedBox(width: 8),
                Text('Record Inward Purchase'),
              ],
            ),
            content: SizedBox(
              width: 520,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ResponsiveFieldRow(
                        fields: [
                          DropdownButtonFormField<String>(
                            value: selectedSupplierId,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Supplier *',
                            ),
                            items: suppliers
                                .map(
                                  (s) => DropdownMenuItem(
                                    value: s.id,
                                    child: Text(s.name),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) =>
                                setDialogState(() => selectedSupplierId = v),
                            validator: (v) =>
                                v == null ? 'Select supplier' : null,
                          ),
                          DropdownButtonFormField<String>(
                            value: selectedBranchId,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Receiving Branch *',
                            ),
                            items: branches
                                .map(
                                  (b) => DropdownMenuItem(
                                    value: b.id,
                                    child: Text(b.code),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) =>
                                setDialogState(() => selectedBranchId = v),
                            validator: (v) =>
                                v == null ? 'Select branch' : null,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        value: selectedProductId,
                        decoration: const InputDecoration(
                          labelText: 'Select Product *',
                        ),
                        items: products
                            .map(
                              (p) => DropdownMenuItem(
                                value: p.id,
                                child: Text('${p.name} (${p.productCode})'),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          setDialogState(() {
                            selectedProductId = v;
                            final prod = products.firstWhere((p) => p.id == v);
                            unitPriceController.text = prod.sellingPrice
                                .toStringAsFixed(2);
                          });
                        },
                        validator: (v) => v == null ? 'Select product' : null,
                      ),
                      const SizedBox(height: 14),
                      ResponsiveFieldRow(
                        fields: [
                          TextFormField(
                            controller: qtyController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Quantity *',
                            ),
                            onChanged: (_) => setDialogState(() {}),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Required';
                              }
                              if (double.tryParse(v.trim()) == null ||
                                  double.parse(v.trim()) <= 0) {
                                return 'Must be > 0';
                              }
                              return null;
                            },
                          ),
                          TextFormField(
                            controller: unitPriceController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Unit Purchase Price (₹) *',
                            ),
                            onChanged: (_) => setDialogState(() {}),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Required';
                              }
                              if (double.tryParse(v.trim()) == null ||
                                  double.parse(v.trim()) <= 0) {
                                return 'Must be > 0';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: billNoController,
                        decoration: const InputDecoration(
                          labelText: 'Supplier Invoice / Bill No.',
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total Inward Amount:',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            CurrencyText(
                              Formatters.currency(lineTotal),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: AppColors.primary,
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
                            final purchaseData = {
                              'supplierId': selectedSupplierId,
                              'branchId': selectedBranchId,
                              'purchaseDate': DateTime.now().toIso8601String(),
                              'invoiceNumber':
                                  billNoController.text.trim().isEmpty
                                  ? null
                                  : billNoController.text.trim(),
                              'subtotal': lineTotal,
                              'finalAmount': lineTotal,
                            };
                            final items = [
                              {
                                'productId': selectedProductId,
                                'quantity': double.parse(
                                  qtyController.text.trim(),
                                ),
                                'unitPrice': double.parse(
                                  unitPriceController.text.trim(),
                                ),
                                'total': lineTotal,
                              },
                            ];
                            await ops.createPurchase(
                              purchaseData: purchaseData,
                              items: items,
                            );
                            if (mounted) {
                              Navigator.of(dialogCtx).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Purchase recorded and stock received automatically',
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
                label: Text(
                  isSaving ? 'Processing...' : 'Save & Receive Stock',
                ),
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

    return ResponsiveScaffold(
      title: 'Purchases & Suppliers',
      currentRoute: '/purchases',
      actions: [
        OutlinedButton.icon(
          onPressed: _showNewSupplierDialog,
          icon: const Icon(Icons.business, size: 16),
          label: const Text('New Supplier'),
        ),
        const SizedBox(width: 10),
        ElevatedButton.icon(
          onPressed: _showNewPurchaseDialog,
          icon: const Icon(Icons.add_shopping_cart, size: 16),
          label: const Text('Inward Purchase'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.accent,
            foregroundColor: Colors.white,
          ),
        ),
      ],
      body: Column(
        children: [
          Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelPadding: const EdgeInsets.symmetric(horizontal: 12),
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.primary,
              indicatorWeight: 3,
              tabs: [
                Tab(
                  text: 'Purchase Bills (${ops.purchases.length})',
                  icon: const Icon(Icons.receipt_long_outlined, size: 18),
                ),
                Tab(
                  text: 'Suppliers Directory (${ops.suppliers.length})',
                  icon: const Icon(Icons.business_outlined, size: 18),
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [_buildPurchasesList(ops), _buildSuppliersList(ops)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPurchasesList(OperationsProvider ops) {
    if (ops.isLoading && ops.purchases.isEmpty) {
      return const LoadingIndicator(message: 'Loading purchases...');
    }

    if (ops.purchases.isEmpty) {
      return EmptyStateWidget(
        icon: Icons.shopping_cart_outlined,
        title: 'No Inward Purchases',
        subtitle:
            'No purchase entries recorded yet. Click "Inward Purchase" to record new materials.',
        actionLabel: 'Refresh',
        onAction: _loadData,
      );
    }

    return RefreshIndicator(
      onRefresh: () async => _loadData(),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: ops.purchases.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final p = ops.purchases[index];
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
                    spacing: 12,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            p.purchaseNumber,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          if (p.invoiceNumber.isNotEmpty) ...[
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 180),
                              child: Text(
                                '(Bill: ${p.invoiceNumber})',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      CurrencyText(
                        Formatters.currency(p.finalAmount),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Icon(
                        Icons.business,
                        size: 14,
                        color: AppColors.textMuted,
                      ),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 220),
                        child: Text(
                          p.supplier?.name ?? 'Supplier ${p.supplierId}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ),
                      const Icon(
                        Icons.warehouse,
                        size: 14,
                        color: AppColors.textMuted,
                      ),
                      Text(
                        'Received at: ${p.branch?.code ?? '-'}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        Formatters.formatDate(p.purchaseDate),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  if (p.items != null && p.items!.isNotEmpty) ...[
                    const Divider(height: 16),
                    ...p.items!.map((it) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 220),
                              child: Text(
                                it.product?.name ?? 'Purchase Item',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                            CurrencyText(
                              '${it.quantity} @ ${Formatters.currency(it.unitPrice)} = ${Formatters.currency(it.total)}',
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
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSuppliersList(OperationsProvider ops) {
    if (ops.isLoading && ops.suppliers.isEmpty) {
      return const LoadingIndicator(message: 'Loading suppliers directory...');
    }

    if (ops.suppliers.isEmpty) {
      return EmptyStateWidget(
        icon: Icons.business_outlined,
        title: 'No Suppliers Found',
        subtitle:
            'Add suppliers and mills to order materials and manage inward invoices.',
        actionLabel: 'Add Supplier',
        onAction: _showNewSupplierDialog,
      );
    }

    return RefreshIndicator(
      onRefresh: () async => _loadData(),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: ops.suppliers.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final s = ops.suppliers[index];
          return Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: const BorderSide(color: AppColors.border),
            ),
            child: ListTile(
              title: Text(
                s.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${s.supplierCode.isNotEmpty ? s.supplierCode : '-'} • Phone: ${s.phone ?? '-'} • GST: ${s.gstNumber ?? '-'}',
                style: const TextStyle(fontSize: 12),
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Outstanding / Balance',
                    style: TextStyle(fontSize: 10, color: AppColors.textMuted),
                  ),
                  CurrencyText(
                    Formatters.currency(s.currentBalance),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: s.currentBalance > 0
                          ? AppColors.danger
                          : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
