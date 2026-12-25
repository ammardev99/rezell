// empty_return_dialog.dart
//
// Numeric input for "how many empty bottles is the customer returning?".
// Call `EmptyReturnDialog.show(...)`. Returns Map<size, count> or null if
// cancelled.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class EmptyReturnDialog extends StatefulWidget {
  final Map<String, int> customerBalance;
  final List<String> sizes;

  const EmptyReturnDialog({
    super.key,
    required this.customerBalance,
    required this.sizes,
  });

  /// Returns the sizes the customer is returning, or null if cancelled.
  static Future<Map<String, int>?> show(
    BuildContext context, {
    required Map<String, int> customerBalance,
    required List<String> sizes,
  }) {
    return showDialog<Map<String, int>>(
      context: context,
      builder: (_) => EmptyReturnDialog(
        customerBalance: customerBalance,
        sizes: sizes,
      ),
    );
  }

  @override
  State<EmptyReturnDialog> createState() => _EmptyReturnDialogState();
}

class _EmptyReturnDialogState extends State<EmptyReturnDialog> {
  final Map<String, TextEditingController> _controllers = {};

  @override
  void initState() {
    super.initState();
    for (final size in widget.sizes) {
      _controllers[size] = TextEditingController(
        text: (widget.customerBalance[size] ?? 0).toString(),
      );
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _confirm() {
    final result = <String, int>{};
    _controllers.forEach((size, controller) {
      final value = int.tryParse(controller.text.trim()) ?? 0;
      if (value > 0) result[size] = value;
    });
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Empty bottles returned'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter how many empty bottles the customer is handing back.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            for (final size in widget.sizes)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            size,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            'Customer holds ${widget.customerBalance[size] ?? 0}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 72,
                      child: TextField(
                        controller: _controllers[size],
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _confirm,
          child: const Text('Confirm'),
        ),
      ],
    );
  }
}