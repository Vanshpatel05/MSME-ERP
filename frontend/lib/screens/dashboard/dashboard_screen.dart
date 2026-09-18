import 'package:flutter/material.dart';

import '../customers/customers_screen.dart';
import '../sales/sales_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // DCD brand colors
  static const Color primaryColor = Color(0xFF1E293B);
  static const Color secondaryColor = Color(0xFFF97316);
  static const Color tertiaryColor = Color(0xFF64748B);
  static const Color backgroundColor = Color(0xFFF1F5F9);

  int _periodIndex = 0;
  int _navigationIndex = 0;

  final List<String> _periods = [
    'TODAY',
    'WEEKLY',
    'MONTHLY',
  ];

  final List<_NavigationItem> _navigationItems = [
    _NavigationItem(
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard,
      label: 'HOME',
    ),
    _NavigationItem(
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long,
      label: 'SALES',
    ),
    _NavigationItem(
      icon: Icons.inventory_2_outlined,
      selectedIcon: Icons.inventory_2,
      label: 'STOCK',
    ),
    _NavigationItem(
      icon: Icons.people_outline,
      selectedIcon: Icons.people,
      label: 'CUSTOMERS',
    ),
    _NavigationItem(
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet,
      label: 'LEDGER',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: _buildAppBar(),
      body: _buildBody(),
      bottomNavigationBar: _buildBottomNavigation(),
      floatingActionButton: _buildFloatingActionButton(),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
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
            Icons.store_rounded,
            color: secondaryColor,
            size: 26,
          ),
          SizedBox(width: 9),
          Text(
            'Dashboard',
            style: TextStyle(
              color: primaryColor,
              fontWeight: FontWeight.w700,
              fontSize: 20,
            ),
          ),
        ],
      ),
      actions: [
        // Branch selector
        PopupMenuButton<String>(
          icon: const Icon(
            Icons.business_outlined,
            color: primaryColor,
          ),
          tooltip: 'Select branch',
          onSelected: (value) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('$value selected'),
              ),
            );
          },
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: 'DCD-01 • Highway',
              child: Text('DCD-01 • Highway'),
            ),
            PopupMenuItem(
              value: 'DCD-02 • Ganj Bazaar',
              child: Text('DCD-02 • Ganj Bazaar'),
            ),
            PopupMenuItem(
              value: 'All Branches',
              child: Text('All Branches'),
            ),
          ],
        ),

        const SizedBox(width: 4),

        // User
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: CircleAvatar(
            radius: 18,
            backgroundColor: primaryColor,
            child: const Icon(
              Icons.person_outline,
              color: Colors.white,
              size: 21,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBody() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isWide = constraints.maxWidth >= 800;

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
                  _buildPeriodSelector(),

                  const SizedBox(height: 20),

                  _buildSalesCards(),

                  const SizedBox(height: 20),

                  if (isWide)
                    _buildWideContent()
                  else
                    _buildMobileContent(),

                  const SizedBox(height: 90),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPeriodSelector() {
    return Align(
      alignment: Alignment.center,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFE2E8F0),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(
            _periods.length,
            (index) => GestureDetector(
              onTap: () {
                setState(() {
                  _periodIndex = index;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _periodIndex == index
                      ? secondaryColor
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  _periods[index],
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: _periodIndex == index
                        ? Colors.white
                        : primaryColor,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSalesCards() {
    return SizedBox(
      height: 112,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _buildSalesCard(
            title: 'TOTAL SALES',
            amount: '₹ 42,500',
            change: '↑ 12% from yesterday',
            dark: true,
          ),
          const SizedBox(width: 14),
          _buildSalesCard(
            title: 'COLLECTION',
            amount: '₹ 28,000',
            change: '↑ 8% from yesterday',
            dark: false,
          ),
          const SizedBox(width: 14),
          _buildSalesCard(
            title: 'OUTSTANDING',
            amount: '₹ 1,84,500',
            change: 'Customer receivables',
            dark: false,
          ),
        ],
      ),
    );
  }

  Widget _buildSalesCard({
    required String title,
    required String amount,
    required String change,
    required bool dark,
  }) {
    return Container(
      width: 265,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: dark ? primaryColor : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: dark
            ? null
            : Border.all(
                color: const Color(0xFFE2E8F0),
              ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: dark ? Colors.white70 : tertiaryColor,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: .5,
            ),
          ),
          const Spacer(),
          Text(
            amount,
            style: TextStyle(
              color: dark ? Colors.white : primaryColor,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            change,
            style: TextStyle(
              color: dark ? Colors.white70 : tertiaryColor,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWideContent() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            children: [
              _buildCollectionCard(),
              const SizedBox(height: 14),
              _buildSalesTrendCard(),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            children: [
              _buildQuickActionsCard(),
              const SizedBox(height: 14),
              _buildRecentInvoiceCard(),
              const SizedBox(height: 14),
              _buildStockAlertCard(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileContent() {
    return Column(
      children: [
        _buildCollectionCard(),
        const SizedBox(height: 14),
        _buildQuickActionsCard(),
        const SizedBox(height: 14),
        _buildSalesTrendCard(),
        const SizedBox(height: 14),
        _buildRecentInvoiceCard(),
        const SizedBox(height: 14),
        _buildStockAlertCard(),
      ],
    );
  }

  Widget _buildCollectionCard() {
    return _dashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Collection Breakdown',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: primaryColor,
                ),
              ),
              Icon(
                Icons.payments_outlined,
                color: secondaryColor,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _buildCollectionVisual(),
              const SizedBox(width: 24),
              const Expanded(
                child: Column(
                  children: [
                    _MoneyRow(
                      name: 'UPI',
                      amount: '₹ 19,040',
                      iconColor: primaryColor,
                    ),
                    SizedBox(height: 12),
                    _MoneyRow(
                      name: 'Cash',
                      amount: '₹ 8,960',
                      iconColor: secondaryColor,
                    ),
                    Divider(height: 25),
                    _MoneyRow(
                      name: 'TOTAL',
                      amount: '₹ 28,000',
                      iconColor: primaryColor,
                      bold: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCollectionVisual() {
    return Container(
      width: 90,
      height: 90,
      decoration: BoxDecoration(
        color: const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(50),
            border: Border.all(
              color: secondaryColor,
              width: 5,
            ),
          ),
          child: const Center(
            child: Text(
              '66%',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: primaryColor,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionsCard() {
    return _dashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quick Actions',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: primaryColor,
            ),
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 3.4,
            children: [
              _quickAction(
                Icons.add_shopping_cart_outlined,
                'New Sale',
              ),
              _quickAction(
                Icons.inventory_outlined,
                'New Purchase',
              ),
              _quickAction(
                Icons.payments_outlined,
                'Receive Payment',
              ),
              _quickAction(
                Icons.money_off_outlined,
                'Add Expense',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _quickAction(IconData icon, String label) {
    return OutlinedButton.icon(
      onPressed: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$label will open here.'),
          ),
        );
      },
      icon: Icon(
        icon,
        size: 20,
        color: secondaryColor,
      ),
      label: Text(
        label,
        style: const TextStyle(
          color: primaryColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      style: OutlinedButton.styleFrom(
        alignment: Alignment.centerLeft,
        side: const BorderSide(
          color: Color(0xFFE2E8F0),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(7),
        ),
      ),
    );
  }

  Widget _buildSalesTrendCard() {
    return _dashboardCard(
      height: 205,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Sales Trend',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: primaryColor,
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: CustomPaint(
              painter: _SalesTrendPainter(),
              child: const SizedBox.expand(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentInvoiceCard() {
    return _dashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Invoice',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: primaryColor,
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: tertiaryColor,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.receipt_long_outlined,
                  color: primaryColor,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'INV #1042 • JK Cement',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '10:45 AM • UPI',
                      style: TextStyle(
                        fontSize: 12,
                        color: tertiaryColor,
                      ),
                    ),
                  ],
                ),
              ),
              const Text(
                '₹ 2,500',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStockAlertCard() {
    return _dashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: secondaryColor,
              ),
              SizedBox(width: 8),
              Text(
                'Stock Attention',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: primaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _stockRow('AP ACE EXT EML AC2G 10L', '8 Nos'),
          const Divider(height: 18),
          _stockRow('JK Cement 50kg', '12 Bags'),
        ],
      ),
    );
  }

  Widget _stockRow(String product, String stock) {
    return Row(
      children: [
        Expanded(
          child: Text(
            product,
            style: const TextStyle(
              fontSize: 13,
              color: tertiaryColor,
            ),
          ),
        ),
        Text(
          stock,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: secondaryColor,
          ),
        ),
      ],
    );
  }

  Widget _dashboardCard({
    required Widget child,
    double? height,
  }) {
    return Container(
      height: height,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: child,
    );
  }

  Widget _buildBottomNavigation() {
  return BottomNavigationBar(
    currentIndex: _navigationIndex,
    onTap: (index) {
      if (index == 0) {
        // Home
        setState(() {
          _navigationIndex = 0;
        });
        return;
      }

      if (index == 1) {
        // Sales
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const SalesScreen(),
          ),
        );
        return;
      }

      if (index == 3) {
        // Customers
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const CustomersScreen(),
          ),
        );
        return;
      }

      setState(() {
        _navigationIndex = index;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${_navigationItems[index].label} screen will be connected next.',
          ),
        ),
      );
    },
    type: BottomNavigationBarType.fixed,
    backgroundColor: Colors.white,
    selectedItemColor: secondaryColor,
    unselectedItemColor: tertiaryColor,
    selectedFontSize: 10,
    unselectedFontSize: 10,
    elevation: 8,
    items: _navigationItems
        .map(
          (item) => BottomNavigationBarItem(
            icon: Icon(item.icon),
            activeIcon: Icon(item.selectedIcon),
            label: item.label,
          ),
        )
        .toList(),
  );
}

  Widget _buildFloatingActionButton() {
    return FloatingActionButton(
      backgroundColor: secondaryColor,
      foregroundColor: Colors.white,
      elevation: 4,
      onPressed: () {
        _showQuickMenu();
      },
      child: const Icon(
        Icons.add,
        size: 30,
      ),
    );
  }

  void _showQuickMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(18),
        ),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Quick Add',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
                const SizedBox(height: 16),
                _bottomAction(
                  Icons.add_shopping_cart,
                  'New Sale',
                ),
                _bottomAction(
                  Icons.inventory,
                  'New Purchase',
                ),
                _bottomAction(
                  Icons.payments,
                  'Receive Payment',
                ),
                _bottomAction(
                  Icons.money_off,
                  'Add Expense',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _bottomAction(IconData icon, String title) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: const Color(0xFFFFEDD5),
        child: Icon(
          icon,
          color: secondaryColor,
        ),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          color: primaryColor,
        ),
      ),
      trailing: const Icon(
        Icons.arrow_forward_ios,
        size: 15,
        color: tertiaryColor,
      ),
      onTap: () {
        Navigator.pop(context);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$title will open here.'),
          ),
        );
      },
    );
  }
}

class _MoneyRow extends StatelessWidget {
  final String name;
  final String amount;
  final Color iconColor;
  final bool bold;

  const _MoneyRow({
    required this.name,
    required this.amount,
    required this.iconColor,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          Icons.circle,
          size: 10,
          color: iconColor,
        ),
        const SizedBox(width: 6),
        Text(
          name,
          style: TextStyle(
            fontSize: 12,
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            color: const Color(0xFF64748B),
          ),
        ),
        const Spacer(),
        Text(
          amount,
          style: TextStyle(
            fontSize: 12,
            fontWeight: bold ? FontWeight.bold : FontWeight.w600,
            color: const Color(0xFF1E293B),
          ),
        ),
      ],
    );
  }
}

class _NavigationItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const _NavigationItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
}

class _SalesTrendPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFF97316)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final gridPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1;

    for (int i = 1; i <= 3; i++) {
      final y = size.height * i / 4;

      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        gridPaint,
      );
    }

    final points = [
      Offset(size.width * 0.04, size.height * 0.72),
      Offset(size.width * 0.20, size.height * 0.55),
      Offset(size.width * 0.36, size.height * 0.65),
      Offset(size.width * 0.52, size.height * 0.35),
      Offset(size.width * 0.68, size.height * 0.45),
      Offset(size.width * 0.84, size.height * 0.20),
      Offset(size.width * 0.96, size.height * 0.30),
    ];

    final path = Path();

    path.moveTo(points.first.dx, points.first.dy);

    for (int i = 1; i < points.length; i++) {
      path.lineTo(
        points[i].dx,
        points[i].dy,
      );
    }

    canvas.drawPath(path, paint);

    for (final point in points) {
      canvas.drawCircle(
        point,
        4,
        Paint()
          ..color = const Color(0xFFF97316)
          ..style = PaintingStyle.fill,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}

