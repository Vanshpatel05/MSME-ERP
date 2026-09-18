import 'package:flutter/material.dart';

import '../../services/customer_service.dart';
import '../../services/customer_site_service.dart';
import '../../services/sale_service.dart';

class CreateSaleScreen extends StatefulWidget {
  const CreateSaleScreen({super.key});

  @override
  State<CreateSaleScreen> createState() => _CreateSaleScreenState();
}

class _CreateSaleScreenState extends State<CreateSaleScreen> {
  final SaleService _saleService = SaleService();
  final CustomerService _customerService = CustomerService();
  final CustomerSiteService _customerSiteService = CustomerSiteService();

  List<Map<String, dynamic>> _customers = [];
  List<Map<String, dynamic>> _sites = [];

  Map<String, dynamic>? _selectedCustomer;
  Map<String, dynamic>? _selectedSite;

  bool _isLoadingCustomers = true;
  bool _isLoadingSites = false;
  bool _isSaving = false;

  String? _errorMessage;
  String? _siteErrorMessage;

  @override
  void initState() {
    super.initState();
    _loadCustomers();
  }

  Future<void> _loadCustomers() async {
    if (!mounted) return;

    setState(() {
      _isLoadingCustomers = true;
      _errorMessage = null;
    });

    try {
      final customers = await _customerService.getCustomers();

      if (!mounted) return;

      setState(() {
        _customers = customers;
        _isLoadingCustomers = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoadingCustomers = false;
        _errorMessage = error.toString();
      });
    }
  }

  Future<void> _loadSitesForCustomer(String customerId) async {
    if (!mounted) return;

    setState(() {
      _isLoadingSites = true;
      _siteErrorMessage = null;
      _sites = [];
      _selectedSite = null;
    });

    try {
      final sites = await _customerSiteService.getCustomerSites(customerId);

      if (!mounted) return;

      setState(() {
        _sites = sites;
        _isLoadingSites = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoadingSites = false;
        _siteErrorMessage = error.toString();
      });
    }
  }

  void _selectCustomer(Map<String, dynamic>? customer) {
    setState(() {
      _selectedCustomer = customer;
      _selectedSite = null;
      _sites = [];
      _siteErrorMessage = null;
    });

    if (customer == null) {
      return;
    }

    final customerId = customer['_id']?.toString() ?? '';

    if (customerId.isNotEmpty) {
      _loadSitesForCustomer(customerId);
    }
  }

