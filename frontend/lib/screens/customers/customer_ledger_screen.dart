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
import '../../widgets/currency_text.dart';

class CustomerLedgerScreen extends StatefulWidget {
  final String? customerId;

  const CustomerLedgerScreen({super.key, this.customerId});

  @override
  State<CustomerLedgerScreen> createState() => _CustomerLedgerScreenState();
}

class _CustomerLedgerScreenState extends State<CustomerLedgerScreen> {
  String? _selectedCustomerId;
  List<CustomerLedgerModel> _entries = [];
  bool _isLoading = false;
  String? _errorMessage;
  final TextEditingController _customerSearchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedCustomerId = widget.customerId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialData();
    });
  }

  @override
  void dispose() {
    _customerSearchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    final custProvider = context.read<CustomerProvider>();
    if (custProvider.customers.isEmpty) {
      await custProvider.loadCustomers();
    }
    if (custProvider.customers.isNotEmpty && _selectedCustomerId == null) {
      _selectedCustomerId = custProvider.customers.first.id;
    }
    _syncSearchControllerText();
    if (_selectedCustomerId != null) {
      await _loadLedger();
    }
  }

  void _syncSearchControllerText() {
    if (_selectedCustomerId != null) {
      final custProvider = context.read<CustomerProvider>();
      final matched = custProvider.customers
          .cast<CustomerModel?>()
          .firstWhere((c) => c?.id == _selectedCustomerId, orElse: () => null);
      if (matched != null) {
        _customerSearchController.text =
            '${matched.name} (${matched.customerCode})';
      }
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
    final customerProvider = context.watch<CustomerProvider>();
    final customers = customerProvider.customers;
    CustomerModel? selectedCustomer;
    try {
      selectedCustomer = customers
          .cast<CustomerModel?>()
          .firstWhere((c) => c?.id == _selectedCustomerId, orElse: () => null);
    } catch (_) {}

    double totalDebit = 0.0;
    double totalCredit = 0.0;
    for (final e in _entries) {
      totalDebit += e.debit;
      totalCredit += e.credit;
    }
    final netOutstanding =
        selectedCustomer?.outstanding ?? (totalDebit - totalCredit);

    return ResponsiveScaffold(
      title: 'Customer Khata & Ledger',
      currentRoute: '/customer-ledger',
      body: Column(
        children: [
          // 1. Searchable Customer Selector Toolbar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Autocomplete<CustomerModel>(
                    displayStringForOption: (c) =>
                        '${c.name} (${c.customerCode})',
                    optionsBuilder: (TextEditingValue textEditingValue) {
                      final query = textEditingValue.text.trim().toLowerCase();
                      if (query.isEmpty) {
                        return customers.take(30);
                      }
                      return customers.where((c) {
                        return c.name.toLowerCase().contains(query) ||
                            c.customerCode.toLowerCase().contains(query) ||
                            (c.phone != null && c.phone!.contains(query));
                      }).take(30);
                    },
                    fieldViewBuilder:
                        (context, controller, focusNode, onFieldSubmitted) {
                      if (_selectedCustomerId != null &&
                          controller.text.isEmpty &&
                          selectedCustomer != null) {
                        controller.text =
                            '${selectedCustomer.name} (${selectedCustomer.customerCode})';
                      }

                      return TextField(
                        controller: controller,
                        focusNode: focusNode,
                        decoration: InputDecoration(
                          labelText: 'Search Customer (Name, Phone, Code)',
                          hintText: 'Type customer name or mobile number...',
                          prefixIcon: const Icon(
                            Icons.person_search_outlined,
                            color: AppColors.primary,
                          ),
                          suffixIcon: controller.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 18),
                                  onPressed: () {
                                    controller.clear();
                                    setState(() {
                                      _selectedCustomerId = null;
                                      _entries = [];
                                    });
                                  },
                                )
                              : null,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide:
                                const BorderSide(color: AppColors.border),
                          ),
                        ),
                      );
                    },
                    optionsViewBuilder: (context, onSelected, options) {
                      return Align(
                        alignment: Alignment.topLeft,
                        child: Material(
                          elevation: 6,
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            width: 380,
                            constraints: const BoxConstraints(maxHeight: 280),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: ListView.separated(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              itemCount: options.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final c = options.elementAt(index);
                                final cDue = c.outstanding > 0.01;
                                final cAdvance = c.outstanding < -0.01;
                                final balText = cDue
                                    ? 'Due: -${Formatters.currency(c.outstanding.abs())}'
                                    : cAdvance
                                    ? 'Advance: ${Formatters.currency(c.outstanding.abs())}'
                                    : 'Settled';

                                return ListTile(
                                  dense: true,
                                  leading: CircleAvatar(
                                    radius: 14,
                                    backgroundColor:
                                        AppColors.primary.withValues(alpha: 0.1),
                                    child: Text(
                                      c.name.isNotEmpty
                                          ? c.name[0].toUpperCase()
                                          : 'C',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                  title: Text(
                                    c.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Text(
                                    '${c.customerCode}${c.phone != null && c.phone!.isNotEmpty && c.phone != '0' ? ' • ${c.phone}' : ''}',
                                    style: const TextStyle(fontSize: 11.5),
                                  ),
                                  trailing: Text(
                                    balText,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                      color: cDue
                                          ? AppColors.danger
                                          : cAdvance
                                          ? AppColors.success
                                          : AppColors.textMuted,
                                    ),
                                  ),
                                  onTap: () {
                                    onSelected(c);
                                    setState(() {
                                      _selectedCustomerId = c.id;
                                    });
                                    _loadLedger();
                                  },
                                );
                              },
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  tooltip: 'Refresh Ledger',
                  icon: const Icon(Icons.refresh, color: AppColors.primary),
                  onPressed: _loadLedger,
                ),
              ],
            ),
          ),

          // 2. Customer Statement Header Card
          if (selectedCustomer != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: const BoxDecoration(
                color: Color(0xFFF8FAFC),
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isNarrow = constraints.maxWidth < 750;

                  final cust = selectedCustomer!;
                  final customerInfo = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            cust.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              cust.customerCode.isNotEmpty
                                  ? cust.customerCode
                                  : 'CUST',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Phone: ${cust.phone ?? '-'} • Type: ${cust.customerType ?? 'General'}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  );

                  final summaryTiles = Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _buildSummaryTile(
                        'Total Invoiced',
                        Formatters.currency(totalDebit),
                        AppColors.textPrimary,
                      ),
                      _buildSummaryTile(
                        'Total Received',
                        Formatters.currency(totalCredit),
                        AppColors.textPrimary,
                      ),
                      _buildSummaryTile(
                        'Net Balance',
                        Formatters.currencyDrCr(netOutstanding),
                        AppColors.textPrimary,
                        isBold: true,
                        isHighlight: true,
                      ),
                    ],
                  );

                  if (isNarrow) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        customerInfo,
                        const SizedBox(height: 10),
                        summaryTiles,
                      ],
                    );
                  }

                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: customerInfo),
                      summaryTiles,
                    ],
                  );
                },
              ),
            ),

          // 3. Accounting Statement / Ledger Table
          Expanded(
            child: _isLoading
                ? const LoadingIndicator(
                    message: 'Loading customer statement & transactions...',
                  )
                : _errorMessage != null
                ? ErrorStateWidget(
                    message: _errorMessage!,
                    onRetry: _loadLedger,
                  )
                : _selectedCustomerId == null
                ? const EmptyStateWidget(
                    icon: Icons.person_search_outlined,
                    title: 'Select a Customer Account',
                    subtitle:
                        'Search and select any customer account above to view their statement.',
                  )
                : _entries.isEmpty
                ? RefreshIndicator(
                    onRefresh: _loadLedger,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(
                          height: 350,
                          child: EmptyStateWidget(
                            icon: Icons.history_edu_outlined,
                            title: 'No Ledger Entries',
                            subtitle:
                                'Transactions, invoices, and payment receipts will appear here.',
                          ),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadLedger,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      children: [
                        _buildStatementTable(_entries),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryTile(
    String label,
    String value,
    Color valueColor, {
    bool isBold = false,
    bool isHighlight = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isHighlight
            ? valueColor.withValues(alpha: 0.08)
            : Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isHighlight
              ? valueColor.withValues(alpha: 0.3)
              : AppColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.bold,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  /// Authentic accounting statement format (100% width responsive)
  Widget _buildStatementTable(List<CustomerLedgerModel> entries) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 700;

        final tableContent = Container(
          width: isNarrow ? 700 : constraints.maxWidth,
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
          child: Column(
            children: [
              // Table Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: const BoxDecoration(
                  color: Color(0xFF1E293B),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(9)),
                ),
                child: const Row(
                  children: [
                    SizedBox(
                      width: 90,
                      child: Text(
                        'DATE',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 11.5,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 80,
                      child: Text(
                        'TYPE',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 11.5,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        'PARTICULARS / DESCRIPTION',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 11.5,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 100,
                      child: Text(
                        'DEBIT (+)',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 11.5,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 100,
                      child: Text(
                        'CREDIT (-)',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 11.5,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 130,
                      child: Text(
                        'NET BALANCE',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 11.5,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

          // Table Rows
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: entries.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = entries[index];
                final isDebit = item.debit > 0;

              return Container(
                color: index % 2 == 0 ? Colors.white : const Color(0xFFFBFDFF),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    // 1. Date
                    SizedBox(
                      width: 90,
                      child: Text(
                        Formatters.formatDate(item.transactionDate),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),

                    // 2. Type Pill
                    SizedBox(
                      width: 80,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isDebit
                                ? AppColors.danger.withValues(alpha: 0.1)
                                : AppColors.success.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            item.transactionType.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: isDebit
                                  ? AppColors.danger
                                  : AppColors.success,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // 3. Description
                    Expanded(
                      flex: 3,
                      child: Text(
                        item.description,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),

                    // 4. Debit (+)
                    SizedBox(
                      width: 100,
                      child: Text(
                        item.debit > 0
                            ? Formatters.currency(item.debit)
                            : '—',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: item.debit > 0
                              ? FontWeight.w700
                              : FontWeight.normal,
                          color: item.debit > 0
                              ? AppColors.danger
                              : AppColors.textMuted,
                        ),
                      ),
                    ),

                    // 5. Credit (-)
                    SizedBox(
                      width: 100,
                      child: Text(
                        item.credit > 0
                            ? Formatters.currency(item.credit)
                            : '—',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: item.credit > 0
                              ? FontWeight.w700
                              : FontWeight.normal,
                          color: item.credit > 0
                              ? AppColors.success
                              : AppColors.textMuted,
                        ),
                      ),
                    ),

                    // 6. Running Balance
                    SizedBox(
                      width: 130,
                      child: CurrencyText(
                        Formatters.currencyDrCr(item.runningBalance),
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );

    if (isNarrow) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: tableContent,
      );
    }

    return tableContent;
  },
);
}
}
