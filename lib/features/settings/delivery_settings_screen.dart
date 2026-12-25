// delivery_settings_screen.dart
//
// Edit delivery fee, minimum order, and service zones only.

import 'package:flutter/material.dart';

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
    setState(() {
      _zones.add(z);
      _zone.clear();
    });
  }

  Future<void> _save() async {
    final c = SettingsRepository.instance.getCompany();
    if (c == null) return;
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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Delivery settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _fee,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Delivery fee (PKR)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _minOrder,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Minimum order (PKR)'),
          ),
          const SizedBox(height: 20),
          const Text('Service zones', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _zone,
                  decoration: const InputDecoration(labelText: 'Zone name'),
                  onSubmitted: (_) => _addZone(),
                ),
              ),
              IconButton(
                onPressed: _addZone,
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
          if (_zones.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _zones
                    .map((z) => Chip(
                          label: Text(z),
                          onDeleted: () => setState(() => _zones.remove(z)),
                        ))
                    .toList(),
              ),
            ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _save,
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}