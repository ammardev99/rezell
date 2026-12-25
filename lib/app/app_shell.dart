// app_shell.dart
//
// Bottom navigation shell: Dashboard | Items | (Orders) | Customers | Menu.
// The center Orders button is a raised FAB. When you are already on Orders,
// tapping it opens the New Order chooser.

import 'package:flutter/material.dart';

import '../data/models/enums.dart';
import '../features/catalog/products_list_screen.dart';
import '../features/customers/customers_list_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/orders/order_type_chooser_sheet.dart';
import '../features/orders/orders_list_screen.dart';
import '../features/settings/settings_hub_screen.dart';
import 'router.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 2;

  final _dashboardKey = GlobalKey<DashboardScreenState>();
  final _ordersKey = GlobalKey<OrdersListScreenState>();

  Future<void> _onFabTap() async {
    if (_index != 2) {
      setState(() => _index = 2);
      return;
    }
    // Already on Orders — open New Order chooser.
    final type = await OrderTypeChooserSheet.show(context);
    if (type == null || !mounted) return;
    if (type == OrderSource.guest) {
      // await Navigator.of(context).pushNamed(AppRouter.guestOrder);
      await Navigator.of(context).pushNamed(AppRouter.orderEntry);
    } else {
      // await Navigator.of(context).pushNamed(AppRouter.localOrder);
      await Navigator.of(context).pushNamed(AppRouter.orderEntry);
    }
    if (!mounted) return;
    _dashboardKey.currentState?.refresh();
    _ordersKey.currentState?.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          DashboardScreen(key: _dashboardKey),
          const ProductsListScreen(),
          OrdersListScreen(key: _ordersKey),
          const CustomersListScreen(),
          const SettingsHubScreen(),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        onPressed: _onFabTap,
        elevation: 4,
        backgroundColor: _index == 2
            ? colors.primary
            : colors.surfaceContainerHighest,
        shape: const CircleBorder(),
        child: Icon(
          _index == 2 ? Icons.receipt_long : Icons.receipt_long_outlined,
          color: _index == 2 ? colors.onPrimary : colors.onSurfaceVariant,
        ),
      ),
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        padding: EdgeInsets.zero,
        height: 64,
        child: Row(
          children: [
            Expanded(
              child: _BarItem(
                index: 0,
                current: _index,
                icon: Icons.dashboard_outlined,
                activeIcon: Icons.dashboard,
                label: 'Dashboard',
                onTap: (i) => setState(() => _index = i),
              ),
            ),
            Expanded(
              child: _BarItem(
                index: 1,
                current: _index,
                icon: Icons.inventory_2_outlined,
                activeIcon: Icons.inventory_2,
                label: 'Items',
                onTap: (i) => setState(() => _index = i),
              ),
            ),
            const SizedBox(width: 64), // space for center FAB
            Expanded(
              child: _BarItem(
                index: 3,
                current: _index,
                icon: Icons.people_outline,
                activeIcon: Icons.people,
                label: 'Customers',
                onTap: (i) => setState(() => _index = i),
              ),
            ),
            Expanded(
              child: _BarItem(
                index: 4,
                current: _index,
                icon: Icons.menu,
                activeIcon: Icons.menu_open,
                label: 'Menu',
                onTap: (i) => setState(() => _index = i),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarItem extends StatelessWidget {
  final int index;
  final int current;
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final ValueChanged<int> onTap;

  const _BarItem({
    required this.index,
    required this.current,
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final selected = index == current;
    final colors = Theme.of(context).colorScheme;
    final color = selected ? colors.primary : colors.onSurfaceVariant;
    return InkWell(
      onTap: () => onTap(index),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(selected ? activeIcon : icon, size: 22, color: color),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: color,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
