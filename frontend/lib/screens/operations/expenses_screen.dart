import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/expense_model.dart';
import '../../providers/branch_provider.dart';
import '../../providers/operations_provider.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/responsive_scaffold.dart';
import '../../widgets/currency_text.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String? _selectedCategoryFilter;
  DateTime? _selectedDateFilter;
  bool _showCategoryBreakdown = false;

  final List<String> _commonCategories = [
    'Petrol / Fuel',
    'Tea & Refreshments',
    'Electricity & Utility',
    'Vehicle Maintenance',
    'Office Supplies',
    'Labour / Loading Charges',
    'Sales Return Refund',
    'Other / Custom',
  ];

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
    context.read<OperationsProvider>().loadExpenses(
      branchId: branchId != null && branchId != 'all' ? branchId : null,
    );
  }

  Future<void> _pickFilterDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDateFilter ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) {
      setState(() {
        _selectedDateFilter = picked;
      });
    }
  }

  void _showNewExpenseDialog() {
    final formKey = GlobalKey<FormState>();
    final branches = context.read<BranchProvider>().branches;
    String selectedBranchId =
        context.read<BranchProvider>().selectedBranchId != null &&
            context.read<BranchProvider>().selectedBranchId != 'all'
        ? context.read<BranchProvider>().selectedBranchId!
        : (branches.isNotEmpty ? branches.first.id : '');

    final amountController = TextEditingController();
    final customCategoryController = TextEditingController();
    final notesController = TextEditingController();
    String selectedCategory = _commonCategories.first;
    String selectedPaymentMode = 'cash';
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final isCustomCategory = selectedCategory == 'Other / Custom';

          return AlertDialog(
            title: const Row(
              children: [
                Icon(
                  Icons.account_balance_wallet_outlined,
                  color: AppColors.primary,
                ),
                SizedBox(width: 8),
                Text(
                  'Record Operating Expense',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                ),
              ],
            ),
            content: SizedBox(
              width: 460,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                        value: selectedCategory,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Expense Category *',
                          prefixIcon: Icon(Icons.category_outlined),
                          isDense: true,
                        ),
                        items: _commonCategories
                            .map(
                              (c) => DropdownMenuItem(
                                value: c,
                                child: Text(c, overflow: TextOverflow.ellipsis),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setDialogState(
                          () => selectedCategory = v ?? _commonCategories.first,
                        ),
                      ),
                      if (isCustomCategory) ...[
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: customCategoryController,
                          decoration: const InputDecoration(
                            labelText: 'Specify Custom Category *',
                            hintText: 'e.g. Machine Repair',
                            prefixIcon: Icon(Icons.edit_note),
                            isDense: true,
                          ),
                          validator: (v) {
                            if (isCustomCategory &&
                                (v == null || v.trim().isEmpty)) {
                              return 'Please specify the category';
                            }
                            return null;
                          },
                        ),
                      ],
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Expense Amount (₹) *',
                          prefixIcon: Icon(Icons.currency_rupee),
                          isDense: true,
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Enter amount';
                          }
                          final val = double.tryParse(v.trim());
                          if (val == null || val <= 0) {
                            return 'Must be greater than 0';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        value: selectedBranchId.isNotEmpty
                            ? selectedBranchId
                            : null,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Branch *',
                          prefixIcon: Icon(Icons.storefront_outlined),
                          isDense: true,
                        ),
                        items: branches
                            .map(
                              (b) => DropdownMenuItem(
                                value: b.id,
                                child: Text(
                                  '${b.code} (${b.name})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setDialogState(
                          () => selectedBranchId = v ?? '',
                        ),
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Select branch' : null,
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        value: selectedPaymentMode,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Payment Mode *',
                          prefixIcon: Icon(Icons.payment_outlined),
                          isDense: true,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'cash',
                            child: Text('Cash'),
                          ),
                          DropdownMenuItem(
                            value: 'upi',
                            child: Text('UPI / QR Payout'),
                          ),
                          DropdownMenuItem(
                            value: 'bank',
                            child: Text('Bank Transfer / Cheque'),
                          ),
                        ],
                        onChanged: (v) => setDialogState(
                          () => selectedPaymentMode = v ?? 'cash',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: notesController,
                        decoration: const InputDecoration(
                          labelText: 'Description / Notes (Optional)',
                          hintText: 'e.g. 10L Petrol for delivery van',
                          prefixIcon: Icon(Icons.description_outlined),
                          isDense: true,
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
                          final cat = isCustomCategory
                              ? customCategoryController.text.trim()
                              : selectedCategory;
                          try {
                            await context
                                .read<OperationsProvider>()
                                .createExpense(
                                  branchId: selectedBranchId,
                                  expenseDate: DateTime.now(),
                                  expenseCategory: cat,
                                  amount: double.parse(
                                    amountController.text.trim(),
                                  ),
                                  paymentMode: selectedPaymentMode,
                                );
                            if (mounted) {
                              Navigator.of(dialogCtx).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Expense recorded successfully',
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
                label: Text(isSaving ? 'Recording...' : 'Record Expense'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF97316),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Map<String, List<ExpenseModel>> _groupExpensesByDate(List<ExpenseModel> list) {
    final Map<String, List<ExpenseModel>> map = {};
    for (final exp in list) {
      final key = Formatters.formatDate(exp.expenseDate);
      map.putIfAbsent(key, () => []).add(exp);
    }
    return map;
  }

  Map<String, double> _calculateCategoryBreakdown(List<ExpenseModel> list) {
    final Map<String, double> map = {};
    for (final exp in list) {
      final cat = exp.expenseCategory.trim().isNotEmpty
          ? exp.expenseCategory.trim()
          : 'General';
      map[cat] = (map[cat] ?? 0.0) + exp.amount;
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final ops = context.watch<OperationsProvider>();
    final branchProvider = context.watch<BranchProvider>();
    final rawExpenses = ops.expenses;

    // Filter by search query, category, and date
    final query = _searchController.text.trim().toLowerCase();
    final expenses = rawExpenses.where((e) {
      final matchesQuery = query.isEmpty ||
          e.expenseCategory.toLowerCase().contains(query) ||
          e.paymentMode.toLowerCase().contains(query) ||
          branchProvider.getBranchName(e.branchId).toLowerCase().contains(query);

      final matchesCategory = _selectedCategoryFilter == null ||
          _selectedCategoryFilter!.isEmpty ||
          e.expenseCategory.toLowerCase().trim() ==
              _selectedCategoryFilter!.toLowerCase().trim();

      bool matchesDate = true;
      if (_selectedDateFilter != null) {
        final d = _selectedDateFilter!;
        final ed = e.expenseDate;
        matchesDate =
            ed.year == d.year && ed.month == d.month && ed.day == d.day;
      }

      return matchesQuery && matchesCategory && matchesDate;
    }).toList();

    final newExpenseBtn = ElevatedButton.icon(
      onPressed: _showNewExpenseDialog,
      icon: const Icon(Icons.add, size: 17),
      label: const Text('Add Expense'),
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
      title: 'Branch Expenses',
      currentRoute: '/expenses',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showNewExpenseDialog,
        backgroundColor: const Color(0xFFF97316),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Expense'),
      ),
      body: Column(
        children: [
          // Toolbar Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isNarrow = constraints.maxWidth < 800;

                final searchField = TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search expenses by category or note...',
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
                              setState(() {});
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
                  onChanged: (_) => setState(() {}),
                );

                final datePickerButton = OutlinedButton.icon(
                  onPressed: _pickFilterDate,
                  icon: const Icon(Icons.calendar_today, size: 16),
                  label: Text(
                    _selectedDateFilter == null
                        ? 'Filter by Date'
                        : Formatters.formatDate(_selectedDateFilter!),
                    style: TextStyle(
                      color: _selectedDateFilter == null
                          ? AppColors.textSecondary
                          : AppColors.primary,
                      fontWeight: _selectedDateFilter == null
                          ? FontWeight.normal
                          : FontWeight.bold,
                      fontSize: 12.5,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    side: BorderSide(
                      color: _selectedDateFilter == null
                          ? AppColors.border
                          : AppColors.primary,
                    ),
                  ),
                );

                final toggleBreakdownBtn = OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      _showCategoryBreakdown = !_showCategoryBreakdown;
                    });
                  },
                  icon: Icon(
                    _showCategoryBreakdown
                        ? Icons.view_list_outlined
                        : Icons.pie_chart_outline,
                    size: 16,
                  ),
                  label: Text(
                    _showCategoryBreakdown
                        ? 'Show Records'
                        : 'Category Totals',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                );

                if (isNarrow) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      searchField,
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(child: datePickerButton),
                          const SizedBox(width: 8),
                          toggleBreakdownBtn,
                        ],
                      ),
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(flex: 3, child: searchField),
                    const SizedBox(width: 12),
                    datePickerButton,
                    const SizedBox(width: 10),
                    toggleBreakdownBtn,
                    const SizedBox(width: 12),
                    newExpenseBtn,
                  ],
                );
              },
            ),
          ),

          // Quick Category Filter Chips
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _categoryChip(
                    label: 'All (${rawExpenses.length})',
                    isSelected: _selectedCategoryFilter == null,
                    onSelected: () =>
                        setState(() => _selectedCategoryFilter = null),
                  ),
                  ..._commonCategories.map((cat) {
                    final count = rawExpenses
                        .where((e) =>
                            e.expenseCategory.toLowerCase().trim() ==
                            cat.toLowerCase().trim())
                        .length;
                    return Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: _categoryChip(
                        label: count > 0 ? '$cat ($count)' : cat,
                        isSelected: _selectedCategoryFilter == cat,
                        onSelected: () =>
                            setState(() => _selectedCategoryFilter = cat),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),

          // Main View: Breakdown vs Grouped Date List
          Expanded(
            child: Builder(
              builder: (context) {
                if (ops.isLoading && expenses.isEmpty) {
                  return const LoadingIndicator(message: 'Loading expenses...');
                }

                if (ops.errorMessage != null) {
                  return ErrorStateWidget(
                    message: ops.errorMessage!,
                    onRetry: _loadData,
                  );
                }

                if (expenses.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: () async => _loadData(),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: 400,
                          child: EmptyStateWidget(
                            icon: Icons.money_off_outlined,
                            title: 'No Expenses Found',
                            message:
                                'No operating expenses match your category or date filter.',
                            actionLabel: 'Add Expense',
                            onAction: _showNewExpenseDialog,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                if (_showCategoryBreakdown) {
                  return RefreshIndicator(
                    onRefresh: () async => _loadData(),
                    child: _buildCategoryBreakdownView(expenses),
                  );
                }

                return _buildGroupedExpensesList(expenses, branchProvider);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryBreakdownView(List<ExpenseModel> expenses) {
    final breakdown = _calculateCategoryBreakdown(expenses);
    final sortedEntries = breakdown.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Category Wise Expense Summary',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        ...sortedEntries.map((entry) {
          final isRefund = entry.key.toLowerCase().contains('refund');
          final isPetrol = entry.key.toLowerCase().contains('petrol') ||
              entry.key.toLowerCase().contains('fuel');

          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x04000000),
                  blurRadius: 4,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isRefund
                        ? const Color(0xFFFEE2E2)
                        : isPetrol
                            ? const Color(0xFFFEF3C7)
                            : AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    isRefund
                        ? Icons.assignment_return_outlined
                        : isPetrol
                            ? Icons.local_gas_station_outlined
                            : Icons.category_outlined,
                    color: isRefund
                        ? AppColors.danger
                        : isPetrol
                            ? const Color(0xFFB45309)
                            : AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.key,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Total spent in this period',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                CurrencyText(
                  Formatters.currency(entry.value),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: AppColors.danger,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildGroupedExpensesList(
    List<ExpenseModel> expenses,
    BranchProvider branchProvider,
  ) {
    final grouped = _groupExpensesByDate(expenses);

    return RefreshIndicator(
      onRefresh: () async => _loadData(),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        itemCount: grouped.keys.length,
        itemBuilder: (context, index) {
          final dateKey = grouped.keys.elementAt(index);
          final dayExpenses = grouped[dateKey]!;
          final dayTotal = dayExpenses.fold<double>(
            0.0,
            (sum, e) => sum + e.amount,
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 8),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 13,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            dateKey,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '(${dayExpenses.length} ${dayExpenses.length == 1 ? 'item' : 'items'} • ${Formatters.currency(dayTotal)})',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.danger,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(child: Divider(height: 1)),
                  ],
                ),
              ),
              ...dayExpenses.map((exp) {
                final isRefund =
                    exp.expenseCategory.toLowerCase().contains('refund');
                final isPetrol =
                    exp.expenseCategory.toLowerCase().contains('petrol') ||
                        exp.expenseCategory.toLowerCase().contains('fuel');

                final branchName = exp.branch?.code ??
                    branchProvider.getBranchName(exp.branchId);

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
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
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isRefund
                              ? const Color(0xFFFEE2E2)
                              : isPetrol
                                  ? const Color(0xFFFEF3C7)
                                  : const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Icon(
                          isRefund
                              ? Icons.assignment_return_outlined
                              : isPetrol
                                  ? Icons.local_gas_station_outlined
                                  : Icons.arrow_outward,
                          color: isPetrol
                              ? const Color(0xFFB45309)
                              : AppColors.danger,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              exp.expenseCategory,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${Formatters.formatDateTime(exp.expenseDate)} • Branch: $branchName • Mode: ${exp.paymentMode.toUpperCase()}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      CurrencyText(
                        Formatters.currency(exp.amount),
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.danger,
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
                        tooltip: 'Delete expense',
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (c) => AlertDialog(
                              title: const Text('Delete Expense'),
                              content: Text('Are you sure you want to delete expense "${exp.expenseCategory}" (${Formatters.currency(exp.amount)})?'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white),
                                  onPressed: () => Navigator.pop(c, true),
                                  child: const Text('Delete'),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            try {
                              await context.read<OperationsProvider>().deleteExpense(exp.id);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Expense deleted successfully'), backgroundColor: AppColors.success),
                                );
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
                      ),
                    ],
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }

  Widget _categoryChip({
    required String label,
    required bool isSelected,
    required VoidCallback onSelected,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: AppColors.primary,
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : AppColors.textPrimary,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        fontSize: 11.5,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      onSelected: (_) => onSelected(),
    );
  }
}
