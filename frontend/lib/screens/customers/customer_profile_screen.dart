import 'package:flutter/material.dart';

import '../../services/customer_service.dart';
import '../../services/customer_site_service.dart';

class CustomerProfileScreen extends StatefulWidget {
  final String customerId;

  const CustomerProfileScreen({
    super.key,
    required this.customerId,
  });

  @override
  State<CustomerProfileScreen> createState() =>
      _CustomerProfileScreenState();
}

class _CustomerProfileScreenState
    extends State<CustomerProfileScreen> {
  static const Color primaryColor = Color(0xFF1E293B);
  static const Color secondaryColor = Color(0xFFF97316);
  static const Color tertiaryColor = Color(0xFF64748B);
  static const Color backgroundColor = Color(0xFFF1F5F9);

  final CustomerService _customerService = CustomerService();
  final CustomerSiteService _customerSiteService =
      CustomerSiteService();

  Map<String, dynamic>? _customer;
  List<Map<String, dynamic>> _customerSites = [];

  bool _isLoading = true;
  bool _isSitesLoading = true;
  String? _errorMessage;
  String? _sitesErrorMessage;

  @override
  void initState() {
    super.initState();
    _loadCustomer();
  }

  Future<void> _loadCustomer() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _isSitesLoading = true;
      _sitesErrorMessage = null;
    });

    try {
      final results = await Future.wait([
        _customerService.getCustomerById(widget.customerId),
        _customerSiteService.getCustomerSites(widget.customerId),
      ]);

      if (!mounted) return;

      setState(() {
        _customer =
            results[0] as Map<String, dynamic>;

        _customerSites =
            results[1] as List<Map<String, dynamic>>;

        _isLoading = false;
        _isSitesLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _isSitesLoading = false;
        _errorMessage = error.toString();
      });
    }
  }

  Future<void> _loadCustomerSites() async {
    setState(() {
      _isSitesLoading = true;
      _sitesErrorMessage = null;
    });

    try {
      final sites =
          await _customerSiteService.getCustomerSites(
        widget.customerId,
      );

      if (!mounted) return;

      setState(() {
        _customerSites = sites;
        _isSitesLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isSitesLoading = false;
        _sitesErrorMessage = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 1,
        title: const Text(
          'Customer Profile',
          style: TextStyle(
            color: primaryColor,
            fontWeight: FontWeight.w700,
            fontSize: 19,
          ),
        ),
        iconTheme: const IconThemeData(
          color: primaryColor,
        ),
        actions: [
          IconButton(
            onPressed: _loadCustomer,
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: secondaryColor,
        ),
      );
    }

    if (_errorMessage != null) {
      return _buildErrorState();
    }

    if (_customer == null) {
      return const Center(
        child: Text('Customer not found.'),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 800;

        return SingleChildScrollView(
          padding: EdgeInsets.all(isWide ? 24 : 12),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 1000,
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.stretch,
                children: [
                  _buildHeaderCard(),
                  const SizedBox(height: 14),
                  _buildFinancialCard(),
                  const SizedBox(height: 14),
                  _buildQuickActions(),
                  const SizedBox(height: 14),
                  _buildCustomerSitesSection(),
                  const SizedBox(height: 10),
                  _buildSectionCard(
                    icon: Icons.receipt_long_outlined,
                    title: 'Sales & Invoice History',
                    subtitle:
                        'View this customer\'s sales and invoices',
                    onTap: () {
                      _showComingSoon(
                        'Sales & invoice history',
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  _buildSectionCard(
                    icon:
                        Icons.account_balance_wallet_outlined,
                    title: 'Ledger History',
                    subtitle:
                        'View debit, credit and outstanding movements',
                    onTap: () {
                      _showComingSoon('Ledger history');
                    },
                  ),
                  const SizedBox(height: 10),
                  _buildSectionCard(
                    icon:
                        Icons.assignment_return_outlined,
                    title: 'Returns',
                    subtitle:
                        'View returned items and adjusted invoices',
                    onTap: () {
                      _showComingSoon('Returns');
                    },
                  ),
                  const SizedBox(height: 14),
                  _buildEditButton(),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeaderCard() {
    final name =
        _customer?['name']?.toString() ??
            'Unnamed Customer';

    final customerCode =
        _customer?['customerCode']?.toString() ?? '';

    final customerType =
        _customer?['customerType']
                ?.toString()
                .toUpperCase() ??
            'CUSTOMER';

    final phone =
        _customer?['phone']?.toString() ?? '';

    final address =
        _customer?['address']?.toString() ?? '';

    final firstLetter =
        name.isNotEmpty
            ? name[0].toUpperCase()
            : '?';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor:
                    const Color(0xFFFFEDD5),
                child: Text(
                  firstLetter,
                  style: const TextStyle(
                    color: secondaryColor,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow:
                          TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: primaryColor,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (customerCode.isNotEmpty)
                          Text(
                            customerCode,
                            style: const TextStyle(
                              color: tertiaryColor,
                              fontSize: 12,
                              fontWeight:
                                  FontWeight.w600,
                            ),
                          ),
                        if (customerCode.isNotEmpty)
                          const SizedBox(width: 10),
                        _buildTypeBadge(
                          customerType,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Divider(height: 1),
          const SizedBox(height: 15),
          if (phone.isNotEmpty)
            _buildInfoRow(
              Icons.phone_outlined,
              'Phone',
              phone,
            ),
          if (phone.isNotEmpty &&
              address.isNotEmpty)
            const SizedBox(height: 11),
          if (address.isNotEmpty)
            _buildInfoRow(
              Icons.location_on_outlined,
              'Address',
              address,
            ),
        ],
      ),
    );
  }

  Widget _buildFinancialCard() {
    final outstanding =
        _parseAmount(
          _customer?['outstanding'],
        );

    final creditLimit =
        _parseAmount(
          _customer?['creditLimit'],
        );

    final isCredit = outstanding < 0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: primaryColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildFinancialItem(
              'Outstanding',
              _formatCurrency(
                outstanding.abs(),
              ),
              isCredit
                  ? 'Customer Credit'
                  : outstanding > 0
                      ? 'Amount Due'
                      : 'No Due',
              isCredit
                  ? const Color(0xFF86EFAC)
                  : Colors.white,
            ),
          ),
          Container(
            width: 1,
            height: 55,
            color: Colors.white
                .withValues(alpha: 0.15),
          ),
          Expanded(
            child: _buildFinancialItem(
              'Credit Limit',
              _formatCurrency(creditLimit),
              'Approved Limit',
              Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFinancialItem(
    String title,
    String amount,
    String subtitle,
    Color amountColor,
  ) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 10,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.center,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            amount,
            style: TextStyle(
              color: amountColor,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _buildActionButton(
            icon: Icons.payment_outlined,
            label: 'Add Payment',
            onTap: () {
              _showComingSoon('Add payment');
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildActionButton(
            icon:
                Icons.add_shopping_cart_outlined,
            label: 'New Sale',
            onTap: () {
              _showComingSoon('New sale');
            },
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return OutlinedButton.icon(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: secondaryColor,
        backgroundColor: Colors.white,
        side: const BorderSide(
          color: Color(0xFFE2E8F0),
        ),
        padding:
            const EdgeInsets.symmetric(
          vertical: 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular(9),
        ),
      ),
      icon: Icon(
        icon,
        size: 19,
      ),
      label: Text(
        label,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildCustomerSitesSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: _loadCustomerSites,
            borderRadius:
                BorderRadius.circular(9),
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color:
                          const Color(0xFFFFF7ED),
                      borderRadius:
                          BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.location_on_outlined,
                      color: secondaryColor,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Customer Sites',
                          style: TextStyle(
                            color: primaryColor,
                            fontSize: 13,
                            fontWeight:
                                FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _isSitesLoading
                              ? 'Loading sites...'
                              : _customerSites.isEmpty
                                  ? 'No sites added'
                                  : '${_customerSites.length} site${_customerSites.length == 1 ? '' : 's'}',
                          style:
                              const TextStyle(
                            color: tertiaryColor,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_isSitesLoading)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child:
                          CircularProgressIndicator(
                        strokeWidth: 2,
                        color: secondaryColor,
                      ),
                    )
                  else
                    const Icon(
                      Icons.refresh,
                      color: tertiaryColor,
                      size: 20,
                    ),
                ],
              ),
            ),
          ),
          if (!_isSitesLoading &&
              _sitesErrorMessage != null)
            _buildSitesErrorState(),
          if (!_isSitesLoading &&
              _sitesErrorMessage == null &&
              _customerSites.isNotEmpty)
            _buildSitesList(),
        ],
      ),
    );
  }

  Widget _buildSitesList() {
    return Column(
      children: [
        const Divider(
          height: 1,
          color: Color(0xFFE2E8F0),
        ),
        ...List.generate(
          _customerSites.length,
          (index) {
            final site = _customerSites[index];

            return _buildSiteItem(site);
          },
        ),
      ],
    );
  }

  Widget _buildSiteItem(
    Map<String, dynamic> site,
  ) {
    final siteName =
        site['siteName']?.toString() ??
            'Unnamed Site';

    final siteCode =
        site['siteCode']?.toString() ?? '';

    final siteAddress =
        site['siteAddress']?.toString() ?? '';

    final status =
        site['status']?.toString() ??
            'active';

    final contactPerson =
        site['contactPerson']?.toString() ?? '';

    final contactPhone =
        site['contactPhone']?.toString() ?? '';

    final isActive =
        status.toLowerCase() == 'active';

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 13,
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius:
                  BorderRadius.circular(7),
            ),
            child: const Icon(
              Icons.business_outlined,
              color: tertiaryColor,
              size: 18,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        siteName,
                        maxLines: 2,
                        overflow:
                            TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: primaryColor,
                          fontSize: 12,
                          fontWeight:
                              FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isActive
                            ? const Color(
                                0xFFDCFCE7,
                              )
                            : const Color(
                                0xFFF1F5F9,
                              ),
                        borderRadius:
                            BorderRadius.circular(
                          4,
                        ),
                      ),
                      child: Text(
                        status
                            .toUpperCase(),
                        style: TextStyle(
                          color: isActive
                              ? const Color(
                                  0xFF166534,
                                )
                              : tertiaryColor,
                          fontSize: 8,
                          fontWeight:
                              FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                if (siteCode.isNotEmpty)
                  Padding(
                    padding:
                        const EdgeInsets.only(
                      top: 3,
                    ),
                    child: Text(
                      siteCode,
                      style:
                          const TextStyle(
                        color: tertiaryColor,
                        fontSize: 9,
                        fontWeight:
                            FontWeight.w600,
                      ),
                    ),
                  ),
                if (siteAddress.isNotEmpty)
                  Padding(
                    padding:
                        const EdgeInsets.only(
                      top: 5,
                    ),
                    child: Row(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons
                              .location_on_outlined,
                          color: tertiaryColor,
                          size: 13,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            siteAddress,
                            style:
                                const TextStyle(
                              color:
                                  tertiaryColor,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (contactPerson.isNotEmpty ||
                    contactPhone.isNotEmpty)
                  Padding(
                    padding:
                        const EdgeInsets.only(
                      top: 5,
                    ),
                    child: Row(
                      children: [
                        if (contactPerson
                            .isNotEmpty)
                          const Icon(
                            Icons.person_outline,
                            color: tertiaryColor,
                            size: 13,
                          ),
                        if (contactPerson
                            .isNotEmpty)
                          const SizedBox(width: 4),
                        if (contactPerson
                            .isNotEmpty)
                          Flexible(
                            child: Text(
                              contactPerson,
                              overflow:
                                  TextOverflow.ellipsis,
                              style:
                                  const TextStyle(
                                color:
                                    tertiaryColor,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        if (contactPerson
                                .isNotEmpty &&
                            contactPhone
                                .isNotEmpty)
                          const SizedBox(width: 10),
                        if (contactPhone.isNotEmpty)
                          const Icon(
                            Icons.phone_outlined,
                            color: tertiaryColor,
                            size: 13,
                          ),
                        if (contactPhone.isNotEmpty)
                          const SizedBox(width: 4),
                        if (contactPhone.isNotEmpty)
                          Flexible(
                            child: Text(
                              contactPhone,
                              overflow:
                                  TextOverflow.ellipsis,
                              style:
                                  const TextStyle(
                                color:
                                    tertiaryColor,
                                fontSize: 10,
                              ),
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
  }

  Widget _buildSitesErrorState() {
    return Padding(
      padding: const EdgeInsets.all(15),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            color: tertiaryColor,
            size: 18,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              _sitesErrorMessage ??
                  'Unable to load customer sites.',
              style: const TextStyle(
                color: tertiaryColor,
                fontSize: 10,
              ),
            ),
          ),
          TextButton(
            onPressed: _loadCustomerSites,
            style: TextButton.styleFrom(
              foregroundColor: secondaryColor,
            ),
            child: const Text(
              'Retry',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius:
            BorderRadius.circular(9),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius:
                BorderRadius.circular(9),
            border: Border.all(
              color: const Color(0xFFE2E8F0),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color:
                      const Color(0xFFFFF7ED),
                  borderRadius:
                      BorderRadius.circular(9),
                ),
                child: Icon(
                  icon,
                  color: secondaryColor,
                  size: 21,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: primaryColor,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: tertiaryColor,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: tertiaryColor,
                size: 21,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEditButton() {
    return SizedBox(
      height: 48,
      child: OutlinedButton.icon(
        onPressed: () {
          _showComingSoon(
            'Edit customer',
          );
        },
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryColor,
          backgroundColor: Colors.white,
          side: const BorderSide(
            color: Color(0xFFE2E8F0),
          ),
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(9),
          ),
        ),
        icon: const Icon(
          Icons.edit_outlined,
          size: 18,
        ),
        label: const Text(
          'Edit Customer',
          style: TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    IconData icon,
    String label,
    String value,
  ) {
    return Row(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          color: tertiaryColor,
          size: 18,
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 60,
          child: Text(
            label,
            style: const TextStyle(
              color: tertiaryColor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: primaryColor,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTypeBadge(String type) {
    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 7,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius:
            BorderRadius.circular(5),
      ),
      child: Text(
        type,
        style: const TextStyle(
          color: secondaryColor,
          fontSize: 9,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              color: tertiaryColor,
              size: 50,
            ),
            const SizedBox(height: 15),
            const Text(
              'Unable to load customer',
              style: TextStyle(
                color: primaryColor,
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ??
                  'Something went wrong.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: tertiaryColor,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _loadCustomer,
              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    secondaryColor,
                foregroundColor:
                    Colors.white,
              ),
              icon: const Icon(
                Icons.refresh,
              ),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        content: Text(
          '$feature will be connected next.',
        ),
      ),
    );
  }

  double _parseAmount(dynamic value) {
    if (value == null) {
      return 0;
    }

    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(
          value.toString(),
        ) ??
        0;
  }

  String _formatCurrency(double amount) {
    return '₹ ${amount.toStringAsFixed(0)}';
  }
}