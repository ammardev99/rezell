// status_chip.dart
//
// Colored pill for OrderStatus and PaymentStatus. Small, dense, consistent.

import 'package:flutter/material.dart';

import '../data/models/enums.dart';

class StatusChip extends StatelessWidget {
  final OrderStatus? orderStatus;
  final PaymentStatus? paymentStatus;

  const StatusChip.order({super.key, required OrderStatus status})
    : orderStatus = status,
      paymentStatus = null;

  const StatusChip.payment({super.key, required PaymentStatus status})
    : orderStatus = null,
      paymentStatus = status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = orderStatus != null
        ? _orderStyle(orderStatus!)
        : _paymentStyle(paymentStatus!);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          height: 1.2,
        ),
      ),
    );
  }

  (String, Color) _orderStyle(OrderStatus s) {
    switch (s) {
      case OrderStatus.pending:
        return ('Pending', const Color(0xFFF59E0B)); // amber
      case OrderStatus.outForDelivery:
        return ('Out for Delivery', const Color(0xFF0284C7)); // blue
      case OrderStatus.delivered:
        return ('Delivered', const Color(0xFF16A34A)); // green
      case OrderStatus.cancelled:
        return ('Cancelled', const Color(0xFFDC2626)); // red
    }
  }

  (String, Color) _paymentStyle(PaymentStatus s) {
    switch (s) {
      case PaymentStatus.paid:
        return ('Paid', const Color(0xFF16A34A));
      case PaymentStatus.pending:
        return ('Pending', const Color(0xFFF59E0B));
    }
  }
}
