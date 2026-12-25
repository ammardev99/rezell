// company_setup_screen.dart
//
// First-run wizard OR edit form (controlled by `editMode`).

import 'package:flutter/material.dart';

import '../../app/router.dart';
import '../../core/extensions.dart';
import '../../data/models/company.dart';
import '../../data/repositories/settings_repository.dart';
import '../../widgets/map_pin_picker.dart';

class CompanySetupScreen extends StatefulWidget {
  final bool editMode;
  const CompanySetupScreen({super.key, this.editMode = false});

  @override
  State<CompanySetupScreen> createState() => _CompanySetupScreenState();
}

class _CompanySetupScreenState extends State<CompanySetupScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _whatsapp;
  late final TextEditingController _address;
  late final TextEditingController _fee;
  late final TextEditingController _minOrder;
  late final TextEditingController _zone;
  double? _lat;
  double? _lng;
  final List<String> _zones = [];

  @override
  void initState() {
    super.initState();
    final c = widget.editMode ? SettingsRepository.instance.getCompany() : null;
    _name = TextEditingController(text: c?.businessName ?? '');
    _phone = TextEditingController(text: c?.phone ?? '');
    _whatsapp = TextEditingController(text: c?.whatsapp ?? '');
    _address = TextEditingController(text: c?.address ?? '');
    _fee = TextEditingController(text: (c?.deliveryFee ?? 0).toString());
    _minOrder = TextEditingController(text: (c?.minimumOrder ?? 0).toString());
    _zone = TextEditingController();
    _lat = c?.latitude;
    _lng = c?.longitude;
    _zones.addAll(c?.serviceZones ?? const []);
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _whatsapp.dispose();
    _address.dispose();
    _fee.dispose();
    _minOrder.dispose();
    _zone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final company = Company(
      businessName: _name.text.trim(),
      phone: _phone.text.trim(),
      whatsapp: _whatsapp.text.trim().isEmpty ? null : _whatsapp.text.trim(),
      logoPath: null,
      address: _address.text.trim(),
      latitude: _lat,
      longitude: _lng,
      deliveryFee: double.tryParse(_fee.text.trim()) ?? 0,
      minimumOrder: double.tryParse(_minOrder.text.trim()) ?? 0,
      serviceZones: List<String>.from(_zones),
      updatedAt: DateTime.now(),
    );
    await SettingsRepository.instance.saveCompany(company);
    if (!mounted) return;
    if (widget.editMode) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacementNamed(AppRouter.dashboard);
    }
  }

  void _addZone() {
    final z = _zone.text.trim();
    if (z.isEmpty) return;
    setState(() {
      _zones.add(z);
      _zone.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.editMode ? 'Company Profile' : 'Set up your company'),
        automaticallyImplyLeading: widget.editMode,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Business name'),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone'),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _whatsapp,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'WhatsApp (optional)',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _address,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Shop address'),
              maxLines: 2,
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            MapPinPicker(
              latitude: _lat,
              longitude: _lng,
              hint: 'Optional — used for the shop location pin',
              onLatitudeChanged: (v) => _lat = v,
              onLongitudeChanged: (v) => _lng = v,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _fee,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Delivery fee (PKR)',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _minOrder,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Minimum order (PKR)',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Service zones', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _zone,
                    decoration: const InputDecoration(
                      labelText: 'Zone name',
                      hintText: 'e.g. Gulshan',
                    ),
                    onFieldSubmitted: (_) => _addZone(),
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
              child: Text(widget.editMode ? 'Save changes' : 'Save & continue'),
            ),
            const SizedBox(height: 8),
            if (widget.editMode)
              TextButton(
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Delete company profile?'),
                      content: const Text(
                        'This will not delete customers, products or orders. '
                        'The app will return to the setup wizard on next launch.',
                      ),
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
                    await SettingsRepository.instance.deleteCompany();
                    if (!context.mounted) return;
                    context.showSnack('Company profile deleted');
                    Navigator.of(context).popUntil((r) => r.isFirst);
                  }
                },
                child: const Text('Delete profile'),
              ),
          ],
        ),
      ),
    );
  }
}