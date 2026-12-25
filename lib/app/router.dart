// router.dart
//
// Routes table + SplashGate. All screens are now wired to real implementations.
// Screens that need arguments (customer detail, order detail, product form,
// customer form) are pushed via Navigator + MaterialPageRoute — they are not
// in this table.

import 'package:flutter/material.dart';

import '../data/repositories/settings_repository.dart';
import '../features/catalog/products_list_screen.dart';
import '../features/customers/customers_list_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/orders/guest_order_screen.dart';
import '../features/orders/local_order_screen.dart';
import '../features/orders/orders_list_screen.dart';
import '../features/settings/backup_restore_screen.dart';
import '../features/settings/delivery_settings_screen.dart';
import '../features/settings/settings_hub_screen.dart';
import '../features/setup/company_profile_edit_screen.dart';
import '../features/setup/company_setup_screen.dart';

class AppRouter {
  AppRouter._();

  static const String splash = '/';
  static const String companySetup = '/company-setup';
  static const String companyProfileEdit = '/company-profile-edit';
  static const String dashboard = '/dashboard';
  static const String productsList = '/products';
  static const String customersList = '/customers';
  static const String ordersList = '/orders';
  static const String guestOrder = '/guest-order';
  static const String localOrder = '/local-order';
  static const String settingsHub = '/settings';
  static const String deliverySettings = '/delivery-settings';
  static const String backupRestore = '/backup-restore';

  static Map<String, WidgetBuilder> get routes => {
        splash: (_) => const SplashGate(),
        companySetup: (_) => const CompanySetupScreen(),
        companyProfileEdit: (_) => const CompanyProfileEditScreen(),
        dashboard: (_) => const DashboardScreen(),
        productsList: (_) => const ProductsListScreen(),
        customersList: (_) => const CustomersListScreen(),
        ordersList: (_) => const OrdersListScreen(),
        guestOrder: (_) => const GuestOrderScreen(),
        localOrder: (_) => const LocalOrderScreen(),
        settingsHub: (_) => const SettingsHubScreen(),
        deliverySettings: (_) => const DeliverySettingsScreen(),
        backupRestore: (_) => const BackupRestoreScreen(),
      };
}

class SplashGate extends StatefulWidget {
  const SplashGate({super.key});

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _decide());
  }

  Future<void> _decide() async {
    final hasCompany = SettingsRepository.instance.hasCompany();
    if (!mounted) return;
    final target = hasCompany ? AppRouter.dashboard : AppRouter.companySetup;
    Navigator.of(context).pushReplacementNamed(target);
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.water_drop, size: 56, color: Color(0xFF0284C7)),
            SizedBox(height: 20),
            CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}