// order_type_chooser_sheet.dart
//
// Bottom sheet: guest or local customer?

import 'package:flutter/material.dart';

import '../../data/models/enums.dart';

class OrderTypeChooserSheet extends StatelessWidget {
  const OrderTypeChooserSheet({super.key});

  static Future<OrderSource?> show(BuildContext context) {
    return showModalBottomSheet<OrderSource>(
      context: context,
      builder: (_) => const OrderTypeChooserSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('New order', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            _Option(
              icon: Icons.person_outline,
              title: 'New Order',
              subtitle: 'Open New Order Screen',
              onTap: () => Navigator.of(context).pop(OrderSource.guest),
            ),
            // _Option(
            //   icon: Icons.person_outline,
            //   title: 'Guest order',
            //   subtitle: 'Walk-in or phone customer. No profile saved.',
            //   onTap: () => Navigator.of(context).pop(OrderSource.guest),
            // ),
            const SizedBox(height: 8),
            // _Option(
            //   icon: Icons.people_outline,
            //   title: 'Local customer',
            //   subtitle: 'Pick from your saved customers.',
            //   onTap: () => Navigator.of(context).pop(OrderSource.local),
            // ),
          ],
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _Option({required this.icon, required this.title, required this.subtitle, required this.onTap});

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
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, size: 28, color: colors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                    Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}