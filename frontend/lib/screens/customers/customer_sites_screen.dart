import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/customer_model.dart';
import '../../models/customer_site_model.dart';
import '../../providers/customer_provider.dart';
import '../../repositories/customer_repository.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/responsive_scaffold.dart';
import '../../widgets/responsive_dialog_title.dart';
import '../../widgets/currency_text.dart';

class CustomerSitesScreen extends StatefulWidget {
  const CustomerSitesScreen({super.key});

  @override
  State<CustomerSitesScreen> createState() => _CustomerSitesScreenState();
}

class _CustomerSitesScreenState extends State<CustomerSitesScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<CustomerSiteModel> _sites = [];
  bool _isLoading = false;
  String? _errorMessage;
  String? _selectedCustomerId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialData();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    final custProvider = context.read<CustomerProvider>();
    if (custProvider.customers.isEmpty) {
      await custProvider.loadCustomers();
    }
    await _loadSites();
  }

  Future<void> _loadSites() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final repo = context.read<CustomerRepository>();
      List<CustomerSiteModel> sites;
      if (_selectedCustomerId != null && _selectedCustomerId!.isNotEmpty) {
        sites = await repo.getCustomerSites(_selectedCustomerId!);
      } else {
        sites = await repo.getAllCustomerSites();
      }

      if (!mounted) return;
      setState(() {
        _sites = sites;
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

  Future<void> _showAddSiteDialog() async {
    final customers = context.read<CustomerProvider>().customers;
    final added = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => _SitesScreenAddSiteDialog(
        customers: customers,
        initialCustomerId: _selectedCustomerId,
      ),
    );

    if (added == true && mounted) {
      _loadSites();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Site added successfully!'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final customers = context.watch<CustomerProvider>().customers;
    final query = _searchController.text.trim().toLowerCase();

    final filteredSites = _sites.where((s) {
      if (query.isEmpty) return true;
      final nameMatches = s.siteName.toLowerCase().contains(query);
      final addrMatches = s.siteAddress.toLowerCase().contains(query);
      final personMatches = s.contactPerson != null && s.contactPerson!.toLowerCase().contains(query);
      return nameMatches || addrMatches || personMatches;
    }).toList();

    return ResponsiveScaffold(
      title: 'Customer Sites',
      currentRoute: '/customer-sites',
      actions: [
        ElevatedButton.icon(
          onPressed: _showAddSiteDialog,
          icon: const Icon(Icons.add_location_alt, size: 18),
          label: const Text('Add Site'),
        ),
      ],
      body: Column(
        children: [
          // Filter & Search Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isNarrow = constraints.maxWidth < 650;
                return isNarrow
                    ? Column(
                        children: [
                          TextField(
                            controller: _searchController,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              hintText: 'Search site name, address, or contact...',
                              prefixIcon: Icon(Icons.search, size: 20),
                              isDense: true,
                            ),
                          ),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<String?>(
                            value: _selectedCustomerId,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Filter Customer',
                              isDense: true,
                            ),
                            items: [
                              const DropdownMenuItem(
                                value: null,
                                child: Text('All Customers'),
                              ),
                              ...customers.map(
                                (c) => DropdownMenuItem(
                                  value: c.id,
                                  child: Text('${c.name} (${c.customerCode})'),
                                ),
                              ),
                            ],
                            onChanged: (val) {
                              setState(() => _selectedCustomerId = val);
                              _loadSites();
                            },
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: TextField(
                              controller: _searchController,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                hintText: 'Search site name, address, or contact...',
                                prefixIcon: Icon(Icons.search, size: 20),
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            flex: 2,
                            child: DropdownButtonFormField<String?>(
                              value: _selectedCustomerId,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Filter Customer',
                                isDense: true,
                              ),
                              items: [
                                const DropdownMenuItem(
                                  value: null,
                                  child: Text('All Customers'),
                                ),
                                ...customers.map(
                                  (c) => DropdownMenuItem(
                                    value: c.id,
                                    child: Text(
                                      '${c.name} (${c.customerCode})',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ],
                              onChanged: (val) {
                                setState(() => _selectedCustomerId = val);
                                _loadSites();
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          IconButton(
                            tooltip: 'Refresh',
                            icon: const Icon(Icons.refresh),
                            onPressed: _loadSites,
                          ),
                        ],
                      );
              },
            ),
          ),

          // Content
          Expanded(
            child: _isLoading
                ? const LoadingIndicator(message: 'Loading customer sites...')
                : _errorMessage != null
                    ? ErrorStateWidget(
                        message: _errorMessage!,
                        onRetry: _loadSites,
                      )
                    : filteredSites.isEmpty
                        ? EmptyStateWidget(
                            title: 'No Customer Sites Found',
                            subtitle: _selectedCustomerId != null
                                ? 'No sites recorded for this customer.'
                                : 'Add construction or delivery sites for multi-site billing.',
                            actionLabel: 'Add First Site',
                            onAction: _showAddSiteDialog,
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(20),
                            itemCount: filteredSites.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final site = filteredSites[index];
                              CustomerModel? matchedCust;
                              try {
                                matchedCust = customers
                                    .cast<CustomerModel?>()
                                    .firstWhere(
                                      (c) => c?.id == site.customerId,
                                      orElse: () => null,
                                    );
                              } catch (_) {}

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
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(
                                        Icons.location_city,
                                        color: AppColors.primary,
                                        size: 24,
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
                                                  site.siteName,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 15,
                                                    color: AppColors.textPrimary,
                                                  ),
                                                ),
                                              ),
                                              if (matchedCust != null)
                                                Container(
                                                  padding: const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: const Color(0xFFF1F5F9),
                                                    borderRadius: BorderRadius.circular(6),
                                                    border: Border.all(color: AppColors.border),
                                                  ),
                                                  child: Text(
                                                    matchedCust.name,
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.w600,
                                                      color: AppColors.textPrimary,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.location_on_outlined,
                                                size: 15,
                                                color: AppColors.textMuted,
                                              ),
                                              const SizedBox(width: 4),
                                              Expanded(
                                                child: Text(
                                                  site.siteAddress,
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    color: AppColors.textSecondary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (site.contactPerson != null || site.contactPhone != null) ...[
                                            const SizedBox(height: 6),
                                            Row(
                                              children: [
                                                if (site.contactPerson != null) ...[
                                                  const Icon(
                                                    Icons.person_outline,
                                                    size: 14,
                                                    color: AppColors.textMuted,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    site.contactPerson!,
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      fontWeight: FontWeight.w500,
                                                      color: AppColors.textPrimary,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 14),
                                                ],
                                                if (site.contactPhone != null) ...[
                                                  const Icon(
                                                    Icons.phone_outlined,
                                                    size: 14,
                                                    color: AppColors.textMuted,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    site.contactPhone!,
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      color: AppColors.textMuted,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ],
                                          const SizedBox(height: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.surfaceMuted,
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Wrap(
                                              spacing: 12,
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
                                                      ? 'Due: -${Formatters.currency(site.outstanding.abs())}'
                                                      : 'Due: ${Formatters.currency(site.outstanding.abs())}',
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
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}


class _SitesScreenAddSiteDialog extends StatefulWidget {
  final List<CustomerModel> customers;
  final String? initialCustomerId;

  const _SitesScreenAddSiteDialog({
    required this.customers,
    required this.initialCustomerId,
  });

  @override
  State<_SitesScreenAddSiteDialog> createState() =>
      _SitesScreenAddSiteDialogState();
}

class _SitesScreenAddSiteDialogState extends State<_SitesScreenAddSiteDialog> {
  final _formKey = GlobalKey<FormState>();
  final _siteNameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _contactPersonCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String? _selectedCustId;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedCustId = widget.initialCustomerId;
    if (_selectedCustId == null && widget.customers.isNotEmpty) {
      _selectedCustId = widget.customers.first.id;
    }
  }

  @override
  void dispose() {
    _siteNameCtrl.dispose();
    _addressCtrl.dispose();
    _contactPersonCtrl.dispose();
    _phoneCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final repo = context.read<CustomerRepository>();
      await repo.createCustomerSite(
        customerId: _selectedCustId!,
        siteName: _siteNameCtrl.text.trim(),
        siteAddress: _addressCtrl.text.trim(),
        contactPerson: _contactPersonCtrl.text.trim().isNotEmpty
            ? _contactPersonCtrl.text.trim()
            : null,
        contactPhone: _phoneCtrl.text.trim().isNotEmpty
            ? _phoneCtrl.text.trim()
            : null,
        notes: _notesCtrl.text.trim().isNotEmpty
            ? _notesCtrl.text.trim()
            : null,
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
      title: const ResponsiveDialogTitle(
        icon: Icons.add_location_alt_outlined,
        title: 'Add Customer Site',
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
                DropdownButtonFormField<String>(
                  value: _selectedCustId,
                  decoration: const InputDecoration(
                    labelText: 'Select Customer *',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  items: widget.customers.map((c) {
                    return DropdownMenuItem(
                      value: c.id,
                      child: Text(
                        '${c.name} (${c.customerCode})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setState(() => _selectedCustId = val);
                  },
                  validator: (val) =>
                      val == null || val.isEmpty ? 'Customer is required' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _siteNameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Site Name / Project Title *',
                    hintText: 'e.g. Dream Villa Phase 2',
                    prefixIcon: Icon(Icons.apartment_outlined),
                  ),
                  validator: (val) => val == null || val.trim().isEmpty
                      ? 'Site name is required'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _addressCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Delivery Site Address *',
                    hintText: 'Full landmark & location',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                  maxLines: 2,
                  validator: (val) => val == null || val.trim().isEmpty
                      ? 'Address is required'
                      : null,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _contactPersonCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Contact Person',
                          hintText: 'Supervisor Name',
                          prefixIcon: Icon(Icons.badge_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _phoneCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Site Phone (10 digits)',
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
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Delivery Notes / Unloading Instructions',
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
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _submit,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Save Site'),
        ),
      ],
    );
  }
}
