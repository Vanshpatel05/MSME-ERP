import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/customer_ledger_model.dart';
import '../../models/customer_model.dart';
import '../../models/customer_site_model.dart';
import '../../models/payment_model.dart';
import '../../models/sale_model.dart';
import '../../providers/branch_provider.dart';
import '../../providers/customer_provider.dart';
import '../../repositories/payment_repository.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/responsive_scaffold.dart';
import '../../widgets/responsive_field_row.dart';
import '../../widgets/responsive_dialog_title.dart';
import '../../widgets/currency_text.dart';

class CustomerDetailScreen extends StatefulWidget {
  final String customerId;

  const CustomerDetailScreen({super.key, required this.customerId});

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshData();
    });
  }

  Future<void> _refreshData() async {
    await context.read<CustomerProvider>().loadCustomerDetail(widget.customerId);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _showReceivePaymentDialog(
    CustomerModel customer, {
    String? initialSiteId,
  }) async {
    final formKey = GlobalKey<FormState>();
    final customerSites = context.read<CustomerProvider>().customerSites;
    String? selectedSiteId = initialSiteId;

    double initialAmount = customer.currentBalance > 0
        ? customer.currentBalance
        : 0.0;
    if (initialSiteId != null) {
      final matchedSite = customerSites.cast<CustomerSiteModel?>().firstWhere(
            (s) => s?.id == initialSiteId,
            orElse: () => null,
          );
      if (matchedSite != null && matchedSite.outstanding > 0) {
        initialAmount = matchedSite.outstanding;
      }
    }

    final amountController = TextEditingController(
      text: initialAmount > 0 ? initialAmount.toStringAsFixed(2) : '',
    );
    final referenceController = TextEditingController();
    final notesController = TextEditingController();
    String selectedMode = 'cash';
    bool isSaving = false;

    final branchProvider = context.read<BranchProvider>();
    final branches = branchProvider.branches;
    String selectedBranchId =
        branchProvider.selectedBranchId != null &&
            branchProvider.selectedBranchId != 'all'
        ? branchProvider.selectedBranchId!
        : (branches.isNotEmpty ? branches.first.id : '');

    final hasDue = customer.currentBalance > 0.01;
    final inCredit = customer.currentBalance < -0.01;

    final recorded = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: ResponsiveDialogTitle(
              icon: Icons.payment_outlined,
              iconColor: AppColors.success,
              title: 'Receive Payment - ${customer.name}',
            ),
            content: SizedBox(
              width: 480,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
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
                            Text(
                              hasDue
                                  ? 'Current Outstanding:'
                                  : inCredit
                                  ? 'Advance Balance:'
                                  : 'Current Balance:',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            CurrencyText(
                              hasDue
                                  ? '-${Formatters.currency(customer.currentBalance.abs())}'
                                  : Formatters.currency(customer.currentBalance.abs()),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: hasDue
                                    ? AppColors.danger
                                    : AppColors.success,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (customerSites.isNotEmpty) ...[
                        DropdownButtonFormField<String?>(
                          value: selectedSiteId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Allocate to Site (Optional)',
                            prefixIcon: Icon(Icons.location_city_outlined),
                            isDense: true,
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('General / Customer Account'),
                            ),
                            ...customerSites.map((site) {
                              final siteDue = site.outstanding > 0.01;
                              final dueText = siteDue
                                  ? ' • Due: -${Formatters.currency(site.outstanding.abs())}'
                                  : ' • Settled';
                              return DropdownMenuItem<String?>(
                                value: site.id,
                                child: Text(
                                  '${site.siteName} (${site.siteCode})$dueText',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }),
                          ],
                          onChanged: (val) {
                            setDialogState(() {
                              selectedSiteId = val;
                              if (val != null) {
                                final s = customerSites
                                    .cast<CustomerSiteModel?>()
                                    .firstWhere(
                                      (site) => site?.id == val,
                                      orElse: () => null,
                                    );
                                if (s != null && s.outstanding > 0) {
                                  amountController.text =
                                      s.outstanding.toStringAsFixed(2);
                                }
                              }
                            });
                          },
                        ),
                        const SizedBox(height: 14),
                      ],
                      TextFormField(
                        controller: amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Amount (₹) *',
                          hintText: hasDue
                              ? 'Enter payment amount'
                              : 'Enter advance amount',
                          prefixIcon: const Icon(Icons.currency_rupee),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Enter amount';
                          }
                          final num = double.tryParse(val.trim());
                          if (num == null || num <= 0) {
                            return 'Must be greater than 0';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      ResponsiveFieldRow(
                        fields: [
                          DropdownButtonFormField<String>(
                            value: selectedMode,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Payment Mode *',
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'cash',
                                child: Text('Cash'),
                              ),
                              DropdownMenuItem(
                                value: 'upi',
                                child: Text('UPI / QR'),
                              ),
                              DropdownMenuItem(
                                value: 'bank',
                                child: Text('Bank Transfer / Cheque'),
                              ),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setDialogState(() => selectedMode = val);
                              }
                            },
                          ),
                          DropdownButtonFormField<String>(
                            value: selectedBranchId.isNotEmpty
                                ? selectedBranchId
                                : null,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Branch *',
                            ),
                            items: branches.map((b) {
                              return DropdownMenuItem(
                                value: b.id,
                                child: Text(b.code),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setDialogState(() => selectedBranchId = val);
                              }
                            },
                            validator: (val) =>
                                val == null ? 'Select branch' : null,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: referenceController,
                        decoration: const InputDecoration(
                          labelText: 'Reference / UTR / Cheque No.',
                          prefixIcon: Icon(Icons.confirmation_number_outlined),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: notesController,
                        decoration: const InputDecoration(
                          labelText: 'Notes',
                          prefixIcon: Icon(Icons.notes_outlined),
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
                            final paymentRepo = context
                                .read<PaymentRepository>();
                            await paymentRepo.createPayment(
                              customerId: customer.id,
                              siteId: selectedSiteId,
                              branchId: selectedBranchId,
                              amount: double.parse(
                                amountController.text.trim(),
                              ),
                              paymentMode: selectedMode,
                              paymentDate: DateTime.now(),
                              referenceNumber:
                                  referenceController.text.trim().isEmpty
                                  ? null
                                  : referenceController.text.trim(),
                              notes: notesController.text.trim().isEmpty
                                  ? null
                                  : notesController.text.trim(),
                            );
                            if (mounted) {
                              Navigator.of(dialogCtx).pop(true);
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
                label: Text(isSaving ? 'Processing...' : 'Record Payment'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                ),
              ),
            ],
          );
        },
      ),
    );

    if (recorded == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Payment recorded and ledger updated successfully',
          ),
          backgroundColor: AppColors.success,
        ),
      );
      context
          .read<CustomerProvider>()
          .loadCustomerDetail(customer.id);
    }
  }

  Future<void> _showAddSiteDialog(CustomerModel customer) async {
    final added = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => _CustomerDetailAddSiteDialog(
        customerId: customer.id,
      ),
    );

    if (added == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Site added successfully'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final customerProvider = context.watch<CustomerProvider>();
    final customer = customerProvider.selectedCustomer;

    return ResponsiveScaffold(
      title: customer != null ? customer.name : 'Customer Details',
      currentRoute: '/customers',
      actions: [
        if (customer != null) ...[
          Builder(
            builder: (context) {
              final isWide = MediaQuery.of(context).size.width >= 600;
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  isWide
                      ? OutlinedButton.icon(
                          onPressed: () => _showAddSiteDialog(customer),
                          icon: const Icon(
                            Icons.add_location_alt_outlined,
                            size: 16,
                          ),
                          label: const Text('Add Site'),
                        )
                      : IconButton(
                          icon: const Icon(Icons.add_location_alt_outlined),
                          tooltip: 'Add Site',
                          onPressed: () => _showAddSiteDialog(customer),
                        ),
                  if (isWide) const SizedBox(width: 10),
                  isWide
                      ? ElevatedButton.icon(
                          onPressed: () => _showReceivePaymentDialog(customer),
                          icon: const Icon(Icons.payment, size: 16),
                          label: const Text('Receive Payment'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            foregroundColor: Colors.white,
                          ),
                        )
                      : IconButton(
                          icon: const Icon(
                            Icons.payment,
                            color: AppColors.success,
                          ),
                          tooltip: 'Receive Payment',
                          onPressed: () => _showReceivePaymentDialog(customer),
                        ),
                ],
              );
            },
          ),
        ],
      ],
      body: Builder(
        builder: (context) {
          if (customerProvider.isDetailLoading && customer == null) {
            return const LoadingIndicator(
              message: 'Loading customer profile & ledger...',
            );
          }

          if (customerProvider.errorMessage != null && customer == null) {
            return ErrorStateWidget(
              message: customerProvider.errorMessage!,
              onRetry: () =>
                  customerProvider.loadCustomerDetail(widget.customerId),
            );
          }

          if (customer == null) {
            return const EmptyStateWidget(
              icon: Icons.person_off_outlined,
              title: 'Customer Not Found',
              subtitle: 'The requested customer record could not be loaded.',
            );
          }

          return Column(
            children: [
              // Customer Summary Hero Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(bottom: BorderSide(color: AppColors.border)),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isMobile = constraints.maxWidth < 600;

                    final profileSection = Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: AppColors.primaryLight.withValues(
                            alpha: 0.15,
                          ),
                          child: Text(
                            customer.name.isNotEmpty
                                ? customer.name[0].toUpperCase()
                                : 'C',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    customer.name,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    child: Text(
                                      customer.customerCode,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  _typeBadge(customer.customerType),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 16,
                                runSpacing: 4,
                                children: [
                                  if (customer.phone != null &&
                                      customer.phone!.isNotEmpty)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.phone_outlined,
                                          size: 14,
                                          color: AppColors.textMuted,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          customer.phone!,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  if (customer.address != null &&
                                      customer.address!.isNotEmpty)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.location_on_outlined,
                                          size: 14,
                                          color: AppColors.textMuted,
                                        ),
                                        const SizedBox(width: 4),
                                        Flexible(
                                          child: Text(
                                            customer.address!,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              color: AppColors.textSecondary,
                                            ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    );

                    final outstandingCard = Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: isMobile
                            ? CrossAxisAlignment.start
                            : CrossAxisAlignment.end,
                        children: [
                          const Text(
                            'ACCOUNT BALANCE (DR / CR)',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          CurrencyText(
                            Formatters.currencyDrCr(customer.currentBalance),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (customer.creditLimit > 0)
                            CurrencyText(
                              'Credit Limit: ${Formatters.currency(customer.creditLimit)}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                        ],
                      ),
                    );

                    if (isMobile) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          profileSection,
                          const SizedBox(height: 16),
                          outstandingCard,
                        ],
                      );
                    }

                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: profileSection),
                        const SizedBox(width: 20),
                        outstandingCard,
                      ],
                    );
                  },
                ),
              ),

              // Tab Bar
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
                      text:
                          'Ledger (${customerProvider.customerLedger.length})',
                      icon: const Icon(Icons.book_outlined, size: 18),
                    ),
                    Tab(
                      text:
                          'Payments (${customerProvider.customerPayments.length})',
                      icon: const Icon(Icons.payments_outlined, size: 18),
                    ),
                    Tab(
                      text: 'Sites (${customerProvider.customerSites.length})',
                      icon: const Icon(Icons.location_on_outlined, size: 18),
                    ),
                    Tab(
                      text: 'Sales (${customerProvider.customerSales.length})',
                      icon: const Icon(Icons.receipt_long_outlined, size: 18),
                    ),
                  ],
                ),
              ),

              // Tab Views
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildLedgerTab(customerProvider.customerLedger),
                    _buildPaymentsTab(customerProvider.customerPayments),
                    _buildSitesTab(customerProvider.customerSites, customer),
                    _buildSalesTab(customerProvider.customerSales),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _typeBadge(String? type) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFEDE9FE),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        type ?? 'General',
        style: const TextStyle(
          color: Color(0xFF6D28D9),
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildLedgerTab(List<CustomerLedgerModel> ledger) {
    if (ledger.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refreshData,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(
              height: 350,
              child: EmptyStateWidget(
                icon: Icons.history_edu_outlined,
                title: 'No Ledger Entries',
                subtitle:
                    'No credit sales, payments, or ledger entries recorded for this customer yet.',
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refreshData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          LayoutBuilder(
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: const BoxDecoration(
                        color: Color(0xFF1E293B),
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(9)),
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
                      itemCount: ledger.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final item = ledger[index];
                        final isDebit = item.debit > 0;

                        return Container(
                          color: index % 2 == 0
                              ? Colors.white
                              : const Color(0xFFFBFDFF),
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
                                  Formatters.formatDate(item.entryDate),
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
                                          ? AppColors.danger.withValues(
                                              alpha: 0.1,
                                            )
                                          : AppColors.success.withValues(
                                              alpha: 0.1,
                                            ),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      item.entryType.toUpperCase(),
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
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentsTab(List<PaymentModel> payments) {
    if (payments.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refreshData,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(
              height: 350,
              child: EmptyStateWidget(
                icon: Icons.payment_outlined,
                title: 'No Payments Recorded',
                subtitle:
                    'No payment collections have been received from this customer yet.',
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refreshData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 680),
            child: Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: const BorderSide(color: AppColors.border),
              ),
              child: DataTable(
                headingRowColor:
                    WidgetStateProperty.all(const Color(0xFFF8FAFC)),
                columns: const [
                  DataColumn(
                    label: Text(
                      'DATE',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'AMOUNT',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    numeric: true,
                  ),
                  DataColumn(
                    label: Text(
                      'MODE',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'BRANCH',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'REFERENCE',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'NOTES',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
                rows: payments.map((p) {
                  return DataRow(
                    cells: [
                      DataCell(Text(Formatters.formatDate(p.paymentDate))),
                      DataCell(
                        CurrencyText(
                          Formatters.currency(p.amount),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.success,
                          ),
                        ),
                      ),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            p.paymentMode,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      DataCell(Text(p.branch?.code ?? '-')),
                      DataCell(Text(p.referenceNumber ?? '-')),
                      DataCell(Text(p.notes ?? '-')),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSitesTab(List<CustomerSiteModel> sites, CustomerModel customer) {
    if (sites.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.location_city_outlined,
              size: 48,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 12),
            const Text(
              'No Customer Sites Added',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Add delivery addresses and project sites for this customer.',
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _showAddSiteDialog(customer),
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('Add First Site'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refreshData,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: sites.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
        final site = sites[index];
        final person = site.contactPerson;
        final phone = site.contactPhone;

        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: AppColors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.location_city,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            site.siteName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          if (site.siteCode.isNotEmpty) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                site.siteCode,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        site.siteAddress,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      if (person != null || phone != null) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            if (person != null)
                              Text(
                                'Contact: $person  ',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            if (phone != null)
                              Text(
                                '📞 $phone',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Wrap(
                          spacing: 14,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Invoiced: ${Formatters.currency(site.totalInvoiced)}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              'Paid: ${Formatters.currency(site.totalPaid)}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.success,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            CurrencyText(
                              site.outstanding > 0.01
                                  ? 'Site Due: -${Formatters.currency(site.outstanding.abs())}'
                                  : 'Site Due: ${Formatters.currency(site.outstanding.abs())}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: site.outstanding > 0.01
                                    ? AppColors.danger
                                    : AppColors.success,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (site.outstanding > 0.01) ...[
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: () => _showReceivePaymentDialog(
                            customer,
                            initialSiteId: site.id,
                          ),
                          icon: const Icon(Icons.payment, size: 15),
                          label: const Text(
                            'Receive Payment for this Site',
                            style: TextStyle(fontSize: 12),
                          ),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.danger,
                    size: 20,
                  ),
                  tooltip: 'Delete Site',
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Delete Customer Site?'),
                        content: Text(
                          'Are you sure you want to delete site "${site.siteName}"?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancel'),
                          ),
                          ElevatedButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.danger,
                            ),
                            child: const Text('Delete'),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true && context.mounted) {
                      await context.read<CustomerProvider>().deleteCustomerSite(
                        site.id,
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

  Widget _buildSalesTab(List<SaleModel> sales) {
    if (sales.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refreshData,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(
              height: 350,
              child: EmptyStateWidget(
                icon: Icons.receipt_long_outlined,
                title: 'No Sales History',
                subtitle:
                    'No sales or invoices recorded for this customer yet.',
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refreshData,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: sales.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
        final s = sales[index];
        final isCredit = s.paymentType.toLowerCase() == 'credit';

        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: AppColors.border),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => context.go('/sales/${s.id}'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(
                      Icons.receipt_outlined,
                      size: 20,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  // Left: Invoice Number & Date
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.invoiceNumber,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          Formatters.formatDate(s.saleDate),
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Right: Price & Status
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      CurrencyText(
                        Formatters.currency(s.finalAmount),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isCredit
                              ? const Color(0xFFFEF3C7)
                              : const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          s.paymentType.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: isCredit
                                ? const Color(0xFFB45309)
                                : const Color(0xFF15803D),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.arrow_forward_ios,
                    size: 13,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
}


class _CustomerDetailAddSiteDialog extends StatefulWidget {
  final String customerId;

  const _CustomerDetailAddSiteDialog({required this.customerId});

  @override
  State<_CustomerDetailAddSiteDialog> createState() =>
      _CustomerDetailAddSiteDialogState();
}

class _CustomerDetailAddSiteDialogState
    extends State<_CustomerDetailAddSiteDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _codeController = TextEditingController();
  final _personController = TextEditingController();
  final _phoneController = TextEditingController();
  final _notesController = TextEditingController();
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _codeController.dispose();
    _personController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await context.read<CustomerProvider>().addCustomerSite(
            customerId: widget.customerId,
            siteName: _nameController.text.trim(),
            siteAddress: _addressController.text.trim(),
            siteCode: _codeController.text.trim().isEmpty
                ? null
                : _codeController.text.trim(),
            contactPerson: _personController.text.trim().isEmpty
                ? null
                : _personController.text.trim(),
            contactPhone: _phoneController.text.trim().isEmpty
                ? null
                : _phoneController.text.trim(),
            notes: _notesController.text.trim().isEmpty
                ? null
                : _notesController.text.trim(),
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.location_city_outlined, color: AppColors.primary),
          SizedBox(width: 8),
          Text('Add Customer Site'),
        ],
      ),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(8),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(color: Colors.red.shade700, fontSize: 13),
                    ),
                  ),
                ],
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Site Name * (e.g. Ring Road Project)',
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _addressController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Site Address *',
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _codeController,
                        decoration: const InputDecoration(
                          labelText: 'Site Code (optional)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(10),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Site Phone (10 digits)',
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
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _personController,
                  decoration: const InputDecoration(
                    labelText: 'Contact Person at Site',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesController,
                  decoration: const InputDecoration(labelText: 'Notes'),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton.icon(
          onPressed: _isSaving ? null : _submit,
          icon: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.add_location_alt_outlined),
          label: Text(_isSaving ? 'Saving...' : 'Add Site'),
        ),
      ],
    );
  }
}
