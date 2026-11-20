import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/supplier_model.dart';
import '../../repositories/operations_repository.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/responsive_scaffold.dart';
import '../../widgets/responsive_dialog_title.dart';

class SuppliersScreen extends StatefulWidget {
  const SuppliersScreen({super.key});

  @override
  State<SuppliersScreen> createState() => _SuppliersScreenState();
}

class _SuppliersScreenState extends State<SuppliersScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<SupplierModel> _suppliers = [];
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSuppliers();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSuppliers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final repo = context.read<OperationsRepository>();
      final list = await repo.getSuppliers();
      if (!mounted) return;
      setState(() {
        _suppliers = list;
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

  void _showAddSupplierDialog() {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    final gstCtrl = TextEditingController();
    final openingBalanceCtrl = TextEditingController(text: '0');
    final notesCtrl = TextEditingController();
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDlgState) {
          return AlertDialog(
            title: const ResponsiveDialogTitle(
              icon: Icons.local_shipping_outlined,
              title: 'Add Vendor / Supplier',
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
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Supplier Name *',
                          hintText: 'e.g. UltraTech Cement Factory Depot',
                          prefixIcon: Icon(Icons.business_outlined),
                        ),
                        validator: (val) => val == null || val.trim().isEmpty ? 'Name is required' : null,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: phoneCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Phone (10 digits)',
                                prefixIcon: Icon(Icons.phone_outlined),
                              ),
                              keyboardType: TextInputType.phone,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(10),
                              ],
                              validator: (val) {
                                if (val != null &&
                                    val.trim().isNotEmpty &&
                                    val.trim().length != 10) {
                                  return 'Must be 10 digits';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: gstCtrl,
                              decoration: const InputDecoration(
                                labelText: 'GSTIN Number',
                                prefixIcon: Icon(Icons.receipt_outlined),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: addressCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Address / Warehouse Location',
                          prefixIcon: Icon(Icons.location_on_outlined),
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: openingBalanceCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Opening Balance Payable (₹)',
                          prefixText: '₹ ',
                          hintText: '0.00',
                        ),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: notesCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Notes / Payment Terms',
                          prefixIcon: Icon(Icons.note_alt_outlined),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSaving ? null : () => Navigator.of(dialogCtx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: isSaving
                    ? null
                    : () async {
                        if (formKey.currentState?.validate() != true) return;
                        setDlgState(() => isSaving = true);
                        try {
                          final repo = context.read<OperationsRepository>();
                          final balance = double.tryParse(openingBalanceCtrl.text.trim()) ?? 0.0;
                          await repo.createSupplier(
                            name: nameCtrl.text.trim(),
                            phone: phoneCtrl.text.trim().isNotEmpty ? phoneCtrl.text.trim() : null,
                            address: addressCtrl.text.trim().isNotEmpty ? addressCtrl.text.trim() : null,
                            gstNumber: gstCtrl.text.trim().isNotEmpty ? gstCtrl.text.trim() : null,
                            openingBalance: balance,
                            notes: notesCtrl.text.trim().isNotEmpty ? notesCtrl.text.trim() : null,
                          );
                          if (!mounted) return;
                          Navigator.of(dialogCtx).pop();
                          _loadSuppliers();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Supplier added successfully!'),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        } catch (e) {
                          setDlgState(() => isSaving = false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Failed to add supplier: $e'),
                              backgroundColor: AppColors.error,
                            ),
                          );
                        }
                      },
                child: isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Save Supplier'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = _suppliers.where((s) {
      if (query.isEmpty) return true;
      final nameMatches = s.name.toLowerCase().contains(query);
      final phoneMatches = s.phone != null && s.phone!.contains(query);
      final codeMatches = s.supplierCode.toLowerCase().contains(query);
      return nameMatches || phoneMatches || codeMatches;
    }).toList();

    return ResponsiveScaffold(
      title: 'Suppliers & Vendors',
      currentRoute: '/suppliers',
      actions: [
        ElevatedButton.icon(
          onPressed: _showAddSupplierDialog,
          icon: const Icon(Icons.add_business, size: 18),
          label: const Text('Add Supplier'),
        ),
      ],
      body: Column(
        children: [
          // Filter Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Search supplier name, code, or phone...',
                      prefixIcon: Icon(Icons.search, size: 20),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                IconButton(
                  tooltip: 'Refresh',
                  icon: const Icon(Icons.refresh),
                  onPressed: _loadSuppliers,
                ),
              ],
            ),
          ),

          // Suppliers List
          Expanded(
            child: _isLoading
                ? const LoadingIndicator(message: 'Loading suppliers...')
                : _errorMessage != null
                    ? ErrorStateWidget(
                        message: _errorMessage!,
                        onRetry: _loadSuppliers,
                      )
                    : filtered.isEmpty
                        ? RefreshIndicator(
                            onRefresh: () async => _loadSuppliers(),
                            child: ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                SizedBox(
                                  height: 400,
                                  child: EmptyStateWidget(
                                    title: 'No Suppliers Found',
                                    subtitle:
                                        'Add vendors and manufacturers to track purchase bills.',
                                    actionLabel: 'Add First Supplier',
                                    onAction: _showAddSupplierDialog,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: () async => _loadSuppliers(),
                            child: ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(20),
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final sup = filtered[index];
                              return Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    CircleAvatar(
                                      radius: 22,
                                      backgroundColor: const Color(0xFFEFF6FF),
                                      child: Text(
                                        sup.name.isNotEmpty ? sup.name[0].toUpperCase() : 'S',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: Color(0xFF2563EB),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  sup.name,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 15,
                                                    color: AppColors.textPrimary,
                                                  ),
                                                ),
                                              ),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFFF1F5F9),
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  sup.supplierCode,
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                    color: AppColors.textSecondary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          if (sup.address != null && sup.address!.isNotEmpty)
                                            Row(
                                              children: [
                                                const Icon(Icons.location_on_outlined, size: 14, color: AppColors.textMuted),
                                                const SizedBox(width: 4),
                                                Expanded(
                                                  child: Text(
                                                    sup.address!,
                                                    style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              if (sup.phone != null) ...[
                                                const Icon(Icons.phone_outlined, size: 14, color: AppColors.textMuted),
                                                const SizedBox(width: 4),
                                                Text(sup.phone!, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                                                const SizedBox(width: 14),
                                              ],
                                              if (sup.gstNumber != null) ...[
                                                const Icon(Icons.receipt_outlined, size: 14, color: AppColors.textMuted),
                                                const SizedBox(width: 4),
                                                Text('GST: ${sup.gstNumber}', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                                              ],
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                );
                              },
                            ),
                          ),
            ),
          ],
        ),
      );
    }
}
