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
import 'receipt_screen.dart';

class OrderDetailScreen extends StatefulWidget {
  final String orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  Order? _order;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    if (!mounted) return;
    setState(() => _order = OrderRepository.instance.getById(widget.orderId));
  }

  Future<void> _setStatus(OrderStatus s) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await OrderRepository.instance.updateStatus(widget.orderId, s);
      _reload();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setPayment(PaymentStatus s) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await OrderRepository.instance.updatePaymentStatus(widget.orderId, s);
      _reload();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmCancel() async {
    final scheme = Theme.of(context).colorScheme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.cancel_outlined, color: scheme.error),
        title: const Text('Cancel order?'),
        content: const Text(
          'This marks the order as cancelled. Past records stay in history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep order'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel order'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _setStatus(OrderStatus.cancelled);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final o = _order;

    if (o == null) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          surfaceTintColor: Colors.transparent,
          title: const Text('Order'),
        ),
        body: const Center(child: Text('Order not found')),
      );
    }

    final orderNum = o.id.split('_').last;
    final isActive =
        o.status != OrderStatus.cancelled && o.status != OrderStatus.delivered;
    final isPaid = o.paymentStatus == PaymentStatus.paid;
    final totalColor = isPaid ? Colors.green.shade700 : Colors.orange.shade800;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Order #$orderNum'),
            Text(
              o.createdAt.formattedDateTime,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onPrimary.withValues(alpha: 0.82),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Open receipt',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => ReceiptScreen(orderId: o.id)),
              );
            },
            icon: const Icon(Icons.receipt_long_outlined),
          ),
        ],
      ),
      bottomNavigationBar: isActive
          ? SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  border: Border(
                    top: BorderSide(
                      color: scheme.outlineVariant.withValues(alpha: 0.6),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _busy ? null : _confirmCancel,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: scheme.error,
                          side: BorderSide(
                            color: scheme.error.withValues(alpha: 0.5),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                        child: const Text('Cancel order'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: _busy
                            ? null
                            : () {
                                if (o.status == OrderStatus.pending) {
                                  _setStatus(OrderStatus.outForDelivery);
                                } else if (o.status ==
                                    OrderStatus.outForDelivery) {
                                  _setStatus(OrderStatus.delivered);
                                }
                              },
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                        child: Text(
                          o.status == OrderStatus.pending
                              ? 'Out for delivery'
                              : 'Mark delivered',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () async => _reload(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            // Party & status card
            _DetailCard(
              icon: o.source == OrderSource.guest
                  ? Icons.person_outline
                  : Icons.verified_user_outlined,
              title: o.displayParty,
              subtitle: '${o.source.label} order',
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    StatusChip.order(status: o.status),
                    StatusChip.payment(status: o.paymentStatus),
                  ],
                ),
                if (o.customerPhone != null && o.customerPhone!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _MetaRow(icon: Icons.phone_outlined, text: o.customerPhone!),
                ],
                if (o.deliveryAddress != null &&
                    o.deliveryAddress!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _MetaRow(
                    icon: Icons.location_on_outlined,
                    text: o.deliveryAddress!,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),

            // Items & pricing card
            _DetailCard(
              icon: Icons.water_drop_outlined,
              title: 'Items & Pricing',
              subtitle:
                  '${o.items.length} line item${o.items.length == 1 ? '' : 's'}',
              children: [
                for (final item in o.items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.secondaryContainer.withValues(
                              alpha: 0.7,
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${item.quantity}×',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: scheme.onSecondaryContainer,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item.label,
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ),
                        Text(
                          item.lineTotal.asMoney,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                const Divider(height: 20),
                _SummaryRow(label: 'Subtotal', value: o.subtotal.asMoney),
                _SummaryRow(
                  label: 'Delivery fee',
                  value: o.deliveryFee.asMoney,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      'Total',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      o.total.asMoney,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: totalColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Payment toggle card
            _DetailCard(
              icon: Icons.payments_outlined,
              title: 'Payment',
              subtitle: isPaid
                  ? 'Settled for this order'
                  : 'Toggle once cash or transfer is received',
              children: [
                Row(
                  children: [
                    Text(
                      'Status',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    PaymentToggle(
                      value: o.paymentStatus,
                      onChanged: _busy ? (_) {} : _setPayment,
                    ),
                  ],
                ),
              ],
            ),

            if (o.emptiesReturned.isNotEmpty ||
                (o.notes != null && o.notes!.isNotEmpty)) ...[
              const SizedBox(height: 14),
              _DetailCard(
                icon: Icons.sticky_note_2_outlined,
                title: 'Empties & Notes',
                subtitle: 'Return log and delivery instructions',
                children: [
                  if (o.emptiesReturned.isNotEmpty) ...[
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: o.emptiesReturned.entries
                          .map(
                            (e) => Chip(
                              visualDensity: VisualDensity.compact,
                              label: Text('${e.value}× ${e.key}'),
                            ),
                          )
                          .toList(),
                    ),
                    if (o.notes != null && o.notes!.isNotEmpty)
                      const SizedBox(height: 12),
                  ],
                  if (o.notes != null && o.notes!.isNotEmpty)
                    Text(
                      o.notes!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final List<Widget> children;

  const _DetailCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: scheme.secondaryContainer.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    size: 18,
                    color: scheme.onSecondaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _MetaRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: scheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  const _SummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
