// orders_list_screen.dart
//
// Orders history with simple filters.

import 'package:flutter/material.dart';

import '../../core/extensions.dart';
import '../../data/models/enums.dart';
import '../../data/models/order.dart';
import '../../data/repositories/order_repository.dart';
import '../../widgets/status_chip.dart';
import 'order_detail_screen.dart';

class OrdersListScreen extends StatefulWidget {
  const OrdersListScreen({super.key});

  @override
  State<OrdersListScreen> createState() => _OrdersListScreenState();
}

class _OrdersListScreenState extends State<OrdersListScreen> {
  OrderStatus? _status;
  OrderSource? _source;
  List<Order> _orders = [];

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() {
      _orders = OrderRepository.instance.filter(status: _status, source: _source);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<OrderStatus?>(
                    // ignore: deprecated_member_use
                    value: _status,
                    decoration: const InputDecoration(isDense: true, labelText: 'Status'),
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
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<OrderSource?>(
                    // ignore: deprecated_member_use
                    value: _source,
                    decoration: const InputDecoration(isDense: true, labelText: 'Type'),
                    items: const [
                      DropdownMenuItem(value: null, child: Text('All')),
                      DropdownMenuItem(value: OrderSource.guest, child: Text('Guest')),
                      DropdownMenuItem(value: OrderSource.local, child: Text('Local')),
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
            child: _orders.isEmpty
                ? Center(
                    child: Text(
                      'No orders match.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  )
                : ListView.separated(
                    itemCount: _orders.length,
                    // ignore: unnecessary_underscores
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final o = _orders[i];
                      return ListTile(
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => OrderDetailScreen(orderId: o.id),
                            ),
                          );
                          _reload();
                        },
                        title: Text(o.displayParty, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(
                          '${o.createdAt.friendlyDate} · ${o.total.asPkr}'
                          ' · ${o.source.label}',
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            StatusChip.order(status: o.status),
                            const SizedBox(height: 4),
                            StatusChip.payment(status: o.paymentStatus),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}