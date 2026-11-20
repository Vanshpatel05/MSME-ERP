import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/customer_model.dart';
import '../../models/payment_model.dart';
import '../../providers/branch_provider.dart';
import '../../providers/customer_provider.dart';
import '../../repositories/payment_repository.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/responsive_scaffold.dart';

class ReceivePaymentScreen extends StatefulWidget {
  const ReceivePaymentScreen({super.key});

  @override
  State<ReceivePaymentScreen> createState() => _ReceivePaymentScreenState();
}

class _ReceivePaymentScreenState extends State<ReceivePaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _refController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  String? _selectedCustomerId;
  String _paymentMode = 'cash';
  bool _isSubmitting = false;

  List<PaymentModel> _recentPayments = [];
  bool _isLoadingPayments = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _refController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final custProvider = context.read<CustomerProvider>();
    if (custProvider.customers.isEmpty) {
      await custProvider.loadCustomers();
    }
    await _loadRecentPayments();
  }

  Future<void> _loadRecentPayments() async {
    setState(() => _isLoadingPayments = true);
    try {
      final repo = context.read<PaymentRepository>();
      final payments = await repo.getPayments();
      if (!mounted) return;
      setState(() {
        _recentPayments = payments;
        _isLoadingPayments = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingPayments = false);
    }
  }

  Future<void> _submitPayment() async {
    if (_formKey.currentState?.validate() != true) return;
    if (_selectedCustomerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a customer')),
      );
      return;
    }

    final branchId = context.read<BranchProvider>().selectedBranchId;
    if (branchId == null || branchId == 'all') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an active branch (DCD-01 or DCD-02)')),
      );
      return;
    }

    final amount = double.tryParse(_amountController.text.trim()) ?? 0.0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid payment amount')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final repo = context.read<PaymentRepository>();
      await repo.createPayment(
        customerId: _selectedCustomerId,
        amount: amount,
        paymentMode: _paymentMode,
        paymentDate: DateTime.now(),
        branchId: branchId,
        referenceNumber: _refController.text.trim().isNotEmpty ? _refController.text.trim() : null,
        notes: _notesController.text.trim().isNotEmpty ? _notesController.text.trim() : null,
      );

      if (!mounted) return;

      // Refresh customer data & payment list
      await context.read<CustomerProvider>().loadCustomers();
      await _loadRecentPayments();

      _amountController.clear();
      _refController.clear();
      _notesController.clear();

      setState(() => _isSubmitting = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Payment of ₹ ${amount.toStringAsFixed(2)} received successfully!'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to record payment: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final customers = context.watch<CustomerProvider>().customers;
    CustomerModel? selectedCustomer;
    try {
      selectedCustomer =
          customers.firstWhere((c) => c.id == _selectedCustomerId);
    } catch (_) {}

    return ResponsiveScaffold(
      title: 'Receive Customer Payment',
      currentRoute: '/payments/receive',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 900;
            return isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 5, child: _buildPaymentForm(customers, selectedCustomer)),
                      const SizedBox(width: 24),
                      Expanded(flex: 6, child: _buildRecentPaymentsList(customers)),
                    ],
                  )
                : Column(
                    children: [
                      _buildPaymentForm(customers, selectedCustomer),
                      const SizedBox(height: 24),
                      _buildRecentPaymentsList(customers),
                    ],
                  );
          },
        ),
      ),
    );
  }

  Widget _buildPaymentForm(List<CustomerModel> customers, CustomerModel? selectedCustomer) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.payments_outlined, color: AppColors.primary, size: 22),
                SizedBox(width: 8),
                Text(
                  'Record Customer Receipt',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),
            const Divider(height: 24),

            // Customer Selector
            DropdownButtonFormField<String>(
              value: _selectedCustomerId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Select Customer Account *',
                prefixIcon: Icon(Icons.person_search),
              ),
              items: customers.map((c) {
                return DropdownMenuItem(
                  value: c.id,
                  child: Text(
                    '${c.name} (${c.customerCode})',
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: (val) {
                setState(() => _selectedCustomerId = val);
              },
              validator: (val) => val == null ? 'Customer selection required' : null,
            ),
            const SizedBox(height: 12),

            // Outstanding Banner
            if (selectedCustomer != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: selectedCustomer.outstanding > 0
                      ? const Color(0xFFFEF2F2)
                      : const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: selectedCustomer.outstanding > 0
                        ? const Color(0xFFFECACA)
                        : const Color(0xFFBBF7D0),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Current Outstanding Balance:',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      Formatters.currency(selectedCustomer.outstanding),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: selectedCustomer.outstanding > 0
                            ? AppColors.error
                            : AppColors.success,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 14),

            // Payment Amount
            TextFormField(
              controller: _amountController,
              decoration: const InputDecoration(
                labelText: 'Received Amount (₹) *',
                prefixText: '₹ ',
                hintText: '0.00',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (val) {
                if (val == null || val.trim().isEmpty) return 'Amount is required';
                final num = double.tryParse(val.trim());
                if (num == null || num <= 0) return 'Enter a positive amount';
                return null;
              },
            ),
            const SizedBox(height: 14),

            // Payment Mode
            DropdownButtonFormField<String>(
              value: _paymentMode,
              decoration: const InputDecoration(
                labelText: 'Payment Mode *',
                prefixIcon: Icon(Icons.account_balance_wallet_outlined),
              ),
              items: const [
                DropdownMenuItem(value: 'cash', child: Text('Cash')),
                DropdownMenuItem(value: 'upi', child: Text('UPI / QR')),
                DropdownMenuItem(value: 'bank', child: Text('Bank Transfer / NEFT')),
                DropdownMenuItem(value: 'other', child: Text('Other')),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _paymentMode = val);
              },
            ),
            const SizedBox(height: 14),

            // Reference & Notes
            TextFormField(
              controller: _refController,
              decoration: const InputDecoration(
                labelText: 'Reference # / Transaction ID',
                hintText: 'UPI UTR, Cheque #, or Receipt #',
                prefixIcon: Icon(Icons.receipt_outlined),
              ),
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'Notes / Remarks',
                hintText: 'e.g. Cleared invoice DCD-2603-0001',
                prefixIcon: Icon(Icons.note_alt_outlined),
              ),
            ),
            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 44,
              child: FilledButton.icon(
                onPressed: _isSubmitting ? null : _submitPayment,
                icon: _isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.check_circle_outline, size: 18),
                label: const Text('Post Customer Payment'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentPaymentsList(List<CustomerModel> customers) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Recent Payment Receipts',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              IconButton(
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh, size: 20),
                onPressed: _loadRecentPayments,
              ),
            ],
          ),
          const Divider(height: 20),
          _isLoadingPayments
              ? const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
              : _recentPayments.isEmpty
                  ? const EmptyStateWidget(
                      title: 'No Payments Recorded Yet',
                      subtitle: 'Customer receipts will be logged here.',
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _recentPayments.take(8).length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final p = _recentPayments[index];
                        CustomerModel? cust;
                        try {
                          cust = customers
                              .cast<CustomerModel?>()
                              .firstWhere(
                                (c) => c?.id == p.customerId,
                                orElse: () => null,
                              );
                        } catch (_) {}

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(
                            radius: 18,
                            backgroundColor: Color(0xFFDCFCE7),
                            child: Icon(Icons.arrow_downward, color: Color(0xFF166534), size: 18),
                          ),
                          title: Text(
                            cust?.name ?? (p.referenceNumber != null ? 'Ref: ${p.referenceNumber}' : 'Payment Receipt'),
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                          ),
                          subtitle: Text(
                            '${Formatters.formatDate(p.paymentDate)} • Mode: ${p.paymentMode.toUpperCase()}',
                            style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                          ),
                          trailing: Text(
                            Formatters.currency(p.amount),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppColors.success,
                            ),
                          ),
                        );
                      },
                    ),
        ],
      ),
    );
  }
}
