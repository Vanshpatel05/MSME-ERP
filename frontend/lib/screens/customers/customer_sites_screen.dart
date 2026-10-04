import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/customer_model.dart';
import '../../models/customer_site_model.dart';
import '../../providers/customer_provider.dart';
import '../../repositories/customer_repository.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/responsive_scaffold.dart';
import '../../widgets/responsive_dialog_title.dart';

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

  void _showAddSiteDialog() {
    final formKey = GlobalKey<FormState>();
    final siteNameCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    final contactPersonCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String? selectedCustId = _selectedCustomerId;
    bool isSaving = false;

    final customers = context.read<CustomerProvider>().customers;
    if (selectedCustId == null && customers.isNotEmpty) {
      selectedCustId = customers.first.id;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDlgState) {
          return AlertDialog(
            title: const ResponsiveDialogTitle(
              icon: Icons.add_location_alt_outlined,
              title: 'Add Customer Site',
            ),
            content: SizedBox(
              width: 480,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                        value: selectedCustId,
                        decoration: const InputDecoration(
                          labelText: 'Select Customer *',
                          prefixIcon: Icon(Icons.person_outline),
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
                          setDlgState(() => selectedCustId = val);
                        },
                        validator: (val) => val == null || val.isEmpty ? 'Customer is required' : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: siteNameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Site Name / Project Title *',
                          hintText: 'e.g. Dream Villa Phase 2',
                          prefixIcon: Icon(Icons.apartment_outlined),
                        ),
                        validator: (val) => val == null || val.trim().isEmpty ? 'Site name is required' : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: addressCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Delivery Site Address *',
                          hintText: 'Full landmark & location',
                          prefixIcon: Icon(Icons.location_on_outlined),
                        ),
                        maxLines: 2,
                        validator: (val) => val == null || val.trim().isEmpty ? 'Address is required' : null,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: contactPersonCtrl,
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
                              controller: phoneCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Site Phone',
                                prefixIcon: Icon(Icons.phone_outlined),
                              ),
                              keyboardType: TextInputType.phone,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: notesCtrl,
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
                          final repo = context.read<CustomerRepository>();
                          await repo.createCustomerSite(
                            customerId: selectedCustId!,
                            siteName: siteNameCtrl.text.trim(),
                            siteAddress: addressCtrl.text.trim(),
                            contactPerson: contactPersonCtrl.text.trim().isNotEmpty
                                ? contactPersonCtrl.text.trim()
                                : null,
                            contactPhone: phoneCtrl.text.trim().isNotEmpty
                                ? phoneCtrl.text.trim()
                                : null,
                            notes: notesCtrl.text.trim().isNotEmpty
                                ? notesCtrl.text.trim()
                                : null,
                          );
                          if (!mounted) return;
                          Navigator.of(dialogCtx).pop();
                          _loadSites();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Site added successfully!'),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        } catch (e) {
                          setDlgState(() => isSaving = false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Failed to add site: $e'),
                              backgroundColor: AppColors.error,
                            ),
                          );
                        }
                      },
                child: isSaving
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
        },
      ),
    );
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
                                matchedCust = customers.firstWhere(
                                  (c) => c.id == site.customerId,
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
