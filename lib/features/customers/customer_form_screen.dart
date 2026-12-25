// customer_form_screen.dart
//
// Add or edit a local customer.

import 'package:flutter/material.dart';

import '../../core/extensions.dart';
import '../../core/phone_normalizer.dart';
import '../../data/models/customer.dart';
import '../../data/repositories/customer_repository.dart';
import '../../widgets/map_pin_picker.dart';

class CustomerFormScreen extends StatefulWidget {
  final Customer? customer; // null = new
  const CustomerFormScreen({super.key, this.customer});

  @override
  State<CustomerFormScreen> createState() => _CustomerFormScreenState();
}

class _CustomerFormScreenState extends State<CustomerFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  late final TextEditingController _landmark;
  late final TextEditingController _paymentBalance;
  late final TextEditingController _empties;
  double? _lat;
  double? _lng;

  @override
  void initState() {
    super.initState();
    final c = widget.customer;
    _name = TextEditingController(text: c?.name ?? '');
    _phone = TextEditingController(text: c?.phone ?? '');
    _address = TextEditingController(text: c?.address ?? '');
    _landmark = TextEditingController(text: c?.landmark ?? '');
    _paymentBalance = TextEditingController(text: (c?.paymentBalance ?? 0).toString());
    _empties = TextEditingController(text: (c?.totalEmptyBottles ?? 0).toString());
    _lat = c?.latitude;
    _lng = c?.longitude;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _landmark.dispose();
    _paymentBalance.dispose();
    _empties.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final rawPhone = _phone.text.trim();
    final normalized = PhoneNormalizer.normalize(rawPhone);

    // Prevent duplicate phone when adding new customer
    if (widget.customer == null) {
      final existing = CustomerRepository.instance.getByPhone(normalized);
      if (existing != null) {
        context.showSnack('A customer with this phone already exists', isError: true);
        return;
      }
    }

    // Preserve existing empty-bottle balance map on edit; only adjust if total changed
    Map<String, int> emptiesMap = {};
    if (widget.customer != null) {
      emptiesMap = Map<String, int>.from(widget.customer!.emptyBottleBalance);
      final desiredTotal = int.tryParse(_empties.text.trim()) ?? 0;
      final currentTotal = widget.customer!.totalEmptyBottles;
      if (desiredTotal != currentTotal) {
        // Simple rule: put the whole delta under a generic "misc" size
        // (or clear if 0). Better: let user manage per-size on detail screen.
        final delta = desiredTotal - currentTotal;
        final key = emptiesMap.keys.firstOrNull ?? 'misc';
        final next = (emptiesMap[key] ?? 0) + delta;
        if (next <= 0) {
          emptiesMap.remove(key);
        } else {
          emptiesMap[key] = next;
        }
      }
    } else {
      final initial = int.tryParse(_empties.text.trim()) ?? 0;
      if (initial > 0) emptiesMap['misc'] = initial;
    }

    final base = widget.customer ??
        Customer.create(name: '', phone: '', address: '');
    final updated = base.copyWith(
      name: _name.text.trim(),
      phone: normalized,
      address: _address.text.trim(),
      landmark: _landmark.text.trim().isEmpty ? null : _landmark.text.trim(),
      latitude: _lat,
      longitude: _lng,
      paymentBalance: double.tryParse(_paymentBalance.text.trim()) ?? 0,
      emptyBottleBalance: emptiesMap,
    );
    await CustomerRepository.instance.save(updated);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.customer != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit customer' : 'Add customer')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name'),
              validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone',
                helperText: 'Used as the unique key — must be unique',
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Required';
                if (!PhoneNormalizer.isValid(v)) return 'Enter a valid mobile number';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _address,
              textCapitalization: TextCapitalization.sentences,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Address'),
              validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _landmark,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Landmark (optional)'),
            ),
            const SizedBox(height: 16),
            MapPinPicker(
              latitude: _lat,
              longitude: _lng,
              hint: 'Optional — helps the delivery rider find the address',
              onLatitudeChanged: (v) => _lat = v,
              onLongitudeChanged: (v) => _lng = v,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _empties,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Empty bottles held',
                      helperText: 'Total, all sizes',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _paymentBalance,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Payment balance (PKR)',
                      helperText: 'Positive = customer owes',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _save,
              child: Text(isEdit ? 'Save changes' : 'Add customer'),
            ),
          ],
        ),
      ),
    );
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}