// order_detail_screen.dart
//
// Order detail + status transitions + payment toggle.

import 'package:flutter/material.dart';

import '../../core/extensions.dart';
import '../../data/models/enums.dart';
import '../../data/models/order.dart';
import '../../data/repositories/order_repository.dart';
import '../../widgets/payment_toggle.dart';
import '../../widgets/status_chip.dart';

class OrderDetailScreen extends StatefulWidget {
  final String orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  Order? _order;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() => _order = OrderRepository.instance.getById(widget.orderId));
  }

  Future<void> _setStatus(OrderStatus s) async {
    await OrderRepository.instance.updateStatus(widget.orderId, s);
    _reload();
  }

  Future<void> _setPayment(PaymentStatus s) async {
    await OrderRepository.instance.updatePaymentStatus(widget.orderId, s);
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final o = _order;
    if (o == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Order')),
        body: const Center(child: Text('Order not found')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('Order ${o.id.split('_').last}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              StatusChip.order(status: o.status),
              const SizedBox(width: 6),
              StatusChip.payment(status: o.paymentStatus),
            ],
          ),
          const SizedBox(height: 12),
          Text(o.displayParty, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          Text(o.createdAt.formattedDateTime, style: Theme.of(context).textTheme.bodySmall),
          if (o.deliveryAddress != null && o.deliveryAddress!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(o.deliveryAddress!, style: Theme.of(context).textTheme.bodyMedium),
          ],
          const SizedBox(height: 16),
          const Text('Items', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          ...o.items.map((i) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(child: Text('${i.quantity}× ${i.label}')),
                    Text(i.lineTotal.asPkr),
                  ],
                ),
              )),
          const Divider(),
          _Row(label: 'Subtotal', value: o.subtotal.asPkr),
          _Row(label: 'Delivery fee', value: o.deliveryFee.asPkr),
          _Row(label: 'Total', value: o.total.asPkr, bold: true),
          if (o.emptiesReturned.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('Empties returned', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              children: o.emptiesReturned.entries
                  .map((e) => Chip(label: Text('${e.value}× ${e.key}')))
                  .toList(),
            ),
          ],
          if (o.notes != null && o.notes!.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('Notes', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(o.notes!),
          ],
          const SizedBox(height: 24),
          if (o.status != OrderStatus.cancelled && o.status != OrderStatus.delivered) ...[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _setStatus(OrderStatus.cancelled),
                    child: const Text('Cancel order'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      if (o.status == OrderStatus.pending) {
                        _setStatus(OrderStatus.outForDelivery);
                      } else if (o.status == OrderStatus.outForDelivery) {
                        _setStatus(OrderStatus.delivered);
                      }
                    },
                    child: Text(
                      o.status == OrderStatus.pending
                          ? 'Out for delivery'
                          : 'Mark delivered',
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              const Text('Payment', style: TextStyle(fontWeight: FontWeight.w600)),
              const Spacer(),
              PaymentToggle(
                value: o.paymentStatus,
                onChanged: _setPayment,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  const _Row({required this.label, required this.value, this.bold = false});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
      fontSize: bold ? 16 : 14,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(label, style: style),
          const Spacer(),
          Text(value, style: style),
        ],
      ),
    );
  }
}