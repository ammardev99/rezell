// delivery_settings_screen.dart
//
// Edit delivery fee, minimum order, and service zones only.

import 'package:flutter/material.dart';

import '../../core/currency.dart';
import '../../core/extensions.dart';
import '../../data/repositories/settings_repository.dart';

class DeliverySettingsScreen extends StatefulWidget {
  const DeliverySettingsScreen({super.key});

  @override
  State<DeliverySettingsScreen> createState() => _DeliverySettingsScreenState();
}

class _DeliverySettingsScreenState extends State<DeliverySettingsScreen> {
  final _fee = TextEditingController();
  final _minOrder = TextEditingController();
  final _zone = TextEditingController();
  List<String> _zones = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final c = SettingsRepository.instance.getCompany();
    _fee.text = (c?.deliveryFee ?? 0).toString();
    _minOrder.text = (c?.minimumOrder ?? 0).toString();
    _zones = List<String>.from(c?.serviceZones ?? const []);
  }

  @override
  void dispose() {
    _fee.dispose();
    _minOrder.dispose();
    _zone.dispose();
    super.dispose();
  }

  void _addZone() {
    final z = _zone.text.trim();
    if (z.isEmpty) return;
    final exists = _zones.any((item) => item.toLowerCase() == z.toLowerCase());
    if (exists) {
      context.showSnack('Zone already added', isError: true);
      return;
    }
    setState(() {
      _zones.add(z);
      _zone.clear();
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final c = SettingsRepository.instance.getCompany();
    if (c == null) return;

    setState(() => _saving = true);
    try {
      final updated = c.copyWith(
        deliveryFee: double.tryParse(_fee.text.trim()) ?? 0,
        minimumOrder: double.tryParse(_minOrder.text.trim()) ?? 0,
        serviceZones: List<String>.from(_zones),
        updatedAt: DateTime.now(),
      );
      await SettingsRepository.instance.saveCompany(updated);
      if (!mounted) return;
      context.showSnack('Delivery settings saved');
      Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final symbol = Currencies.symbol;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        title: const Text('Delivery settings'),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: scheme.surface,
            border: Border(
              top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
            ),
          ),
          child: FilledButton(
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: _saving
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save changes'),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          _SectionCard(
            icon: Icons.payments_outlined,
            title: 'Fees & Thresholds',
            subtitle: 'Currency: ${Currencies.code}',
            children: [
              TextField(
                controller: _fee,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Delivery fee',
                  prefixText: '$symbol ',
                  helperText: 'Applied to local customer orders',
                  prefixIcon: const Icon(Icons.local_shipping_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _minOrder,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: 'Minimum order',
                  prefixText: '$symbol ',
                  helperText: '0 for no minimum',
                  prefixIcon: const Icon(Icons.shopping_bag_outlined),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _SectionCard(
            icon: Icons.map_outlined,
            title: 'Service Zones',
            subtitle: '${_zones.length} active zone${_zones.length == 1 ? '' : 's'}',
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _zone,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        labelText: 'Zone name',
                        hintText: 'e.g. Block H, Model Town',
                        prefixIcon: Icon(Icons.location_city_outlined),
                      ),
                      onSubmitted: (_) => _addZone(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: 'Add zone',
                    onPressed: _addZone,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_zones.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Text(
                    'No service zones added yet.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _zones
                      .map(
                        (z) => Chip(
                          label: Text(z),
                          deleteIcon: const Icon(Icons.close, size: 16),
                          onDeleted: () => setState(() => _zones.remove(z)),
                        ),
                      )
                      .toList(),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final List<Widget> children;

  const _SectionCard({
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
                  child: Icon(icon, size: 18, color: scheme.onSecondaryContainer),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }
}
