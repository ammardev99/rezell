// qty_stepper.dart
//
// Reusable - / count / + stepper. Fires onChanged only when the value changes
// and clamps to [min]..[max].

import 'package:flutter/material.dart';

class QtyStepper extends StatelessWidget {
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  final double height;
  final bool dense;

  const QtyStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 999,
    this.height = 36,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final canDec = value > min;
    final canInc = value < max;
    final side = dense ? 32.0 : 36.0;

    return Container(
      height: height,
      decoration: BoxDecoration(
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(
            icon: Icons.remove,
            enabled: canDec,
            size: side,
            onTap: () => onChanged(value - 1),
          ),
          Container(
            constraints: BoxConstraints(minWidth: dense ? 28 : 36),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              '$value',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: dense ? 13 : 14,
              ),
            ),
          ),
          _StepButton(
            icon: Icons.add,
            enabled: canInc,
            size: side,
            onTap: () => onChanged(value + 1),
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final double size;
  final VoidCallback onTap;

  const _StepButton({
    required this.icon,
    required this.enabled,
    required this.size,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: size,
        height: size,
        child: Icon(
          icon,
          size: 18,
          color: enabled
              ? colors.onSurface
              : colors.onSurface.withValues(alpha: 0.3),
        ),
      ),
    );
  }
}
