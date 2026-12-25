// orders_list_screen.dart
//
// Order history with date-range filter (AppBar), status/source filters, and
// prominent color-coded amounts. Exposes refresh() for the shell.

import 'package:flutter/material.dart';

import '../../core/extensions.dart';
import '../../core/phone_normalizer.dart';
import '../../data/models/enums.dart';
import '../../data/models/order.dart';
import '../../data/repositories/order_repository.dart';
import '../../widgets/status_chip.dart';
import 'order_detail_screen.dart';
import 'order_entry_screen.dart';

enum _DateRangeFilter {
  today('Today'),
  yesterday('Yesterday'),
  weekly('Weekly'),
  monthly('Monthly'),
  all('All');

  final String label;
  const _DateRangeFilter(this.label);
}

class OrdersListScreen extends StatefulWidget {
  const OrdersListScreen({super.key});

  @override
  State<OrdersListScreen> createState() => OrdersListScreenState();
}

class OrdersListScreenState extends State<OrdersListScreen> {
  OrderStatus? _status;
  OrderSource? _source;
  _DateRangeFilter _dateFilter = _DateRangeFilter.today;
  List<Order> _orders = [];

  bool get _hasFilters =>
      _status != null || _source != null || _dateFilter != _DateRangeFilter.all;

  Future<void> _newOrder() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const OrderEntryScreen()));
    _reload();
  }

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void refresh() => _reload();

  bool _matchesDate(DateTime createdAt, _DateRangeFilter filter) {
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final orderDay = DateTime(createdAt.year, createdAt.month, createdAt.day);

    switch (filter) {
      case _DateRangeFilter.today:
        return orderDay == startOfToday;
      case _DateRangeFilter.yesterday:
        final yesterday = startOfToday.subtract(const Duration(days: 1));
        return orderDay == yesterday;
      case _DateRangeFilter.weekly:
        final weekStart = startOfToday.subtract(const Duration(days: 6));
        return !orderDay.isBefore(weekStart) && !orderDay.isAfter(startOfToday);
      case _DateRangeFilter.monthly:
        final monthStart = DateTime(now.year, now.month, 1);
        return !orderDay.isBefore(monthStart) &&
            !orderDay.isAfter(startOfToday);
      case _DateRangeFilter.all:
        return true;
    }
  }

  void _reload() {
    if (!mounted) return;
    final filtered = OrderRepository.instance
        .filter(status: _status, source: _source)
        .where((o) => _matchesDate(o.createdAt, _dateFilter))
        .toList();

    setState(() => _orders = filtered);
  }

  void _clearFilters() {
    _status = null;
    _source = null;
    _dateFilter = _DateRangeFilter.all;
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        title: Text('${_dateFilter.label} · ${_orders.length} Orders'),
        actions: [
          PopupMenuButton<_DateRangeFilter>(
            tooltip: 'Filter by date',
            initialValue: _dateFilter,
            onSelected: (v) {
              _dateFilter = v;
              _reload();
            },
            itemBuilder: (_) => _DateRangeFilter.values
                .map(
                  (f) => PopupMenuItem(
                    value: f,
                    child: Row(
                      children: [
                        Icon(
                          f == _dateFilter
                              ? Icons.check_rounded
                              : Icons.calendar_today_outlined,
                          size: 18,
                          color: f == _dateFilter
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          f.label,
                          style: TextStyle(
                            fontWeight: f == _dateFilter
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
              margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: scheme.onPrimary.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _dateFilter.label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.arrow_drop_down_rounded,
                    size: 18,
                    color: scheme.onPrimary,
                  ),
                ],
              ),
            ),
          ),
          if (_status != null || _source != null)
            IconButton(
              tooltip: 'Clear filters',
              onPressed: _clearFilters,
              icon: const Icon(Icons.filter_alt_off_outlined),
            ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            decoration: BoxDecoration(
              color: scheme.surface,
              border: Border(
                bottom: BorderSide(
                  color: scheme.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<OrderStatus?>(
                    initialValue: _status,
                    isExpanded: true,
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: 'Status',
                      filled: true,
                      fillColor: scheme.surfaceContainerLowest,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('All')),
                      ...OrderStatus.values.map(
                        (s) => DropdownMenuItem(value: s, child: Text(s.label)),
                      ),
                    ],
                    onChanged: (v) {
                      _status = v;
                      _reload();
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<OrderSource?>(
                    initialValue: _source,
                    isExpanded: true,
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: 'Type',
                      filled: true,
                      fillColor: scheme.surfaceContainerLowest,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(value: null, child: Text('All')),
                      DropdownMenuItem(
                        value: OrderSource.guest,
                        child: Text('Guest'),
                      ),
                      DropdownMenuItem(
                        value: OrderSource.local,
                        child: Text('Local'),
                      ),
                    ],
                    onChanged: (v) {
                      _source = v;
                      _reload();
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => _reload(),
              child: _orders.isEmpty
                  ? ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        const SizedBox(height: 64),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            vertical: 32,
                            horizontal: 20,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: scheme.outlineVariant.withValues(
                                alpha: 0.7,
                              ),
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: scheme.primaryContainer.withValues(
                                    alpha: 0.55,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  _hasFilters
                                      ? Icons.filter_alt_off_outlined
                                      : Icons.receipt_long_outlined,
                                  size: 30,
                                  color: scheme.primary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _hasFilters
                                    ? 'No orders match filters'
                                    : 'No orders yet',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _hasFilters
                                    ? 'Try switching date range or clearing filters.'
                                    : 'Created orders will appear here.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              if (_hasFilters) ...[
                                const SizedBox(height: 14),
                                OutlinedButton(
                                  onPressed: _clearFilters,
                                  child: const Text('Show all orders'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
                      itemCount: _orders.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final o = _orders[i];
                        final isGuest = o.source == OrderSource.guest;
                        final isPaid = o.paymentStatus == PaymentStatus.paid;
                        final amountColor = isPaid
                            ? Colors.green.shade700
                            : Colors.orange.shade800;
                        final hasPhone = o.customerPhone != null &&
                            o.customerPhone!.trim().isNotEmpty;
                        final hasAddress = o.deliveryAddress != null &&
                            o.deliveryAddress!.trim().isNotEmpty;

                        return Card(
                          elevation: 0,
                          margin: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: scheme.outlineVariant.withValues(
                                alpha: 0.65,
                              ),
                            ),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () async {
                              await Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      OrderDetailScreen(orderId: o.id),
                                ),
                              );
                              _reload();
                            },
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: isGuest
                                          ? scheme.secondaryContainer.withValues(
                                              alpha: 0.65,
                                            )
                                          : scheme.primaryContainer.withValues(
                                              alpha: 0.65,
                                            ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      isGuest
                                          ? Icons.person_outline
                                          : Icons.verified_user_outlined,
                                      size: 20,
                                      color: isGuest
                                          ? scheme.onSecondaryContainer
                                          : scheme.onPrimaryContainer,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                o.displayParty,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              o.total.asMoney,
                                              style: theme.textTheme.titleSmall
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w800,
                                                    color: amountColor,
                                                  ),
                                            ),
                                          ],
                                        ),
                                        if (hasPhone) ...[
                                          const SizedBox(height: 2),
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.phone_outlined,
                                                size: 13,
                                                color: scheme.onSurfaceVariant,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                PhoneNormalizer.display(
                                                  o.customerPhone!,
                                                ),
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                      color: scheme
                                                          .onSurfaceVariant,
                                                      fontWeight: FontWeight.w500,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ],
                                        if (hasAddress) ...[
                                          const SizedBox(height: 4),
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Icon(
                                                Icons.location_on_outlined,
                                                size: 14,
                                                color: scheme.onSurfaceVariant,
                                              ),
                                              const SizedBox(width: 4),
                                              Expanded(
                                                child: Text(
                                                  o.deliveryAddress!,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: theme.textTheme.bodySmall
                                                      ?.copyWith(
                                                        color:
                                                            scheme.onSurface,
                                                      ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                '${o.createdAt.friendlyDate} · ${o.source.label}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                      color: scheme
                                                          .onSurfaceVariant,
                                                    ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            StatusChip.order(status: o.status),
                                            const SizedBox(width: 4),
                                            StatusChip.payment(
                                              status: o.paymentStatus,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _newOrder,
        icon: const Icon(Icons.add),
        label: const Text('New order'),
      ),
    );
  }
}
