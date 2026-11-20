import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'core/network/api_client.dart';
import 'core/storage/local_storage.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/branch_provider.dart';
import 'providers/customer_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/inventory_provider.dart';
import 'providers/operations_provider.dart';
import 'providers/product_provider.dart';
import 'providers/sale_provider.dart';
import 'providers/sales_return_provider.dart';
import 'repositories/auth_repository.dart';
import 'repositories/branch_repository.dart';
import 'repositories/customer_repository.dart';
import 'repositories/inventory_repository.dart';
import 'repositories/operations_repository.dart';
import 'repositories/order_repository.dart';
import 'repositories/payment_repository.dart';
import 'repositories/product_repository.dart';
import 'repositories/sale_repository.dart';
import 'repositories/sales_return_repository.dart';
import 'routing/app_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialize local persistent storage
  final localStorage = await LocalStorage.create();

  // 2. Initialize networking API client
  final apiClient = ApiClient(storage: localStorage);

  // 3. Initialize authoritative repositories
  final authRepository = AuthRepository(apiClient: apiClient, storage: localStorage);
  final branchRepository = BranchRepository(apiClient: apiClient);
  final customerRepository = CustomerRepository(apiClient: apiClient);
  final productRepository = ProductRepository(apiClient: apiClient);
  final saleRepository = SaleRepository(apiClient: apiClient);
  final paymentRepository = PaymentRepository(apiClient: apiClient);
  final salesReturnRepository = SalesReturnRepository(apiClient: apiClient);
  final orderRepository = OrderRepository(apiClient: apiClient);
  final inventoryRepository = InventoryRepository(apiClient: apiClient);
  final operationsRepository = OperationsRepository(apiClient: apiClient);

  final authProvider = AuthProvider(authRepository: authRepository);
  apiClient.onUnauthorized = () {
    authProvider.logout();
  };

  runApp(
    MultiProvider(
      providers: [
        // Repositories for low-level or direct access
        Provider<AuthRepository>.value(value: authRepository),
        Provider<BranchRepository>.value(value: branchRepository),
        Provider<CustomerRepository>.value(value: customerRepository),
        Provider<ProductRepository>.value(value: productRepository),
        Provider<SaleRepository>.value(value: saleRepository),
        Provider<PaymentRepository>.value(value: paymentRepository),
        Provider<SalesReturnRepository>.value(value: salesReturnRepository),
        Provider<OrderRepository>.value(value: orderRepository),
        Provider<InventoryRepository>.value(value: inventoryRepository),
        Provider<OperationsRepository>.value(value: operationsRepository),

        // Reactive State Providers
        ChangeNotifierProvider<AuthProvider>.value(
          value: authProvider,
        ),
        ChangeNotifierProvider<BranchProvider>(
          create: (_) => BranchProvider(
            branchRepository: branchRepository,
            storage: localStorage,
          ),
        ),
        ChangeNotifierProvider<DashboardProvider>(
          create: (_) => DashboardProvider(
            operationsRepository: operationsRepository,
            customerRepository: customerRepository,
            saleRepository: saleRepository,
            inventoryRepository: inventoryRepository,
          ),
        ),
        ChangeNotifierProvider<CustomerProvider>(
          create: (_) => CustomerProvider(
            customerRepository: customerRepository,
            saleRepository: saleRepository,
            paymentRepository: paymentRepository,
          ),
        ),
        ChangeNotifierProvider<ProductProvider>(
          create: (_) => ProductProvider(
            productRepository: productRepository,
          ),
        ),
        ChangeNotifierProvider<SaleProvider>(
          create: (_) => SaleProvider(
            saleRepository: saleRepository,
            paymentRepository: paymentRepository,
          ),
        ),
        ChangeNotifierProvider<SalesReturnProvider>(
          create: (_) => SalesReturnProvider(
            salesReturnRepository: salesReturnRepository,
            saleRepository: saleRepository,
          ),
        ),
        ChangeNotifierProvider<InventoryProvider>(
          create: (_) => InventoryProvider(
            inventoryRepository: inventoryRepository,
            productRepository: productRepository,
          ),
        ),
        ChangeNotifierProvider<OperationsProvider>(
          create: (_) => OperationsProvider(
            operationsRepository: operationsRepository,
            orderRepository: orderRepository,
          ),
        ),
      ],
      child: const DcdErpApp(),
    ),
  );
}

class DcdErpApp extends StatefulWidget {
  const DcdErpApp({super.key});

  @override
  State<DcdErpApp> createState() => _DcdErpAppState();
}

class _DcdErpAppState extends State<DcdErpApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    final authProvider = context.read<AuthProvider>();
    _router = AppRouter.createRouter(authProvider);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Dipika Cement Depo - MSME ERP',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: _router,
    );
  }
}
