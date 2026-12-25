// receipt_screen.dart
//
// Pass-styled receipt shown after an order is saved. Can also be opened
// from Order Detail. Share = copy plain-text to clipboard for now.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/extensions.dart';
import '../../data/models/enums.dart';
import '../../data/models/order.dart';
import '../../data/repositories/order_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../widgets/status_chip.dart';
import 'order_detail_screen.dart';

class ReceiptScreen extends StatefulWidget {
  final String orderId;
  const ReceiptScreen({super.key, required this.orderId});

  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen> {
  Order? _order;

  @override
  void initState() {
    super.initState();
    _order = OrderRepository.instance.getById(widget.orderId);
  }

  String _plainText(Order o) {
    final c = SettingsRepository.instance.getCompany();
    final b = StringBuffer();
    b.writeln('--- ${c?.businessName ?? 'Rezell'} ---');
    if (c != null) {
      b.writeln(c.phone);
      b.writeln(c.address);
    }
    b.writeln('');
    b.writeln('Order #${o.id.split('_').last}');
    b.writeln(o.createdAt.formattedDateTime);
    b.writeln('');
    b.writeln('Customer: ${o.displayParty}');
    if (o.customerPhone != null) b.writeln('Phone: ${o.customerPhone}');
    if (o.deliveryAddress != null) b.writeln('Address: ${o.deliveryAddress}');
    b.writeln('');
    b.writeln('ITEMS:');
    for (final i in o.items) {
      b.writeln('  ${i.quantity} x ${i.label} = ${i.lineTotal.asMoney}');
    }
    b.writeln('');
    b.writeln('Subtotal: ${o.subtotal.asMoney}');
    b.writeln('Delivery: ${o.deliveryFee.asMoney}');
    b.writeln('TOTAL: ${o.total.asMoney}');
    b.writeln('Payment: ${o.paymentStatus.label}');
    if (o.emptiesReturned.isNotEmpty) {
      b.writeln('');
      b.writeln('Empties returned:');
      o.emptiesReturned.forEach((size, count) => b.writeln('  $count x $size'));
    }
    if (o.notes != null && o.notes!.isNotEmpty) {
      b.writeln('');
      b.writeln('Notes: ${o.notes}');
    }
    if (c?.accountNumber != null) {
      b.writeln('');
      b.writeln('Pay to:');
      if (c!.bankName != null) b.writeln('  Bank: ${c.bankName}');
      if (c.accountTitle != null) b.writeln('  Title: ${c.accountTitle}');
      b.writeln('  Account: ${c.accountNumber}');
    }
    b.writeln('');
    b.writeln('Thank you!');
    return b.toString();
  }

  Future<void> _copyReceipt(Order o) async {
    await Clipboard.setData(ClipboardData(text: _plainText(o)));
    if (mounted) context.showSnack('Receipt copied');
  }

  @override
  Widget build(BuildContext context) {
    final o = _order;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (o == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Receipt')),
        body: const Center(child: Text('Order not found')),
      );
    }

    final c = SettingsRepository.instance.getCompany();
    final orderNum = o.id.split('_').last;
    // final shortParty = _initials(o.displayParty, fallback: 'GST');

    return Scaffold(
      backgroundColor: scheme.primaryContainer.withValues(alpha: 0.28),
      appBar: AppBar(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        automaticallyImplyLeading: false,
        title: Text('· #$orderNum'),
        actions: [
          IconButton(
            tooltip: 'Copy receipt',
            onPressed: () => _copyReceipt(o),
            icon: const Icon(Icons.copy_all_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
        children: [
          Stack(
            children: [
              // Subtle stacked back sheet inspired by the pass card
              Positioned.fill(
                top: 10,
                left: 8,
                right: 8,
                bottom: 0,
                child: Transform.rotate(
                  angle: 0.018,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.surface.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: scheme.outlineVariant.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: scheme.outlineVariant.withValues(alpha: 0.7),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: scheme.primary.withValues(alpha: 0.08),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Pass header band
                    Container(
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            scheme.primary,
                            scheme.primary.withValues(alpha: 0.84),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(23),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: scheme.surface,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Image.asset(
                              'assets/images/logo.png',
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => Icon(
                                Icons.water_drop_rounded,
                                color: scheme.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  c?.businessName ?? 'Rezell',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: scheme.onPrimary,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                                if (c != null)
                                  Text(
                                    c.phone,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onPrimary.withValues(
                                        alpha: 0.85,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Text(
                            'RECEIPT',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onPrimary.withValues(alpha: 0.82),
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Route strip (Depot -> Customer)
                    // Padding(
                    //   padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
                    //   child: Row(
                    //     children: [
                    //       Expanded(
                    //         child: _EndpointBlock(
                    //           code: 'SRC',
                    //           title: c?.businessName ?? 'Depot',
                    //           subtitle: c?.address ?? 'Local dispatch',
                    //           align: CrossAxisAlignment.start,
                    //         ),
                    //       ),
                    //       Padding(
                    //         padding: const EdgeInsets.symmetric(horizontal: 10),
                    //         child: Column(
                    //           children: [
                    //             Row(
                    //               children: [
                    //                 Container(
                    //                   width: 18,
                    //                   height: 1,
                    //                   color: scheme.outlineVariant,
                    //                 ),
                    //                 Container(
                    //                   padding: const EdgeInsets.all(7),
                    //                   decoration: BoxDecoration(
                    //                     color: scheme.onSurface,
                    //                     shape: BoxShape.circle,
                    //                   ),
                    //                   child: Icon(
                    //                     Icons.local_shipping_rounded,
                    //                     size: 15,
                    //                     color: scheme.surface,
                    //                   ),
                    //                 ),
                    //                 Container(
                    //                   width: 18,
                    //                   height: 1,
                    //                   color: scheme.outlineVariant,
                    //                 ),
                    //               ],
                    //             ),
                    //             const SizedBox(height: 4),
                    //             // Text(
                    //             //   '#$orderNum',
                    //             //   style: theme.textTheme.labelSmall?.copyWith(
                    //             //     color: scheme.onSurfaceVariant,
                    //             //     fontWeight: FontWeight.w600,
                    //               // ),
                    //             // ),
                    //           ],
                    //         ),
                    //       ),
                    //       Expanded(
                    //         child: _EndpointBlock(
                    //           code: shortParty,
                    //           title: o.displayParty,
                    //           subtitle: o.deliveryAddress?.isNotEmpty == true
                    //               ? o.deliveryAddress!
                    //               : (o.customerPhone ?? 'Walk-in'),
                    //           align: CrossAxisAlignment.end,
                    //         ),
                    //       ),
                    //     ],
                    //   ),
                    // ),

                    // Padding(
                    //   padding: const EdgeInsets.symmetric(horizontal: 18),
                    //   child: Divider(
                    //     color: scheme.outlineVariant.withValues(alpha: 0.6),
                    //   ),
                    // ),
                    SizedBox(height: 20),
                    // Compact ticket metadata
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _MetaCell(
                                  label: 'Date',
                                  value: o.createdAt.formattedDateTime,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _MetaCell(
                                  label: 'Type',
                                  value: o.source.label,
                                  align: TextAlign.end,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              StatusChip.payment(status: o.paymentStatus),
                              const SizedBox(width: 6),
                              StatusChip.order(status: o.status),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Line items
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 4, 18, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ITEMS',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final item in o.items)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: scheme.secondaryContainer
                                          .withValues(alpha: 0.7),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '${item.quantity}×',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: scheme.onSecondaryContainer,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      item.label,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    item.lineTotal.asMoney,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const SizedBox(height: 10),
                          _SummaryLine('Subtotal', o.subtotal.asMoney),
                          _SummaryLine('Delivery', o.deliveryFee.asMoney),
                        ],
                      ),
                    ),

                    if (o.emptiesReturned.isNotEmpty ||
                        (o.notes != null && o.notes!.isNotEmpty) ||
                        c?.accountNumber != null) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Divider(
                          height: 1,
                          color: scheme.outlineVariant.withValues(alpha: 0.6),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (o.emptiesReturned.isNotEmpty) ...[
                              Text(
                                'EMPTIES RETURNED',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.1,
                                ),
                              ),
                              const SizedBox(height: 6),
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
                              const SizedBox(height: 10),
                            ],
                            if (o.notes != null && o.notes!.isNotEmpty) ...[
                              Text(
                                'NOTES',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.1,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(o.notes!, style: theme.textTheme.bodySmall),
                              const SizedBox(height: 10),
                            ],
                            if (c?.accountNumber != null) ...[
                              Text(
                                'PAY TO',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.1,
                                ),
                              ),
                              const SizedBox(height: 2),
                              if (c!.bankName != null)
                                Text(
                                  'Bank: ${c.bankName}',
                                  style: theme.textTheme.bodySmall,
                                ),
                              if (c.accountTitle != null)
                                Text(
                                  'Title: ${c.accountTitle}',
                                  style: theme.textTheme.bodySmall,
                                ),
                              Text(
                                'Account: ${c.accountNumber}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],

                    // Perforated stub divider
                    _DashedDivider(color: scheme.outlineVariant),

                    // Hero total + footer label (mirrors the pass bottom)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                      child: Column(
                        children: [
                          Text(
                            o.total.asMoney,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineMedium?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            o.paymentStatus == PaymentStatus.paid
                                ? 'Paid · Thank you!'
                                : 'Payment pending · Thank you!',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: scheme.surface,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  onPressed: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => OrderDetailScreen(orderId: o.id),
                      ),
                    );
                  },
                  child: const Text('View details'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // String _initials(String value, {required String fallback}) {
  //   final parts = value
  //       .trim()
  //       .split(RegExp(r'\s+'))
  //       .where((p) => p.isNotEmpty)
  //       .toList();
  //   if (parts.isEmpty) return fallback;
  //   if (parts.length == 1) {
  //     return parts.first
  //         .substring(0, parts.first.length >= 3 ? 3 : parts.first.length)
  //         .toUpperCase();
  //   }
  //   return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  // }
}

// class _EndpointBlock extends StatelessWidget {
//   final String code;
//   final String title;
//   final String subtitle;
//   final CrossAxisAlignment align;

//   const _EndpointBlock({
//     required this.code,
//     required this.title,
//     required this.subtitle,
//     required this.align,
//   });

//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final scheme = theme.colorScheme;
//     return Column(
//       crossAxisAlignment: align,
//       children: [
//         Text(
//           code,
//           maxLines: 1,
//           overflow: TextOverflow.ellipsis,
//           style: theme.textTheme.headlineSmall?.copyWith(
//             fontWeight: FontWeight.w800,
//             letterSpacing: -0.5,
//           ),
//         ),
//         const SizedBox(height: 2),
//         Text(
//           title,
//           maxLines: 1,
//           overflow: TextOverflow.ellipsis,
//           textAlign: align == CrossAxisAlignment.end
//               ? TextAlign.end
//               : TextAlign.start,
//           style: theme.textTheme.labelMedium?.copyWith(
//             fontWeight: FontWeight.w700,
//           ),
//         ),
//         Text(
//           subtitle,
//           maxLines: 1,
//           overflow: TextOverflow.ellipsis,
//           textAlign: align == CrossAxisAlignment.end
//               ? TextAlign.end
//               : TextAlign.start,
//           style: theme.textTheme.bodySmall?.copyWith(
//             color: scheme.onSurfaceVariant,
//           ),
//         ),
//       ],
//     );
//   }
// }

class _MetaCell extends StatelessWidget {
  final String label;
  final String value;
  final TextAlign align;

  const _MetaCell({
    required this.label,
    required this.value,
    this.align = TextAlign.start,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: align == TextAlign.end
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: align,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _SummaryLine extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryLine(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedDivider extends StatelessWidget {
  final Color color;

  const _DashedDivider({required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const dashWidth = 6.0;
          const dashSpace = 5.0;
          final count = (constraints.maxWidth / (dashWidth + dashSpace))
              .floor();
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(
              count,
              (_) => SizedBox(
                width: dashWidth,
                height: 1.5,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
