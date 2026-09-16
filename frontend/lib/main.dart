import 'package:flutter/material.dart';

import 'screens/auth/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/customers/customers_screen.dart';

void main() {
  runApp(const DipikaCementApp());
}

class DipikaCementApp extends StatelessWidget {
  const DipikaCementApp({super.key});

  // ============================================================
  // DEVELOPMENT SCREEN PREVIEW
  // ============================================================
  //
  // Set this to:
  //
  // 'app'       → Real app flow: Splash → Login → Dashboard
  // 'splash'    → Preview Splash Screen only
  // 'login'     → Preview Login Screen only
  // 'dashboard' → Preview Dashboard Screen only
  //
  // ============================================================

  static const String previewMode = 'app';

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dipika Cement Depo',
      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        useMaterial3: true,

        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFF97316),
        ),

        scaffoldBackgroundColor: const Color(0xFFF1F5F9),

        fontFamily: 'Roboto',
      ),

      home: _getStartingScreen(),
    );
  }

  Widget _getStartingScreen() {
    switch (previewMode) {
      case 'splash':
        return const SplashScreen();

      case 'login':
        return const LoginScreen();

      case 'dashboard':
        return const DashboardScreen();

      case 'customers':
        return const CustomersScreen();

      case 'app':
      default:
        return const SplashScreen();
    }
  }
}