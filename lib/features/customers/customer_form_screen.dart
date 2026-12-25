// customer_form_screen.dart
//
// Add or edit a local customer.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/currency.dart';
import '../../core/extensions.dart';
import '../../core/phone_normalizer.dart';
import '../../data/models/customer.dart';
import '../../data/repositories/customer_repository.dart';

// V2: Re-enable when map pin picking ships.
// import '../../widgets/map_pin_picker.dart';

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
  // V2: Coordinates are preserved on edit, but picking is deferred to V2.
  double? _lat;
  double? _lng;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final c = widget.customer;
    _name = TextEditingController(text: c?.name ?? '');
    _phone = TextEditingController(text: c?.phone ?? '');
    _address = TextEditingController(text: c?.address ?? '');
    _landmark = TextEditingController(text: c?.landmark ?? '');
    _paymentBalance = TextEditingController(
      text: (c?.paymentBalance ?? 0).toString(),
    );
    _empties = TextEditingController(
      text: (c?.totalEmptyBottles ?? 0).toString(),
    );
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

  void _stepInt(
    TextEditingController ctrl,
    int delta, {
    bool allowNegative = false,
  }) {
    final current = int.tryParse(ctrl.text.trim()) ?? 0;
    final next = current + delta;
    if (!allowNegative && next < 0) return;
    ctrl.text = next.toString();
    setState(() {});
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);

    try {
      final rawPhone = _phone.text.trim();
      final normalized = PhoneNormalizer.normalize(rawPhone);

      // Prevent duplicate phone when adding new customer
      if (widget.customer == null) {
        final existing = CustomerRepository.instance.getByPhone(normalized);
        if (existing != null) {
          if (!mounted) return;
          context.showSnack(
            'A customer with this phone already exists',
            isError: true,
          );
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

      final base =
          widget.customer ?? Customer.create(name: '', phone: '', address: '');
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
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isEdit = widget.customer != null;
    final currencySymbol = Currencies.symbol;
    final balanceValue = double.tryParse(_paymentBalance.text.trim()) ?? 0;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        title: Text(isEdit ? 'Edit customer' : 'Add customer'),
        centerTitle: false,
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: scheme.surface,
            border: Border(
              top: BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.6),
              ),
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
                : Text(isEdit ? 'Save changes' : 'Add customer'),
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            _FormSectionCard(
              icon: Icons.person_outline,
              title: 'Customer & Contact',
              subtitle: 'Phone number acts as the unique customer key',
              children: [
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Full name *',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Phone / WhatsApp *',
                    hintText: 'e.g. +92 300 1234567, +1 555 234 5678',
                    helperText: 'Include country code · must be unique',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  validator: (v) {
                    final value = v?.trim() ?? '';
                    if (value.isEmpty) return 'Required';
                    if (!PhoneNormalizer.isValid(value)) {
                      return 'Enter a valid international number (7–15 digits)';
                    }
                    return null;
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),
            _FormSectionCard(
              icon: Icons.location_on_outlined,
              title: 'Delivery Location',
              subtitle: 'Street address and landmark',
              children: [
                TextFormField(
                  controller: _address,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Address *',
                    alignLabelWithHint: true,
                    prefixIcon: Icon(Icons.home_outlined),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _landmark,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Landmark (optional)',
                    hintText: 'Near mosque, gate 2, apartment floor',
                    prefixIcon: Icon(Icons.signpost_outlined),
                  ),
                ),
                // V2: Map location pin picker.
                // const SizedBox(height: 14),
                // MapPinPicker(
                //   latitude: _lat,
                //   longitude: _lng,
                //   hint: 'Optional — helps the delivery rider find the address',
                //   onLatitudeChanged: (v) => setState(() => _lat = v),
                //   onLongitudeChanged: (v) => setState(() => _lng = v),
                // ),
              ],
            ),
            const SizedBox(height: 14),
            _FormSectionCard(
              icon: Icons.account_balance_wallet_outlined,
              title: 'Opening Balances',
              subtitle: isEdit
                  ? 'Per-size bottle tracking stays managed on detail view'
                  : 'Set starting empties and ledger balance',
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _empties,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: 'Empty bottles',
                          helperText: 'Total, all sizes',
                          prefixIcon: const Icon(Icons.water_drop_outlined),
                          suffixIcon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _stepInt(_empties, -1),
                                icon: const Icon(Icons.remove, size: 18),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _stepInt(_empties, 1),
                                icon: const Icon(Icons.add, size: 18),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _paymentBalance,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: 'Balance (${Currencies.code})',
                          prefixText: '$currencySymbol ',
                          helperText: balanceValue > 0
                              ? 'Customer owes'
                              : balanceValue < 0
                              ? 'Advance credit'
                              : 'Settled',
                          helperStyle: TextStyle(
                            color: balanceValue > 0
                                ? scheme.error
                                : balanceValue < 0
                                ? scheme.primary
                                : scheme.onSurfaceVariant,
                            fontWeight: balanceValue != 0
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FormSectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final List<Widget> children;

  const _FormSectionCard({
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
                  child: Icon(
                    icon,
                    size: 18,
                    color: scheme.onSecondaryContainer,
                  ),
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

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
