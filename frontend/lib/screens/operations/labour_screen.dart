import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/labour_model.dart';
import '../../providers/operations_provider.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/responsive_scaffold.dart';
import '../../widgets/currency_text.dart';

class LabourScreen extends StatefulWidget {
  const LabourScreen({super.key});

  @override
  State<LabourScreen> createState() => _LabourScreenState();
}

class _LabourScreenState extends State<LabourScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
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
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final ops = context.read<OperationsProvider>();
    await ops.loadLabours(branchId: null);
    await ops.loadLabourTransactions();
    if (mounted) {
      setState(() {});
    }
  }

  void _showNewLabourDialog() {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final typeController = TextEditingController(text: 'Loading / Unloading');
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
                Icon(Icons.engineering_outlined, color: AppColors.primary),
                SizedBox(width: 8),
                Text(
                  'Add Labour Worker',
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
                      TextFormField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          labelText: 'Worker Name *',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 14),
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
                        validator: (v) {
                          if (v != null &&
                              v.trim().isNotEmpty &&
                              v.trim().length != 10) {
                            return 'Must be 10 digits';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: typeController,
                        decoration: const InputDecoration(
                          labelText: 'Role / Labour Type *',
                          hintText: 'e.g. Loading / Unloading, Driver, Helper',
                          prefixIcon: Icon(Icons.work_outline),
                        ),
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: notesController,
                        decoration: const InputDecoration(
                          labelText: 'Notes / Remarks (Optional)',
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
              ElevatedButton.icon(
                onPressed: isSaving
                    ? null
                    : () async {
                        if (formKey.currentState?.validate() ?? false) {
                          setDialogState(() => isSaving = true);
                          try {
                            await context.read<OperationsProvider>().createLabour(
                                  branchId: '',
                                  name: nameController.text.trim(),
                                  phone: phoneController.text.trim().isEmpty
                                      ? null
                                      : phoneController.text.trim(),
                                  labourType: typeController.text.trim().isEmpty
                                      ? 'General'
                                      : typeController.text.trim(),
                                  dailyRate: 0.0,
                                  notes: notesController.text.trim().isEmpty
                                      ? null
                                      : notesController.text.trim(),
                                );
                            if (mounted) {
                              Navigator.of(dialogCtx).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Labour worker added successfully'),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                              _loadData();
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
                label: Text(isSaving ? 'Saving...' : 'Add Worker'),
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

  void _showRecordTransactionDialog({LabourModel? preSelectedLabour, String? defaultType}) {
    final formKey = GlobalKey<FormState>();
    final ops = context.read<OperationsProvider>();
    final labours = ops.labours;

    if (labours.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one labour worker first.'),
          backgroundColor: AppColors.warning,
        ),
      );
      _showNewLabourDialog();
      return;
    }

    String? selectedLabourId = preSelectedLabour?.id ?? labours.first.id;
    String selectedType = defaultType ?? 'earning';
    final amountController = TextEditingController();
    final notesController = TextEditingController();
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final isWithdrawal = selectedType == 'withdrawal';

          return AlertDialog(
            title: Row(
              children: [
                Icon(
                  isWithdrawal ? Icons.arrow_outward : Icons.add_card,
                  color: isWithdrawal ? AppColors.danger : AppColors.success,
                ),
                const SizedBox(width: 8),
                Text(
                  isWithdrawal ? 'Record Cash Withdrawal' : 'Credit Daily Wage',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                ),
              ],
            ),
            content: SizedBox(
              width: 440,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                        value: selectedLabourId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Worker *',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        items: labours
                            .map(
                              (l) => DropdownMenuItem(
                                value: l.id,
                                child: Text(l.name, overflow: TextOverflow.ellipsis),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setDialogState(() => selectedLabourId = v),
                        validator: (v) => v == null ? 'Select worker' : null,
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        value: selectedType,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Action *',
                          prefixIcon: Icon(Icons.swap_horiz),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'earning',
                            child: Text('Credit Wage'),
                          ),
                          DropdownMenuItem(
                            value: 'withdrawal',
                            child: Text('Withdrawal'),
                          ),
                        ],
                        onChanged: (v) => setDialogState(
                          () => selectedType = v ?? 'earning',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: amountController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: isWithdrawal ? 'Withdrawal Amount (₹) *' : 'Wage Amount (₹) *',
                          prefixIcon: const Icon(Icons.currency_rupee),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Enter amount';
                          final val = double.tryParse(v.trim());
                          if (val == null || val <= 0) return 'Must be greater than 0';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: notesController,
                        decoration: InputDecoration(
                          labelText: isWithdrawal ? 'Reason / Memo (Optional)' : 'Work Description (Optional)',
                          prefixIcon: const Icon(Icons.notes),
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
              ElevatedButton.icon(
                onPressed: isSaving
                    ? null
                    : () async {
                        if (formKey.currentState?.validate() ?? false) {
                          setDialogState(() => isSaving = true);
                          try {
                            await ops.createLabourTransaction(
                              labourId: selectedLabourId!,
                              transactionDate: DateTime.now(),
                              transactionType: selectedType,
                              amount: double.parse(
                                amountController.text.trim(),
                              ),
                              notes: notesController.text.trim().isEmpty
                                  ? null
                                  : notesController.text.trim(),
                            );
                            if (mounted) {
                              Navigator.of(dialogCtx).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isWithdrawal
                                        ? 'Withdrawal paid & recorded in expenses'
                                        : 'Daily wage credited to worker account',
                                  ),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                              _loadData();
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
                label: Text(isSaving ? 'Saving...' : isWithdrawal ? 'Pay Withdrawal' : 'Credit Wage'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isWithdrawal ? AppColors.danger : const Color(0xFFF97316),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showWorkerStatementDialog(LabourModel labour) {
    final ops = context.read<OperationsProvider>();
    final workerTx = ops.labourTransactions
        .where((t) => t.labourId == labour.id || t.labour?.id == labour.id)
        .toList()
      ..sort((a, b) => a.transactionDate.compareTo(b.transactionDate));

    double runningBal = 0.0;
    final statementEntries = <Map<String, dynamic>>[];
    for (final t in workerTx) {
      final isEarning = t.transactionType.toLowerCase() == 'earning';
      if (isEarning) {
        runningBal += t.amount;
      } else {
        runningBal -= t.amount;
      }
      statementEntries.add({
        'id': t.id,
        'date': t.transactionDate,
        'type': isEarning ? 'CREDIT' : 'WITHDRAWAL',
        'earned': isEarning ? t.amount : 0.0,
        'withdrawn': !isEarning ? t.amount : 0.0,
        'balance': runningBal,
      });
    }

    final isOwed = labour.currentBalance > 0.01;

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
        titlePadding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(Icons.receipt_long, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    labour.name,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  Text(
                    '${labour.labourType}${labour.phone != null && labour.phone!.isNotEmpty ? ' • 📞 ${labour.phone}' : ''}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: isOwed ? AppColors.danger.withValues(alpha: 0.08) : AppColors.success.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: isOwed ? AppColors.danger.withValues(alpha: 0.3) : AppColors.success.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Balance',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  CurrencyText(
                    labour.currentBalance < -0.01
                        ? '-${Formatters.currency(labour.currentBalance.abs())}'
                        : Formatters.currency(labour.currentBalance),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: labour.currentBalance >= 0
                          ? AppColors.success
                          : AppColors.danger,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 580,
          height: 380,
          child: statementEntries.isEmpty
              ? const Center(
                  child: Text(
                    'No wage or withdrawal transactions recorded for this worker yet.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              : SingleChildScrollView(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor: WidgetStateProperty.all(const Color(0xFF1E293B)),
                      headingTextStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.white),
                      columns: const [
                        DataColumn(label: Text('DATE')),
                        DataColumn(label: Text('TYPE')),
                        DataColumn(label: Text('CREDIT (+)'), numeric: true),
                        DataColumn(label: Text('PAID (-)'), numeric: true),
                        DataColumn(label: Text('BALANCE'), numeric: true),
                        DataColumn(label: Text('ACTION')),
                      ],
                      rows: statementEntries.map((row) {
                        final isEarned = (row['earned'] as double) > 0;
                        final bal = row['balance'] as double;
                        final txId = row['id'].toString();

                        return DataRow(
                          cells: [
                            DataCell(Text(Formatters.formatDate(row['date'] as DateTime), style: const TextStyle(fontSize: 12))),
                            DataCell(
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isEarned ? AppColors.success.withValues(alpha: 0.1) : AppColors.danger.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  row['type'].toString(),
                                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isEarned ? AppColors.success : AppColors.danger),
                                ),
                              ),
                            ),
                            DataCell(
                              Text(
                                isEarned ? Formatters.currency(row['earned'] as double) : '—',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.success),
                              ),
                            ),
                            DataCell(
                              Text(
                                !isEarned ? Formatters.currency(row['withdrawn'] as double) : '—',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.danger),
                              ),
                            ),
                            DataCell(
                              CurrencyText(
                                bal < -0.01
                                    ? '-${Formatters.currency(bal.abs())}'
                                    : Formatters.currency(bal),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: bal >= 0
                                      ? AppColors.success
                                      : AppColors.danger,
                                ),
                              ),
                            ),
                            DataCell(
                              IconButton(
                                icon: const Icon(Icons.delete_outline, size: 16, color: AppColors.danger),
                                tooltip: 'Delete entry',
                                onPressed: () async {
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (c) => AlertDialog(
                                      title: const Text('Delete Transaction'),
                                      content: const Text('Are you sure you want to delete this labour entry?'),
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
                                      await ops.deleteLabourTransaction(txId);
                                      if (dialogCtx.mounted) {
                                        Navigator.of(dialogCtx).pop();
                                      }
                                      _loadData();
                                    } catch (e) {
                                      if (mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('Delete failed: $e'), backgroundColor: AppColors.danger),
                                        );
                                      }
                                    }
                                  }
                                },
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ),
        ),
        actions: [
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(dialogCtx).pop();
              _showRecordTransactionDialog(preSelectedLabour: labour);
            },
            icon: const Icon(Icons.swap_horiz, size: 16),
            label: const Text('Record Wage / Payout'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF97316),
              foregroundColor: Colors.white,
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ops = context.watch<OperationsProvider>();

    final addWorkerBtn = OutlinedButton.icon(
      onPressed: _showNewLabourDialog,
      icon: const Icon(Icons.person_add, size: 16),
      label: const Text('Add Worker'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        side: const BorderSide(color: AppColors.border),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      ),
    );

    final recordTxBtn = ElevatedButton.icon(
      onPressed: () => _showRecordTransactionDialog(),
      icon: const Icon(Icons.swap_horiz, size: 17),
      label: const Text('Record Wage / Payout'),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFFF97316),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );

    return ResponsiveScaffold(
      title: 'Labour Workforce',
      currentRoute: '/labour',
      body: Column(
        children: [
          // Toolbar Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isNarrow = constraints.maxWidth < 750;

                final searchField = TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search workers by name or role...',
                    prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.textMuted),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () => _searchController.clear(),
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: AppColors.border),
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
                          Expanded(child: addWorkerBtn),
                          const SizedBox(width: 8),
                          Expanded(child: recordTxBtn),
                        ],
                      ),
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: searchField),
                    const SizedBox(width: 14),
                    addWorkerBtn,
                    const SizedBox(width: 10),
                    recordTxBtn,
                  ],
                );
              },
            ),
          ),

          // Tabs: Team List & Full Transaction History
          Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelPadding: const EdgeInsets.symmetric(horizontal: 16),
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.primary,
              indicatorWeight: 3,
              tabs: [
                Tab(
                  text: 'Workers (${ops.labours.length})',
                  icon: const Icon(Icons.engineering_outlined, size: 18),
                ),
                Tab(
                  text: 'Transactions Log (${ops.labourTransactions.length})',
                  icon: const Icon(Icons.history_outlined, size: 18),
                ),
              ],
            ),
          ),

          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildLabourList(ops),
                _buildTransactionsList(ops),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabourList(OperationsProvider ops) {
    if (ops.isLoading && ops.labours.isEmpty) {
      return const LoadingIndicator(message: 'Loading labour workforce...');
    }

    if (ops.labours.isEmpty) {
      return RefreshIndicator(
        onRefresh: () async => _loadData(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: 400,
              child: EmptyStateWidget(
                icon: Icons.engineering_outlined,
                title: 'No Labour Workers Registered',
                subtitle: 'Add workers to track daily wages earned and cash payouts.',
                actionLabel: 'Add Worker',
                onAction: _showNewLabourDialog,
              ),
            ),
          ],
        ),
      );
    }

    final rawLabours = ops.labours;
    final labours = _searchQuery.isEmpty
        ? rawLabours
        : rawLabours
            .where(
              (l) =>
                  l.name.toLowerCase().contains(_searchQuery) ||
                  l.labourType.toLowerCase().contains(_searchQuery) ||
                  (l.phone != null && l.phone!.contains(_searchQuery)),
            )
            .toList();

    return RefreshIndicator(
      onRefresh: () async => _loadData(),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: labours.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final l = labours[index];

          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
              boxShadow: const [
                BoxShadow(color: Color(0x02000000), blurRadius: 4, offset: Offset(0, 1)),
              ],
            ),
            child: InkWell(
              onTap: () => _showWorkerStatementDialog(l),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                    child: Text(
                      l.name.isNotEmpty ? l.name[0].toUpperCase() : 'W',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 16),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.name,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Wrap(
                          spacing: 8,
                          runSpacing: 2,
                          children: [
                            Text(
                              l.labourType,
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                            ),
                            if (l.phone != null && l.phone!.isNotEmpty)
                              Text('• 📞 ${l.phone}', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'Balance',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      CurrencyText(
                        l.currentBalance < -0.01
                            ? '-${Formatters.currency(l.currentBalance.abs())}'
                            : Formatters.currency(l.currentBalance),
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15.5,
                          color: l.currentBalance >= 0
                              ? AppColors.success
                              : AppColors.danger,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward_ios, size: 13, color: AppColors.textMuted),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTransactionsList(OperationsProvider ops) {
    if (ops.isLoading && ops.labourTransactions.isEmpty) {
      return const LoadingIndicator(message: 'Loading labour transactions...');
    }

    if (ops.labourTransactions.isEmpty) {
      return RefreshIndicator(
        onRefresh: () async => _loadData(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: 400,
              child: EmptyStateWidget(
                icon: Icons.receipt_long_outlined,
                title: 'No Transactions Found',
                subtitle: 'Record daily labour wage credits or cash payouts.',
                actionLabel: 'Record Wage / Payout',
                onAction: () => _showRecordTransactionDialog(),
              ),
            ),
          ],
        ),
      );
    }

    final rawTx = ops.labourTransactions;
    final transactions = _searchQuery.isEmpty
        ? rawTx
        : rawTx
            .where(
              (t) =>
                  (t.labour?.name.toLowerCase().contains(_searchQuery) ?? false) ||
                  t.transactionType.toLowerCase().contains(_searchQuery) ||
                  (t.notes != null && t.notes!.toLowerCase().contains(_searchQuery)),
            )
            .toList();

    return RefreshIndicator(
      onRefresh: () async => _loadData(),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: transactions.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final tx = transactions[index];
          final isWithdrawal = tx.transactionType.toLowerCase() == 'withdrawal';

          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isWithdrawal ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    isWithdrawal ? Icons.arrow_outward : Icons.add_card,
                    color: isWithdrawal ? AppColors.danger : AppColors.success,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tx.labour?.name ?? 'Labour Worker',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${Formatters.formatDateTime(tx.transactionDate)} • ${isWithdrawal ? 'WITHDRAWAL' : 'CREDIT'}${tx.notes != null && tx.notes!.isNotEmpty ? ' • ${tx.notes}' : ''}',
                        style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                CurrencyText(
                  Formatters.currency(tx.amount),
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                    color: isWithdrawal ? AppColors.danger : AppColors.success,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
                  tooltip: 'Delete transaction',
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text('Delete Transaction'),
                        content: const Text('Are you sure you want to delete this labour transaction?'),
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
                        await ops.deleteLabourTransaction(tx.id);
                        _loadData();
                      } catch (e) {
                        if (mounted) {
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
        },
      ),
    );
  }
}
