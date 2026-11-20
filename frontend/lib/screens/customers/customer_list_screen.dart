import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/customer_model.dart';
import '../../providers/customer_provider.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/responsive_scaffold.dart';
import '../../widgets/responsive_field_row.dart';
import '../../widgets/currency_text.dart';

class CustomerListScreen extends StatefulWidget {
  const CustomerListScreen({super.key});

  @override
  State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<CustomerProvider>();
      provider.clearFilters();
      provider.loadCustomers();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showAddCustomerDialog() {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final addressController = TextEditingController();
    final codeController = TextEditingController();
    final creditLimitController = TextEditingController(text: '0');
    final openingBalanceController = TextEditingController(text: '0');
    final notesController = TextEditingController();
    String selectedType = 'Retailer';
    String selectedOpeningBalanceType = 'debit';
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.person_add_outlined, color: AppColors.primary),
                SizedBox(width: 8),
                Text(
                  'Add New Customer',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ],
            ),
            content: SizedBox(
              width: 500,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ResponsiveFieldRow(
                        flexes: const [2, 1],
                        fields: [
                          TextFormField(
                            controller: nameController,
                            decoration: const InputDecoration(
                              labelText: 'Customer / Business Name *',
                              prefixIcon: Icon(Icons.business_outlined),
                            ),
                            validator: (val) =>
                                val == null || val.trim().isEmpty
                                ? 'Required'
                                : null,
                          ),
                          DropdownButtonFormField<String>(
                            value: selectedType,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Type *',
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'Retailer',
                                child: Text('Retailer'),
                              ),
                              DropdownMenuItem(
                                value: 'IHB',
                                child: Text('IHB'),
                              ),
                              DropdownMenuItem(
                                value: 'Contractor',
                                child: Text('Contractor'),
                              ),
                              DropdownMenuItem(
                                value: 'General',
                                child: Text('General / Other'),
                              ),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setDialogState(() => selectedType = val);
                              }
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ResponsiveFieldRow(
                        flexes: const [1, 1],
                        fields: [
                          TextFormField(
                            controller: phoneController,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Phone Number (10 digits)',
                              prefixIcon: Icon(Icons.phone_outlined),
                            ),
                            validator: (val) {
                              if (val != null &&
                                  val.trim().isNotEmpty &&
                                  val.trim().length != 10) {
                                return 'Must be 10 digits';
                              }
                              return null;
                            },
                          ),
                          TextFormField(
                            controller: codeController,
                            decoration: const InputDecoration(
                              labelText: 'Customer Code (Optional)',
                              prefixIcon: Icon(Icons.badge_outlined),
                              hintText: 'Auto-generated if empty',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: addressController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Address / Location',
                          prefixIcon: Icon(Icons.location_on_outlined),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: creditLimitController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Credit Limit (₹)',
                          prefixIcon: Icon(Icons.credit_card_outlined),
                        ),
                      ),
                      const SizedBox(height: 14),
                      ResponsiveFieldRow(
                        flexes: const [2, 1],
                        fields: [
                          TextFormField(
                            controller: openingBalanceController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Opening Balance (₹)',
                              prefixIcon: Icon(
                                Icons.account_balance_wallet_outlined,
                              ),
                            ),
                          ),
                          DropdownButtonFormField<String>(
                            value: selectedOpeningBalanceType,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Type *',
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'debit',
                                child: Text('Dr (Due)'),
                              ),
                              DropdownMenuItem(
                                value: 'credit',
                                child: Text('Cr (Advance)'),
                              ),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setDialogState(() => selectedOpeningBalanceType = val);
                              }
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: notesController,
                        decoration: const InputDecoration(
                          labelText: 'Notes / Remarks',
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
                            final provider = context.read<CustomerProvider>();
                            final created = await provider.createCustomer(
                              name: nameController.text.trim(),
                              customerType: selectedType,
                              phone: phoneController.text.trim().isEmpty
                                  ? null
                                  : phoneController.text.trim(),
                              address: addressController.text.trim().isEmpty
                                  ? null
                                  : addressController.text.trim(),
                              customerCode: codeController.text.trim().isEmpty
                                  ? null
                                  : codeController.text.trim(),
                              creditLimit:
                                  double.tryParse(
                                    creditLimitController.text.trim(),
                                  ) ??
                                  0.0,
                              openingBalance:
                                  double.tryParse(
                                    openingBalanceController.text.trim(),
                                  ) ??
                                  0.0,
                              openingBalanceType: selectedOpeningBalanceType,
                              notes: notesController.text.trim().isEmpty
                                  ? null
                                  : notesController.text.trim(),
                            );
                            if (mounted) {
                              Navigator.of(dialogCtx).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Customer ${created?.name} created successfully',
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
                label: Text(isSaving ? 'Saving...' : 'Create Customer'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final customerProvider = context.watch<CustomerProvider>();
    final customers = customerProvider.customers;

    final newCustomerBtn = ElevatedButton.icon(
      onPressed: _showAddCustomerDialog,
      icon: const Icon(Icons.person_add, size: 17),
      label: const Text('New Customer'),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFFF97316),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );

    return ResponsiveScaffold(
      title: 'Customers',
      currentRoute: '/customers',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddCustomerDialog,
        backgroundColor: const Color(0xFFF97316),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add),
        label: const Text('New Customer'),
      ),
      body: Column(
        children: [
          // Filter & Search Toolbar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isNarrow = constraints.maxWidth < 900;

                final searchField = TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText:
                        'Search by name, code, phone, or address...',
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
                              customerProvider.setSearchQuery('');
                            },
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 16,
                    ),
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                  onChanged: (val) => customerProvider.setSearchQuery(val),
                );

                final typeFilters = Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _filterChip(
                      label: 'All',
                      isSelected:
                          customerProvider.typeFilter == null ||
                          customerProvider.typeFilter!.isEmpty,
                      onSelected: () => customerProvider.setTypeFilter(null),
                    ),
                    _filterChip(
                      label: 'Retailers',
                      isSelected:
                          customerProvider.typeFilter?.toLowerCase() ==
                          'retailer',
                      onSelected: () =>
                          customerProvider.setTypeFilter('Retailer'),
                    ),
                    _filterChip(
                      label: 'IHB',
                      isSelected:
                          customerProvider.typeFilter?.toLowerCase() == 'ihb',
                      onSelected: () => customerProvider.setTypeFilter('IHB'),
                    ),
                    _filterChip(
                      label: 'Contractors',
                      isSelected:
                          customerProvider.typeFilter?.toLowerCase() ==
                          'contractor',
                      onSelected: () =>
                          customerProvider.setTypeFilter('Contractor'),
                    ),
                    _filterChip(
                      label: 'General / Other',
                      isSelected:
                          customerProvider.typeFilter?.toLowerCase() ==
                          'other',
                      onSelected: () => customerProvider.setTypeFilter('Other'),
                    ),
                  ],
                );

                if (isNarrow) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      searchField,
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(child: typeFilters),
                        ],
                      ),
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(flex: 3, child: searchField),
                    const SizedBox(width: 14),
                    Expanded(flex: 4, child: typeFilters),
                    const SizedBox(width: 14),
                    newCustomerBtn,
                  ],
                );
              },
            ),
          ),

          // Count & Status Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${customers.length} ${customers.length == 1 ? 'customer' : 'customers'} found',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (customerProvider.searchQuery.isNotEmpty ||
                    customerProvider.typeFilter != null)
                  TextButton.icon(
                    onPressed: () {
                      _searchController.clear();
                      customerProvider.setSearchQuery('');
                      customerProvider.setTypeFilter(null);
                    },
                    icon: const Icon(Icons.clear_all, size: 14),
                    label: const Text('Reset Filters', style: TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
              ],
            ),
          ),

          // Main Virtualized Customers List
          Expanded(
            child: Builder(
              builder: (context) {
                if (customerProvider.isLoading) {
                  return const LoadingIndicator(
                    message: 'Loading customers...',
                  );
                }

                if (customerProvider.errorMessage != null) {
                  return ErrorStateWidget(
                    message: customerProvider.errorMessage!,
                    onRetry: () => customerProvider.loadCustomers(),
                  );
                }

                if (customers.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: () => customerProvider.loadCustomers(),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: 400,
                          child: EmptyStateWidget(
                            icon: Icons.person_off_outlined,
                            title: 'No Customers Found',
                            message: customerProvider.searchQuery.isNotEmpty
                                ? 'No customers match your search query.'
                                : 'No customer records available. Click "New Customer" to create one.',
                            actionLabel: 'Refresh',
                            onAction: () => customerProvider.loadCustomers(),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 768;

                    return RefreshIndicator(
                      onRefresh: () => customerProvider.loadCustomers(),
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        itemCount: customers.length,
                        itemBuilder: (context, index) {
                          final customer = customers[index];
                          if (isWide) {
                            return _buildDesktopCustomerRow(context, customer);
                          }
                          return _buildMobileCustomerCard(context, customer);
                        },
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

  Widget _buildDesktopCustomerRow(BuildContext context, CustomerModel customer) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x02000000),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => context.go('/customers/${customer.id}'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // 1. Code
                SizedBox(
                  width: 90,
                  child: Text(
                    customer.customerCode.isNotEmpty
                        ? customer.customerCode
                        : 'CUST',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),

                // 2. Name & Address
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        customer.name,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (customer.address != null &&
                          customer.address!.trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          customer.address!,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),

                // 3. Type
                SizedBox(
                  width: 110,
                  child: _typeBadge(customer.customerType),
                ),
                const SizedBox(width: 12),

                // 4. Phone
                SizedBox(
                  width: 120,
                  child: Text(
                    customer.phone != null &&
                            customer.phone!.isNotEmpty &&
                            customer.phone != '0'
                        ? customer.phone!
                        : '-',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // 5. Outstanding Balance
                SizedBox(
                  width: 140,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CurrencyText(
                        Formatters.currencyDrCr(customer.currentBalance),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),

                // 6. Action Arrow
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 13,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileCustomerCard(BuildContext context, CustomerModel customer) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x02000000),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => context.go('/customers/${customer.id}'),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                customer.customerCode.isNotEmpty
                                    ? customer.customerCode
                                    : 'CUST',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 6),
                              _typeBadge(customer.customerType),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            customer.name,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        CurrencyText(
                          Formatters.currencyDrCr(customer.currentBalance),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if ((customer.phone != null &&
                        customer.phone!.isNotEmpty &&
                        customer.phone != '0') ||
                    (customer.address != null &&
                        customer.address!.trim().isNotEmpty)) ...[
                  const SizedBox(height: 6),
                  const Divider(height: 1),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      if (customer.phone != null &&
                          customer.phone!.isNotEmpty &&
                          customer.phone != '0')
                        Text(
                          customer.phone!,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      if (customer.address != null &&
                          customer.address!.trim().isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            customer.address!,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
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
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      onSelected: (_) => onSelected(),
    );
  }

  Widget _typeBadge(String? type) {
    Color bg = const Color(0xFFE2E8F0);
    Color fg = const Color(0xFF475569);
    String label = type?.trim() ?? 'General';

    if (label.isEmpty || label.toLowerCase() == 'unassigned') {
      label = 'General';
    }

    if (label.toLowerCase() == 'contractor') {
      bg = const Color(0xFFEDE9FE);
      fg = const Color(0xFF6D28D9);
    } else if (label.toLowerCase() == 'retailer') {
      bg = const Color(0xFFE0F2FE);
      fg = const Color(0xFF0369A1);
    } else if (label.toLowerCase() == 'ihb') {
      bg = const Color(0xFFDCFCE7);
      fg = const Color(0xFF15803D);
    } else if (label.toLowerCase() == 'paintor') {
      bg = const Color(0xFFFEF3C7);
      fg = const Color(0xFFB45309);
    } else if (label.toLowerCase() == 'engineer') {
      bg = const Color(0xFFFEE2E2);
      fg = const Color(0xFFB91C1C);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 10.5, fontWeight: FontWeight.w700),
      ),
    );
  }
}
