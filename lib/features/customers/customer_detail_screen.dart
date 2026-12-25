// customer_detail_screen.dart
//
// Full customer profile + order history + balances + quick actions.

import 'package:flutter/material.dart';

import '../../app/router.dart';
import '../../core/extensions.dart';
import '../../core/phone_normalizer.dart';
import '../../data/models/customer.dart';
import '../../data/models/order.dart';
import '../../data/repositories/customer_repository.dart';
import '../../data/repositories/order_repository.dart';
import '../orders/order_detail_screen.dart';
import 'customer_form_screen.dart';

class CustomerDetailScreen extends StatefulWidget {
  final String phone; // normalized
  const CustomerDetailScreen({super.key, required this.phone});

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  Customer? _customer;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() => _customer = CustomerRepository.instance.getByPhone(widget.phone));
  }

  Future<void> _edit() async {
    if (_customer == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CustomerFormScreen(customer: _customer)),
    );
    _reload();
  }

  Future<void> _newOrder() async {
    if (_customer == null) return;
    await Navigator.of(context).pushNamed(
      AppRouter.localOrder,
      arguments: _customer!.phone,
    );
    _reload();
  }

  Future<void> _receivePayment() async {
    if (_customer == null) return;
    final controller = TextEditingController();
    final amount = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Record payment'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Amount received (PKR)',
            helperText: 'Outstanding: ${_customer!.paymentBalance.asPkr}',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(ctx, double.tryParse(controller.text.trim()) ?? 0),
            child: const Text('Record'),
          ),
        ],
      ),
    );
    if (amount != null && amount > 0) {
      await CustomerRepository.instance.applyPayment(_customer!.phone, amount);
      _reload();
      if (mounted) context.showSnack('Payment recorded');
    }
  }

  Future<void> _delete() async {
    if (_customer == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete customer?'),
        content: const Text('Their past orders will remain in history.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await CustomerRepository.instance.delete(_customer!.phone);
      if (!mounted) return;
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _customer;
    if (c == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Customer')),
        body: const Center(child: Text('Customer not found')),
      );
    }
    final orders = OrderRepository.instance.getByCustomer(c.phone);

    return Scaffold(
      appBar: AppBar(
        title: Text(c.name),
        actions: [
          IconButton(onPressed: _edit, icon: const Icon(Icons.edit_outlined)),
          IconButton(onPressed: _delete, icon: const Icon(Icons.delete_outline)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _InfoTile(icon: Icons.phone_outlined, label: 'Phone', value: PhoneNormalizer.display(c.phone)),
          _InfoTile(icon: Icons.location_on_outlined, label: 'Address', value: c.address),
          if (c.landmark != null && c.landmark!.isNotEmpty)
            _InfoTile(icon: Icons.flag_outlined, label: 'Landmark', value: c.landmark!),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'Empties held',
                  value: '${c.totalEmptyBottles}',
                  color: Colors.orange,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatCard(
                  label: 'Owes',
                  value: c.paymentBalance.asPkrCompact,
                  color: c.hasDues ? Colors.red : Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _newOrder,
                  icon: const Icon(Icons.add_shopping_cart),
                  label: const Text('New order'),
                ),
              ),
              if (c.hasDues) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _receivePayment,
                    icon: const Icon(Icons.payments_outlined),
                    label: const Text('Payment'),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 24),
          const Text('Order history', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          if (orders.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text('No orders yet.', style: Theme.of(context).textTheme.bodyMedium),
            )
          else
            ...orders.map((o) => _OrderTile(
                  order: o,
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => OrderDetailScreen(orderId: o.id),
                      ),
                    );
                    _reload();
                  },
                )),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoTile({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatCard({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha:0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  final Order order;
  final VoidCallback onTap;
  const _OrderTile({required this.order, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        title: Text('${order.items.length} item(s) · ${order.total.asPkr}'),
        subtitle: Text('${order.createdAt.friendlyDate} · ${order.status.label}'),
      ),
    );
  }
}