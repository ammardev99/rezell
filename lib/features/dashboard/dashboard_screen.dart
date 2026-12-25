// dashboard_screen.dart
//
// Summary with banner, period filter, stats, recent orders. Exposes refresh()
// so the shell can trigger a reload after order flows.

import 'package:flutter/material.dart';

import '../../core/extensions.dart';
import '../../data/models/enums.dart';
import '../../data/models/order.dart';
import '../../data/repositories/order_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../orders/order_detail_screen.dart';

enum _DashboardPeriod {
  today('Today', "Today's Overview"),
  yesterday('Yesterday', "Yesterday's Overview"),
  weekly('Weekly', 'Last 7 Days'),
  monthly('Monthly', 'This Month'),
  all('All', 'All-Time Overview');

  final String label;
  final String heading;
  const _DashboardPeriod(this.label, this.heading);
}

class _PeriodStats {
  final int totalOrders;
  final int bottlesDelivered;
  final double cashCollected;
  final double pendingDues;

  const _PeriodStats({
    required this.totalOrders,
    required this.bottlesDelivered,
    required this.cashCollected,
    required this.pendingDues,
  });
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => DashboardScreenState();
}

class DashboardScreenState extends State<DashboardScreen> {
  _DashboardPeriod _period = _DashboardPeriod.today;

  void refresh() {
    if (mounted) setState(() {});
  }

  bool _matchesPeriod(DateTime createdAt, _DashboardPeriod period) {
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final orderDay = DateTime(createdAt.year, createdAt.month, createdAt.day);

    switch (period) {
      case _DashboardPeriod.today:
        return orderDay == startOfToday;
      case _DashboardPeriod.yesterday:
        final yesterday = startOfToday.subtract(const Duration(days: 1));
        return orderDay == yesterday;
      case _DashboardPeriod.weekly:
        final weekStart = startOfToday.subtract(const Duration(days: 6));
        return !orderDay.isBefore(weekStart) && !orderDay.isAfter(startOfToday);
      case _DashboardPeriod.monthly:
        final monthStart = DateTime(now.year, now.month, 1);
        return !orderDay.isBefore(monthStart) && !orderDay.isAfter(startOfToday);
      case _DashboardPeriod.all:
        return true;
    }
  }

  _PeriodStats _computeStats(List<Order> allOrders) {
    final orders = allOrders
        .where((o) => _matchesPeriod(o.createdAt, _period))
        .toList();

    var bottlesDelivered = 0;
    var cashCollected = 0.0;
    var pendingDues = 0.0;

    for (final order in orders) {
      if (order.status != OrderStatus.cancelled) {
        bottlesDelivered += order.items.fold<int>(
          0,
          (sum, item) => sum + item.quantity,
        );
      }
      if (order.paymentStatus == PaymentStatus.paid) {
        cashCollected += order.total;
      } else if (order.paymentStatus == PaymentStatus.pending) {
        pendingDues += order.total;
      }
    }

    return _PeriodStats(
      totalOrders: orders.length,
      bottlesDelivered: bottlesDelivered,
      cashCollected: cashCollected,
      pendingDues: pendingDues,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final company = SettingsRepository.instance.getCompany();
    final allOrders = OrderRepository.instance.getAll();
    final summary = _computeStats(allOrders);
    final recent = allOrders.take(5).toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              company?.businessName ?? 'App',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: refresh,
            child: Text(
              DateTime.now().formattedDate,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onPrimary.withValues(alpha: 0.8),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => setState(() {}),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            // Banner
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AspectRatio(
                aspectRatio: 2.8,
                child: Image.asset(
                  'assets/images/dashboard_banner.png',
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          scheme.primary,
                          scheme.primary.withValues(alpha: 0.72),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.water_drop_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Daily deliveries',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${summary.totalOrders} order${summary.totalOrders == 1 ? '' : 's'} · ${_period.label.toLowerCase()}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _period.heading,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                PopupMenuButton<_DashboardPeriod>(
                  tooltip: 'Filter overview period',
                  initialValue: _period,
                  onSelected: (v) => setState(() => _period = v),
                  itemBuilder: (_) => _DashboardPeriod.values
                      .map(
                        (p) => PopupMenuItem(
                          value: p,
                          child: Row(
                            children: [
                              Icon(
                                p == _period
                                    ? Icons.check_rounded
                                    : Icons.calendar_today_outlined,
                                size: 18,
                                color: p == _period
                                    ? scheme.primary
                                    : scheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                p.label,
                                style: TextStyle(
                                  fontWeight: p == _period
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.secondaryContainer.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: scheme.outlineVariant.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Icon(
                        //   Icons.filter_list_rounded,
                        //   size: 15,
                        //   color: scheme.onSecondaryContainer,
                        // ),
                        // const SizedBox(width: 5),
                        Text(
                          _period.label,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSecondaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.arrow_drop_down_rounded,
                          size: 18,
                          color: scheme.onSecondaryContainer,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.65,
              children: [
                _StatCard(
                  label: 'Orders',
                  value: '${summary.totalOrders}',
                  icon: Icons.receipt_long_outlined,
                  accent: scheme.primary,
                ),
                _StatCard(
                  label: 'Delivered',
                  value: '${summary.bottlesDelivered}',
                  icon: Icons.water_drop_outlined,
                  accent: scheme.secondary,
                ),
                _StatCard(
                  label: 'Sales',
                  value: summary.cashCollected.asMoneyCompact,
                  icon: Icons.payments_outlined,
                  accent: Colors.green.shade700,
                ),
                _StatCard(
                  label: 'Pending',
                  value: summary.pendingDues.asMoneyCompact,
                  icon: Icons.schedule_outlined,
                  accent: summary.pendingDues > 0
                      ? scheme.error
                      : scheme.onSurfaceVariant,
                ),
              ],
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Orders',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (recent.isNotEmpty)
                  Text(
                    'Last ${recent.length}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (recent.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 28,
                  horizontal: 20,
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: scheme.outlineVariant.withValues(alpha: 0.7),
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.inbox_outlined,
                      size: 36,
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'No orders yet',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap the Orders button at the bottom to create your first delivery.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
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
                    refresh();
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 18, color: accent),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.65)),
      ),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        leading: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: scheme.secondaryContainer.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            Icons.receipt_long_outlined,
            size: 18,
            color: scheme.onSecondaryContainer,
          ),
        ),
        title: Text(
          order.displayParty,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${order.items.length} item${order.items.length == 1 ? '' : 's'} · ${order.total.asMoney}',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        trailing: Text(
          order.createdAt.formattedTime,
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
