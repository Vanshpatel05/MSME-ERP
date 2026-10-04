import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/customer_ledger_model.dart';
import '../../models/customer_model.dart';
import '../../providers/customer_provider.dart';
import '../../repositories/customer_repository.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/responsive_scaffold.dart';

class CustomerLedgerScreen extends StatefulWidget {
  const CustomerLedgerScreen({super.key});

  @override
  State<CustomerLedgerScreen> createState() => _CustomerLedgerScreenState();
}

class _CustomerLedgerScreenState extends State<CustomerLedgerScreen> {
  String? _selectedCustomerId;
  List<CustomerLedgerModel> _entries = [];
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialData();
    });
  }

  Future<void> _loadInitialData() async {
    final custProvider = context.read<CustomerProvider>();
    if (custProvider.customers.isEmpty) {
      await custProvider.loadCustomers();
    }
    if (custProvider.customers.isNotEmpty && _selectedCustomerId == null) {
      _selectedCustomerId = custProvider.customers.first.id;
    }
    if (_selectedCustomerId != null) {
      await _loadLedger();
    }
  }

  Future<void> _loadLedger() async {
    if (_selectedCustomerId == null) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final repo = context.read<CustomerRepository>();
      final ledger = await repo.getCustomerLedger(_selectedCustomerId!);
      if (!mounted) return;
      setState(() {
        _entries = ledger;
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

  @override
  Widget build(BuildContext context) {
    final customers = context.watch<CustomerProvider>().customers;
    CustomerModel? selectedCustomer;
    try {
      selectedCustomer = customers.firstWhere((c) => c.id == _selectedCustomerId);
    } catch (_) {}

    double totalDebit = 0.0;
    double totalCredit = 0.0;
    for (final e in _entries) {
      totalDebit += e.debit;
      totalCredit += e.credit;
    }
    final netOutstanding = selectedCustomer?.outstanding ?? (totalDebit - totalCredit);

    return ResponsiveScaffold(
      title: 'Customer Khata & Ledger',
      currentRoute: '/customer-ledger',
      body: Column(
        children: [
          // Customer Picker Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedCustomerId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Select Customer Account',
                      prefixIcon: Icon(Icons.person_search_outlined),
                      isDense: true,
                    ),
                    items: customers.map((c) {
                      return DropdownMenuItem(
                        value: c.id,
                        child: Text(
                          '${c.name} (${c.customerCode}) • Outstanding: ${Formatters.currency(c.outstanding)}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null && val != _selectedCustomerId) {
                        setState(() => _selectedCustomerId = val);
                        _loadLedger();
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                IconButton(
                  tooltip: 'Refresh Ledger',
                  icon: const Icon(Icons.refresh),
                  onPressed: _loadLedger,
                ),
              ],
            ),
          ),

          // Summary KPI Strip
          if (selectedCustomer != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              color: const Color(0xFFF8FAFC),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isSmall = constraints.maxWidth < 650;
                  return isSmall
                      ? Column(
                          children: [
                            _buildKpiCard('Total Invoiced (Debits)', totalDebit, AppColors.textPrimary),
                            const SizedBox(height: 8),
                            _buildKpiCard('Total Received (Credits)', totalCredit, AppColors.success),
                            const SizedBox(height: 8),
                            _buildKpiCard('Net Khata Balance', netOutstanding, AppColors.primary, isBold: true),
                          ],
                        )
                      : Row(
                          children: [
                            Expanded(
                              child: _buildKpiCard('Total Invoiced (Debits)', totalDebit, AppColors.textPrimary),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildKpiCard('Total Received (Credits)', totalCredit, AppColors.success),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildKpiCard('Net Khata Balance', netOutstanding, AppColors.primary, isBold: true),
                            ),
                          ],
                        );
                },
              ),
            ),

          // Ledger Table
          Expanded(
            child: _isLoading
                ? const LoadingIndicator(message: 'Loading customer ledger...')
                : _errorMessage != null
                    ? ErrorStateWidget(
                        message: _errorMessage!,
                        onRetry: _loadLedger,
                      )
                    : _entries.isEmpty
                        ? const EmptyStateWidget(
                            title: 'No Ledger Entries',
                            subtitle: 'Transactions and payments will appear here as sales occur.',
                          )
                        : SingleChildScrollView(
                            padding: const EdgeInsets.all(20),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(minWidth: 700),
                                  child: DataTable(
                                    headingRowColor: WidgetStateProperty.all(const Color(0xFFF1F5F9)),
                                    columns: const [
                                      DataColumn(label: Text('DATE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                                      DataColumn(label: Text('TYPE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                                      DataColumn(label: Text('DESCRIPTION / REF', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                                      DataColumn(label: Text('DEBIT (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)), numeric: true),
                                      DataColumn(label: Text('CREDIT (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)), numeric: true),
                                      DataColumn(label: Text('RUNNING BALANCE (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)), numeric: true),
                                    ],
                                    rows: _entries.map((entry) {
                                      final isDebit = entry.debit > 0;
                                      return DataRow(
                                        cells: [
                                          DataCell(Text(Formatters.formatDate(entry.transactionDate), style: const TextStyle(fontSize: 12.5))),
                                          DataCell(
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                              decoration: BoxDecoration(
                                                color: isDebit ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7),
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                entry.transactionType.toUpperCase(),
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.bold,
                                                  color: isDebit ? const Color(0xFF991B1B) : const Color(0xFF166534),
                                                ),
                                              ),
                                            ),
                                          ),
                                          DataCell(Text(entry.description, style: const TextStyle(fontSize: 12.5))),
                                          DataCell(Text(entry.debit > 0 ? Formatters.currency(entry.debit) : '—', style: const TextStyle(fontSize: 12.5))),
                                          DataCell(Text(entry.credit > 0 ? Formatters.currency(entry.credit) : '—', style: const TextStyle(fontSize: 12.5, color: AppColors.success))),
                                          DataCell(
                                            Text(
                                              Formatters.currency(entry.runningBalance),
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.bold,
                                                color: entry.runningBalance > 0 ? AppColors.primary : AppColors.success,
                                              ),
                                            ),
                                          ),
                                        ],
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ),
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiCard(String label, double amount, Color color, {bool isBold = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          Text(
            Formatters.currency(amount),
            style: TextStyle(
              fontSize: 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
