import 'package:flutter/material.dart';

import '../../services/customer_service.dart';
import 'customer_profile_screen.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  static const Color primaryColor = Color(0xFF1E293B);
  static const Color secondaryColor = Color(0xFFF97316);
  static const Color tertiaryColor = Color(0xFF64748B);
  static const Color backgroundColor = Color(0xFFF1F5F9);

  final TextEditingController _searchController = TextEditingController();
  final CustomerService _customerService = CustomerService();

  String _selectedFilter = 'ALL';

  List<_Customer> _customers = [];

  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadCustomers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCustomers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = await _customerService.getCustomers();

      final customers = data.map(_Customer.fromJson).toList();

      if (!mounted) return;

      setState(() {
        _customers = customers;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = error.toString();
      });
    }
  }

  List<_Customer> get _filteredCustomers {
    final search = _searchController.text.trim().toLowerCase();

    return _customers.where((customer) {
      final matchesSearch =
          search.isEmpty ||
          customer.name.toLowerCase().contains(search) ||
          customer.phone.contains(search);

      final matchesFilter =
          _selectedFilter == 'ALL' ||
          customer.type == _selectedFilter;

      return matchesSearch && matchesFilter;
    }).toList();
  }

  double get _totalOutstanding {
    return _customers.fold(
      0,
      (total, customer) => total + customer.outstanding,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: _buildAppBar(),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: secondaryColor,
        foregroundColor: Colors.white,
        elevation: 4,
        onPressed: _addCustomer,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text(
          'Add Customer',
          style: TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      elevation: 1,
      titleSpacing: 16,
      title: const Row(
        children: [
          Icon(
            Icons.people,
            color: secondaryColor,
            size: 25,
          ),
          SizedBox(width: 9),
          Text(
            'Customers',
            style: TextStyle(
              color: primaryColor,
              fontWeight: FontWeight.w700,
              fontSize: 20,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          onPressed: _loadCustomers,
          tooltip: 'Refresh customers',
          icon: const Icon(
            Icons.refresh,
            color: primaryColor,
          ),
        ),
        const SizedBox(width: 6),
      ],
    );
  }

  Widget _buildBody() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 800;

        return SingleChildScrollView(
          padding: EdgeInsets.all(isWide ? 24 : 12),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 1200,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildSummaryCard(),
                  const SizedBox(height: 16),
                  _buildSearchField(),
                  const SizedBox(height: 12),
                  _buildFilters(),
                  const SizedBox(height: 16),
                  _buildCustomerList(),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: primaryColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.account_balance_wallet_outlined,
              color: Colors.white,
              size: 25,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Customer Outstanding',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Total receivables',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Text(
            _formatCurrency(_totalOutstanding),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (_) {
        setState(() {});
      },
      decoration: InputDecoration(
        hintText: 'Search customer by name or phone',
        hintStyle: const TextStyle(
          color: Color(0xFFA0A9B4),
          fontSize: 13,
        ),
        prefixIcon: const Icon(
          Icons.search,
          color: tertiaryColor,
        ),
        suffixIcon: _searchController.text.isEmpty
            ? null
            : IconButton(
                onPressed: () {
                  _searchController.clear();
                  setState(() {});
                },
                icon: const Icon(Icons.close),
              ),
        filled: true,
        fillColor: Colors.white,
        border: _inputBorder(),
        enabledBorder: _inputBorder(),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(
            color: secondaryColor,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  Widget _buildFilters() {
    const filters = [
      'ALL',
      'RETAILER',
      'DEALER',
      'CONTRACTOR',
      'WALK-IN',
    ];

    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = filters[index];
          final selected = filter == _selectedFilter;

          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedFilter = filter;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: selected ? secondaryColor : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: selected
                      ? secondaryColor
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Text(
                filter,
                style: TextStyle(
                  color: selected ? Colors.white : primaryColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCustomerList() {
    if (_isLoading) {
      return _buildLoadingState();
    }

    if (_errorMessage != null) {
      return _buildErrorState();
    }

    final customers = _filteredCustomers;

    if (customers.isEmpty) {
      return _buildEmptyState();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${customers.length} Customer${customers.length == 1 ? '' : 's'}',
          style: const TextStyle(
            color: tertiaryColor,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        ...customers.map(_buildCustomerCard),
      ],
    );
  }

  Widget _buildLoadingState() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 55,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: const Column(
        children: [
          SizedBox(
            width: 32,
            height: 32,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: secondaryColor,
            ),
          ),
          SizedBox(height: 15),
          Text(
            'Loading customers...',
            style: TextStyle(
              color: primaryColor,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 45,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            color: tertiaryColor,
            size: 45,
          ),
          const SizedBox(height: 12),
          const Text(
            'Unable to load customers',
            style: TextStyle(
              color: primaryColor,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            _errorMessage ?? 'Something went wrong.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: tertiaryColor,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _loadCustomers,
            style: ElevatedButton.styleFrom(
              backgroundColor: secondaryColor,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerCard(_Customer customer) {
    final hasOutstanding = customer.outstanding > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: () {
          _openCustomer(customer);
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              _buildCustomerAvatar(customer.name),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customer.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: primaryColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        if (customer.phone.isNotEmpty) ...[
                          const Icon(
                            Icons.phone_outlined,
                            size: 13,
                            color: tertiaryColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            customer.phone,
                            style: const TextStyle(
                              color: tertiaryColor,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        _buildTypeBadge(customer.type),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    hasOutstanding
                        ? _formatCurrency(customer.outstanding)
                        : '₹ 0',
                    style: TextStyle(
                      color: hasOutstanding
                          ? secondaryColor
                          : tertiaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hasOutstanding ? 'Outstanding' : 'No due',
                    style: const TextStyle(
                      color: tertiaryColor,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 5),
              const Icon(
                Icons.chevron_right,
                color: tertiaryColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCustomerAvatar(String name) {
    final firstLetter =
        name.isNotEmpty ? name[0].toUpperCase() : '?';

    return CircleAvatar(
      radius: 23,
      backgroundColor: const Color(0xFFFFEDD5),
      child: Text(
        firstLetter,
        style: const TextStyle(
          color: secondaryColor,
          fontWeight: FontWeight.bold,
          fontSize: 17,
        ),
      ),
    );
  }

  Widget _buildTypeBadge(String type) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 7,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        type,
        style: const TextStyle(
          color: tertiaryColor,
          fontSize: 9,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 55,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.person_search_outlined,
            color: tertiaryColor,
            size: 45,
          ),
          SizedBox(height: 12),
          Text(
            'No customers found',
            style: TextStyle(
              color: primaryColor,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Try another name, phone number, or filter.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: tertiaryColor,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  void _openCustomer(_Customer customer) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CustomerProfileScreen(
          customerId: customer.id,
        ),
      ),
    );
  }

  void _addCustomer() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Add Customer form will be implemented next.',
        ),
      ),
    );
  }

  OutlineInputBorder _inputBorder() {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(
        color: Color(0xFFE2E8F0),
      ),
    );
  }

  String _formatCurrency(double amount) {
    return '₹ ${amount.toStringAsFixed(0)}';
  }
}

class _Customer {
  final String id;
  final String name;
  final String phone;
  final String type;
  final double outstanding;

  const _Customer({
    required this.id,
    required this.name,
    required this.phone,
    required this.type,
    required this.outstanding,
  });

  factory _Customer.fromJson(Map<String, dynamic> json) {
    return _Customer(
      id: json['_id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unnamed Customer',
      phone: json['phone']?.toString() ?? '',
      type: json['customerType']?.toString().toUpperCase() ??
          'CUSTOMER',
      outstanding: _parseAmount(json['outstanding']),
    );
  }

  static double _parseAmount(dynamic value) {
    if (value == null) {
      return 0;
    }

    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value.toString()) ?? 0;
  }
}

