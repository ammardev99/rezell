// dashboard_screen.dart
//
// Daily summary + quick links + recent orders.

import 'package:flutter/material.dart';

import '../../app/router.dart';
import '../../core/extensions.dart';
import '../../data/models/enums.dart';
import '../../data/models/order.dart';
import '../../data/repositories/order_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../orders/order_detail_screen.dart';
import '../orders/order_type_chooser_sheet.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Future<void> _newOrder() async {
    final type = await OrderTypeChooserSheet.show(context);
    if (type == null || !mounted) return;
    if (type == OrderSource.guest) {
      await Navigator.of(context).pushNamed(AppRouter.guestOrder);
    } else {
      await Navigator.of(context).pushNamed(AppRouter.localOrder);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final company = SettingsRepository.instance.getCompany();
    final summary = OrderRepository.instance.summaryForDay();
    final recent = OrderRepository.instance.getAll().take(5).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rezell'),
        actions: [
          IconButton(
            onPressed: () async {
              await Navigator.of(context).pushNamed(AppRouter.settingsHub);
              if (mounted) setState(() {});
            },
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => setState(() {}),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Hello, ${company?.businessName ?? 'Supplier'}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              DateTime.now().formattedDate,
              style: context.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.9,
              children: [
                _StatCard(
                  label: 'Orders today',
                  value: '${summary.totalOrders}',
                  icon: Icons.receipt_long_outlined,
                ),
                _StatCard(
                  label: 'Bottles delivered',
                  value: '${summary.bottlesDelivered}',
                  icon: Icons.water_drop_outlined,
                ),
                _StatCard(
                  label: 'Cash collected',
                  value: summary.cashCollected.asPkrCompact,
                  icon: Icons.payments_outlined,
                ),
                _StatCard(
                  label: 'Pending dues',
                  value: summary.pendingDues.asPkrCompact,
                  icon: Icons.schedule_outlined,
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Sections',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _QuickLink(
                    label: 'Catalog',
                    icon: Icons.inventory_2_outlined,
                    onTap: () async {
                      await Navigator.of(context)
                          .pushNamed(AppRouter.productsList);
                      if (mounted) setState(() {});
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickLink(
                    label: 'Customers',
                    icon: Icons.people_outline,
                    onTap: () async {
                      await Navigator.of(context)
                          .pushNamed(AppRouter.customersList);
                      if (mounted) setState(() {});
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickLink(
                    label: 'Orders',
                    icon: Icons.list_alt,
                    onTap: () async {
                      await Navigator.of(context)
                          .pushNamed(AppRouter.ordersList);
                      if (mounted) setState(() {});
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recent orders',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                if (recent.isNotEmpty)
                  TextButton(
                    onPressed: () async {
                      await Navigator.of(context)
                          .pushNamed(AppRouter.ordersList);
                      if (mounted) setState(() {});
                    },
                    child: const Text('View all'),
                  ),
              ],
            ),
            if (recent.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'No orders yet.\nTap "New Order" to start.',
                    textAlign: TextAlign.center,
                    style: context.textTheme.bodyMedium,
                  ),
                ),
              )
            else
              ...recent.map(
                (o) => _RecentOrderTile(
                  order: o,
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => OrderDetailScreen(orderId: o.id),
                      ),
                    );
                    if (mounted) setState(() {});
                  },
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _newOrder,
        icon: const Icon(Icons.add),
        label: const Text('New Order'),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, size: 20, color: colors.primary),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(label, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickLink extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const _QuickLink({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            children: [
              Icon(icon, size: 22, color: colors.primary),
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentOrderTile extends StatelessWidget {
  final Order order;
  final VoidCallback onTap;
  const _RecentOrderTile({required this.order, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        title: Text(order.displayParty),
        subtitle: Text(
          '${order.items.length} item(s) · ${order.total.asPkr}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        trailing: Text(
          order.createdAt.formattedTime,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    );
  }
}
