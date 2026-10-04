import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_colors.dart';
import '../providers/auth_provider.dart';
import '../providers/branch_provider.dart';

class NavigationItem {
  final String title;
  final IconData icon;
  final String route;
  final String? badge;
  final String category;

  const NavigationItem({
    required this.title,
    required this.icon,
    required this.route,
    required this.category,
    this.badge,
  });
}

class AppSidebar extends StatelessWidget {
  final String currentRoute;
  final ValueChanged<String> onNavigate;

  const AppSidebar({
    super.key,
    required this.currentRoute,
    required this.onNavigate,
  });

  static const List<NavigationItem> mainItems = [
    // 1. Core & Sales
    NavigationItem(
      title: 'Dashboard',
      icon: Icons.dashboard_outlined,
      route: '/dashboard',
      category: 'Sales & Orders',
    ),
    NavigationItem(
      title: 'Sales & Invoices',
      icon: Icons.point_of_sale_outlined,
      route: '/sales',
      category: 'Sales & Orders',
    ),
    NavigationItem(
      title: 'Orders & Deliveries',
      icon: Icons.local_shipping_outlined,
      route: '/orders',
      category: 'Sales & Orders',
    ),
    NavigationItem(
      title: 'Sales Returns',
      icon: Icons.assignment_return_outlined,
      route: '/sales-returns',
      category: 'Sales & Orders',
    ),

    // 2. Customer Khata & CRM
    NavigationItem(
      title: 'Customers',
      icon: Icons.people_outline,
      route: '/customers',
      category: 'Customer Khata',
    ),
    NavigationItem(
      title: 'Customer Sites',
      icon: Icons.location_city_outlined,
      route: '/customer-sites',
      category: 'Customer Khata',
    ),
    NavigationItem(
      title: 'Customer Ledger',
      icon: Icons.receipt_long_outlined,
      route: '/customer-ledger',
      category: 'Customer Khata',
    ),
    NavigationItem(
      title: 'Receive Payment',
      icon: Icons.payments_outlined,
      route: '/payments/receive',
      category: 'Customer Khata',
    ),

    // 3. Products & Stock
    NavigationItem(
      title: 'Products',
      icon: Icons.inventory_2_outlined,
      route: '/products',
      category: 'Stock & Inventory',
    ),
    NavigationItem(
      title: 'Inventory',
      icon: Icons.warehouse_outlined,
      route: '/inventory',
      category: 'Stock & Inventory',
    ),
    NavigationItem(
      title: 'Stock Receipts',
      icon: Icons.input_outlined,
      route: '/stock-receipts',
      category: 'Stock & Inventory',
    ),
    NavigationItem(
      title: 'Stock Transfers',
      icon: Icons.sync_alt_outlined,
      route: '/stock-transfers',
      category: 'Stock & Inventory',
    ),

    // 4. Purchases & Vendors
    NavigationItem(
      title: 'Purchases',
      icon: Icons.shopping_cart_outlined,
      route: '/purchases',
      category: 'Purchases & Vendors',
    ),
    NavigationItem(
      title: 'Suppliers',
      icon: Icons.local_shipping,
      route: '/suppliers',
      category: 'Purchases & Vendors',
    ),

    // 5. Operations & Books
    NavigationItem(
      title: 'Expenses',
      icon: Icons.account_balance_wallet_outlined,
      route: '/expenses',
      category: 'Operations & Books',
    ),
    NavigationItem(
      title: 'Labour',
      icon: Icons.engineering_outlined,
      route: '/labour',
      category: 'Operations & Books',
    ),
    NavigationItem(
      title: 'Daily Books',
      icon: Icons.menu_book_outlined,
      route: '/daily-books',
      category: 'Operations & Books',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final branch = context.watch<BranchProvider>();
    final user = auth.user;

    return Container(
      width: 260,
      height: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.primaryDark,
        border: Border(
          right: BorderSide(color: Color(0xFF1E293B), width: 1),
        ),
      ),
      child: Column(
        children: [
          // Logo & Branding Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Color(0xFF1E293B)),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accent.withValues(alpha: 0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Text(
                      'DCD',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dipika Cement Depo',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          letterSpacing: -0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'MSME ERP System',
                        style: TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Active Branch Indicator
          Container(
            margin: const EdgeInsets.fromLTRB(10, 10, 10, 4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF334155)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.store,
                  size: 16,
                  color: branch.isAllBranches
                      ? AppColors.allBranchesBadge
                      : (branch.selectedBranch?.isDcd01 == true
                          ? AppColors.dcd01Badge
                          : AppColors.dcd02Badge),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    branch.isAllBranches
                        ? 'All Branches Active'
                        : '${branch.selectedBranch?.code} • ${branch.selectedBranch?.address ?? ''}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

          // Navigation Links
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              itemCount: mainItems.length,
              itemBuilder: (context, index) {
                final item = mainItems[index];
                final isSelected = currentRoute == item.route ||
                    (item.route != '/dashboard' && currentRoute.startsWith('${item.route}/'));

                final showHeader = index == 0 ||
                    mainItems[index - 1].category != item.category;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (showHeader)
                      Padding(
                        padding: const EdgeInsets.only(
                          left: 12,
                          top: 12,
                          bottom: 4,
                        ),
                        child: Text(
                          item.category.toUpperCase(),
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => onNavigate(item.route),
                          borderRadius: BorderRadius.circular(8),
                          hoverColor: const Color(0xFF1E293B),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8.5,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFF2563EB)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  item.icon,
                                  size: 17,
                                  color: isSelected
                                      ? Colors.white
                                      : const Color(0xFF94A3B8),
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Text(
                                    item.title,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: isSelected
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? Colors.white
                                          : const Color(0xFFCBD5E1),
                                    ),
                                  ),
                                ),
                                if (item.badge != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.accent,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      item.badge!,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

          // User Profile & Logout Section
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: Color(0xFF1E293B)),
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.primaryLight,
                  child: Text(
                    user != null && user.name.isNotEmpty
                        ? user.name.substring(0, 1).toUpperCase()
                        : 'U',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        user?.name ?? 'Staff User',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        user?.employeeCode ?? 'Staff',
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Logout',
                  icon: const Icon(
                    Icons.logout,
                    size: 17,
                    color: Color(0xFF94A3B8),
                  ),
                  onPressed: () {
                    auth.logout();
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
