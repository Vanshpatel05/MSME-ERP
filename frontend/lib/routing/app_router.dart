import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/splash_screen.dart';
import '../screens/customers/customer_detail_screen.dart';
import '../screens/customers/customer_ledger_screen.dart';
import '../screens/customers/customer_list_screen.dart';
import '../screens/customers/customer_sites_screen.dart';
import '../screens/customers/receive_payment_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/inventory/inventory_screen.dart';
import '../screens/operations/daily_books_screen.dart';
import '../screens/operations/expenses_screen.dart';
import '../screens/operations/labour_screen.dart';
import '../screens/operations/stock_receipts_screen.dart';
import '../screens/operations/stock_transfers_screen.dart';
import '../screens/orders/orders_screen.dart';
import '../screens/products/product_list_screen.dart';
import '../screens/purchases/purchases_screen.dart';
import '../screens/sales/create_sale_screen.dart';
import '../screens/sales/edit_sale_screen.dart';
import '../screens/sales/sale_detail_screen.dart';
import '../screens/sales/sales_list_screen.dart';
import '../screens/sales/sales_return_screen.dart';
import '../screens/suppliers/suppliers_screen.dart';

class AppRouter {
  static GoRouter createRouter(AuthProvider authProvider) {
    return GoRouter(
      initialLocation: '/',
      refreshListenable: authProvider,
      redirect: (context, state) {
        final isAuth = authProvider.isAuthenticated;
        final loc = state.matchedLocation;

        if (loc == '/') {
          return null; // Splash handles redirection
        }

        if (!isAuth && loc != '/login') {
          return '/login';
        }

        if (isAuth && loc == '/login') {
          return '/dashboard';
        }

        return null;
      },
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: '/dashboard',
          builder: (context, state) => const DashboardScreen(),
        ),
        // 1. Sales module routes
        GoRoute(
          path: '/sales',
          builder: (context, state) => const SalesListScreen(),
          routes: [
            GoRoute(
              path: 'create',
              builder: (context, state) => const CreateSaleScreen(),
            ),
            GoRoute(
              path: ':id',
              builder: (context, state) {
                final id = state.pathParameters['id']!;
                return SaleDetailScreen(saleId: id);
              },
            ),
          ],
        ),
        GoRoute(
          path: '/sales/edit/:id',
          builder: (context, state) {
            final id = state.pathParameters['id']!;
            return EditSaleScreen(saleId: id);
          },
        ),
        GoRoute(
          path: '/sales-returns',
          builder: (context, state) => SalesReturnScreen(
            initialSaleId: state.uri.queryParameters['saleId'],
          ),
        ),
        // 2. Orders & Deliveries
        GoRoute(
          path: '/orders',
          builder: (context, state) => const OrdersScreen(),
        ),
        // 3. Customers & Khata module routes
        GoRoute(
          path: '/customers',
          builder: (context, state) => const CustomerListScreen(),
          routes: [
            GoRoute(
              path: ':id',
              builder: (context, state) {
                final id = state.pathParameters['id']!;
                return CustomerDetailScreen(customerId: id);
              },
            ),
          ],
        ),
        GoRoute(
          path: '/customer-sites',
          builder: (context, state) => const CustomerSitesScreen(),
        ),
        GoRoute(
          path: '/customer-ledger',
          builder: (context, state) => CustomerLedgerScreen(
            customerId: state.uri.queryParameters['customer'],
          ),
        ),
        GoRoute(
          path: '/payments/receive',
          builder: (context, state) => const ReceivePaymentScreen(),
        ),
        // 4. Products catalogue
        GoRoute(
          path: '/products',
          builder: (context, state) => const ProductListScreen(),
        ),
        // 5. Branch inventory & stock
        GoRoute(
          path: '/inventory',
          builder: (context, state) => const InventoryScreen(),
        ),
        // 6. Purchases & Suppliers
        GoRoute(
          path: '/purchases',
          builder: (context, state) => const PurchasesScreen(),
        ),
        GoRoute(
          path: '/suppliers',
          builder: (context, state) => const SuppliersScreen(),
        ),
        // 7. Operations & Logistics
        GoRoute(
          path: '/stock-transfers',
          builder: (context, state) => const StockTransfersScreen(),
        ),
        GoRoute(
          path: '/stock-receipts',
          builder: (context, state) => const StockReceiptsScreen(),
        ),
        GoRoute(
          path: '/expenses',
          builder: (context, state) => const ExpensesScreen(),
        ),
        GoRoute(
          path: '/labour',
          builder: (context, state) => const LabourScreen(),
        ),
        GoRoute(
          path: '/daily-books',
          builder: (context, state) => const DailyBooksScreen(),
        ),
      ],
      errorBuilder: (context, state) => Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text('Page not found: ${state.matchedLocation}'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => context.go('/dashboard'),
                child: const Text('Back to Dashboard'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
