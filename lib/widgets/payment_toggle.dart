// payment_toggle.dart
//
// Two-chip selector for Cash/Paid vs Pending. Used on order entry + order detail.

import 'package:flutter/material.dart';

import '../data/models/enums.dart';

class PaymentToggle extends StatelessWidget {
  final PaymentStatus value;
  final ValueChanged<PaymentStatus> onChanged;
  final bool dense;

  const PaymentToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsets.all(dense ? 3 : 4),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Option(
            label: 'Pending',
            icon: Icons.schedule,
            selected: value == PaymentStatus.pending,
            onTap: () => onChanged(PaymentStatus.pending),
            dense: dense,
          ),
          const SizedBox(width: 4),
          _Option(
            label: 'Paid',
            icon: Icons.check_circle_outline,
            selected: value == PaymentStatus.paid,
            onTap: () => onChanged(PaymentStatus.paid),
            dense: dense,
          ),
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final bool dense;

  const _Option({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    required this.dense,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final bg = selected ? colors.primary : Colors.transparent;
    final fg = selected ? colors.onPrimary : colors.onSurfaceVariant;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: dense ? 10 : 14,
            vertical: dense ? 6 : 8,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: dense ? 14 : 16, color: fg),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  color: fg,
                  fontSize: dense ? 12 : 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