  Future<void> _showAddSiteDialog() async {
    if (_selectedCustomer == null) {
      return;
    }

    final customerId = _selectedCustomer!['_id']?.toString() ?? '';

    if (customerId.isEmpty) {
      _showMessage('Invalid customer selected.');
      return;
    }

    final siteNameController = TextEditingController();
    final siteAddressController = TextEditingController();
    final contactPersonController = TextEditingController();
    final contactPhoneController = TextEditingController();
    final notesController = TextEditingController();

    final formKey = GlobalKey<FormState>();

    bool isCreating = false;

    try {
      final result = await showDialog<Map<String, dynamic>>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: const Text(
                  'Add New Site',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                content: SizedBox(
                  width: 500,
                  child: Form(
                    key: formKey,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextFormField(
                            controller: siteNameController,
                            decoration: const InputDecoration(
                              labelText: 'Site Name',
                              hintText: 'e.g. Sunrise Residency',
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              if (value == null ||
                                  value.trim().isEmpty) {
                                return 'Site name is required';
                              }

                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: siteAddressController,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Site Address',
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              if (value == null ||
                                  value.trim().isEmpty) {
                                return 'Site address is required';
                              }

                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: contactPersonController,
                            decoration: const InputDecoration(
                              labelText: 'Contact Person',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: contactPhoneController,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Contact Phone',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: notesController,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'Notes',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: isCreating
                        ? null
                        : () {
                            Navigator.pop(dialogContext);
                          },
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: isCreating
                        ? null
                        : () async {
                            if (!formKey.currentState!.validate()) {
                              return;
                            }

                            setDialogState(() {
                              isCreating = true;
                            });

                            try {
                              final siteCode =
                                  'SITE-${DateTime.now().millisecondsSinceEpoch}';

                              final response =
                                  await _customerSiteService
                                      .createCustomerSite(
                                siteCode: siteCode,
                                customerId: customerId,
                                siteName:
                                    siteNameController.text.trim(),
                                siteAddress:
                                    siteAddressController.text.trim(),
                                contactPerson:
                                    contactPersonController.text.trim(),
                                contactPhone:
                                    contactPhoneController.text.trim(),
                                notes: notesController.text.trim(),
                              );

                              if (!dialogContext.mounted) {
                                return;
                              }

                              Navigator.pop(
                                dialogContext,
                                response,
                              );
                            } catch (error) {
                              if (!dialogContext.mounted) {
                                return;
                              }

                              setDialogState(() {
                                isCreating = false;
                              });

                              ScaffoldMessenger.of(
                                dialogContext,
                              ).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    error.toString(),
                                  ),
                                ),
                              );
                            }
                          },
                    child: isCreating
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Add Site'),
                  ),
                ],
              );
            },
          );
        },
      );

      if (!mounted || result == null) {
        return;
      }

      await _loadSitesForCustomer(customerId);

      if (!mounted) {
        return;
      }

      final createdSiteId = result['_id']?.toString();

      if (createdSiteId != null && createdSiteId.isNotEmpty) {
        Map<String, dynamic>? matchingSite;

        for (final site in _sites) {
          if (site['_id']?.toString() == createdSiteId) {
            matchingSite = site;
            break;
          }
        }

        if (matchingSite != null) {
          setState(() {
            _selectedSite = matchingSite;
          });
        }
      }
    } finally {
      siteNameController.dispose();
      siteAddressController.dispose();
      contactPersonController.dispose();
      contactPhoneController.dispose();
      notesController.dispose();
    }
  }

  Future<void> _createSale() async {
    if (_selectedCustomer == null) {
      _showMessage('Please select a customer.');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    await Future<void>.delayed(const Duration(milliseconds: 300));

    if (!mounted) return;

    setState(() {
      _isSaving = false;
    });

    _showMessage(
      'Sale item and branch selection will be connected next.',
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: const Text(
          'New Sale',
          style: TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1E293B),
        elevation: 0,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoadingCustomers) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: Colors.redAccent,
              ),
              const SizedBox(height: 12),
              const Text(
                'Unable to load customers',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadCustomers,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 850,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildCustomerCard(),
              const SizedBox(height: 16),
              _buildSiteCard(),
              const SizedBox(height: 16),
              _buildSaleSummaryCard(),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _isSaving ? null : _createSale,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFF97316),
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                ),
                icon: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(
                        Icons.check_circle_outline,
                      ),
                label: const Text(
                  'Create Sale',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCustomerCard() {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Customer',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<Map<String, dynamic>>(
              value: _selectedCustomer,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Select Customer',
                border: OutlineInputBorder(),
              ),
              items: _customers.map((customer) {
                final name =
                    customer['name']?.toString() ??
                    'Unknown Customer';

                final phone =
                    customer['phone']?.toString() ?? '';

                return DropdownMenuItem<Map<String, dynamic>>(
                  value: customer,
                  child: Text(
                    phone.isEmpty ? name : '$name • $phone',
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: _selectCustomer,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSiteCard() {
    final hasCustomer = _selectedCustomer != null;

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Site / Project',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ),
                if (hasCustomer)
                  TextButton.icon(
                    onPressed: _showAddSiteDialog,
                    icon: const Icon(Icons.add),
                    label: const Text('Add New Site'),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Optional. Use this when the sale belongs to a specific project.',
              style: TextStyle(
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 14),
            if (!hasCustomer)
              const Text(
                'Select a customer first.',
                style: TextStyle(
                  color: Color(0xFF64748B),
                ),
              )
            else if (_isLoadingSites)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_siteErrorMessage != null)
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Unable to load sites.',
                      style: TextStyle(
                        color: Colors.redAccent,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      final customerId =
                          _selectedCustomer!['_id']?.toString() ?? '';

                      if (customerId.isNotEmpty) {
                        _loadSitesForCustomer(customerId);
                      }
                    },
                    child: const Text('Retry'),
                  ),
                ],
              )
            else if (_sites.isEmpty)
              const Text(
                'No sites added for this customer.',
                style: TextStyle(
                  color: Color(0xFF64748B),
                ),
              )
            else
              DropdownButtonFormField<Map<String, dynamic>?>(
                value: _selectedSite,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Select Site / Project',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem<Map<String, dynamic>?>(
                    value: null,
                    child: Text('No site selected'),
                  ),
                  ..._sites.map((site) {
                    final siteName =
                        site['siteName']?.toString() ??
                        'Unnamed Site';

                    final siteCode =
                        site['siteCode']?.toString() ?? '';

                    return DropdownMenuItem<Map<String, dynamic>?>(
                      value: site,
                      child: Text(
                        siteCode.isEmpty
                            ? siteName
                            : '$siteName • $siteCode',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }),
                ],
                onChanged: (site) {
                  setState(() {
                    _selectedSite = site;
                  });
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSaleSummaryCard() {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Padding(
        padding: EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sale Details',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
            SizedBox(height: 12),
            Text(
              'Products, quantities, branches, payment and invoice details will be added next.',
              style: TextStyle(
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

