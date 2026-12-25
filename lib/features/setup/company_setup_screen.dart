// company_setup_screen.dart
//
// Setup wizard (first run) or edit form.
// Single WhatsApp/Phone contact, map URL-only input (V2), themed AppBar.

import 'package:flutter/material.dart';
// V2: Re-enable when clipboard map URL paste ships.
// import 'package:flutter/services.dart';

import '../../app/router.dart';
import '../../core/currency.dart';
import '../../core/extensions.dart';
import '../../data/models/company.dart';
import '../../data/repositories/settings_repository.dart';
import '../onboarding/onboarding_screen.dart';

// V2: Re-enable when map coordinate parsing / pin picking ships.
// import '../../widgets/map_pin_picker.dart';

class CompanySetupScreen extends StatefulWidget {
  final bool editMode;
  const CompanySetupScreen({super.key, this.editMode = false});

  @override
  State<CompanySetupScreen> createState() => _CompanySetupScreenState();
}

class _CompanySetupScreenState extends State<CompanySetupScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _whatsapp;
  late final TextEditingController _address;
  // V2: Map URL input controller.
  // late final TextEditingController _mapUrl;
  late final TextEditingController _fee;
  late final TextEditingController _minOrder;
  late final TextEditingController _zone;
  late final TextEditingController _bankName;
  late final TextEditingController _accountTitle;
  late final TextEditingController _accountNumber;

  String _currency = 'PKR';
  // V2: Coordinates are preserved on edit, but parsing/picking is deferred to V2.
  double? _lat;
  double? _lng;
  bool _saving = false;
  final List<String> _zones = [];

  // static const List<String> _suggestedZones = [
  //   'Sector A',
  //   'Main Market',
  //   'Model Town',
  //   'Phase 1',
  // ];

  @override
  void initState() {
    super.initState();
    final c = widget.editMode ? SettingsRepository.instance.getCompany() : null;
    _name = TextEditingController(text: c?.businessName ?? '');
    _whatsapp = TextEditingController(
      text: (c?.whatsapp?.isNotEmpty == true ? c?.whatsapp : c?.phone) ?? '',
    );
    _address = TextEditingController(text: c?.address ?? '');
    // V2: Seed map URL from stored coordinates.
    // _mapUrl = TextEditingController(
    //   text: (c?.latitude != null && c?.longitude != null)
    //       ? 'https://maps.google.com/?q=${c!.latitude},${c.longitude}'
    //       : '',
    // );
    _fee = TextEditingController(text: (c?.deliveryFee ?? 0).toString());
    _minOrder = TextEditingController(text: (c?.minimumOrder ?? 0).toString());
    _zone = TextEditingController();
    _bankName = TextEditingController(text: c?.bankName ?? '');
    _accountTitle = TextEditingController(text: c?.accountTitle ?? '');
    _accountNumber = TextEditingController(text: c?.accountNumber ?? '');
    _currency = c?.currencyCode ?? 'USD';
    _lat = c?.latitude;
    _lng = c?.longitude;
    _zones.addAll(c?.serviceZones ?? const []);
  }

  @override
  void dispose() {
    _name.dispose();
    _whatsapp.dispose();
    _address.dispose();
    // _mapUrl.dispose();
    _fee.dispose();
    _minOrder.dispose();
    _zone.dispose();
    _bankName.dispose();
    _accountTitle.dispose();
    _accountNumber.dispose();
    super.dispose();
  }

  // V2: Map link parsing & clipboard paste helpers.
  // void _onMapUrlChanged(String raw) {
  //   final parsed = MapPinPicker.parseLatLng(raw.trim());
  //   if (parsed != null) {
  //     _lat = parsed.$1;
  //     _lng = parsed.$2;
  //   }
  // }
  //
  // Future<void> _pasteMapUrl() async {
  //   final clip = await Clipboard.getData('text/plain');
  //   final text = clip?.text?.trim();
  //   if (text == null || text.isEmpty) return;
  //   setState(() {
  //     _mapUrl.text = text;
  //   });
  //   _onMapUrlChanged(text);
  //   if (!mounted) return;
  //   context.showSnack('Map link pasted');
  // }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);

    try {
      final contact = _whatsapp.text.trim();
      // V2: _onMapUrlChanged(_mapUrl.text);

      final company = Company(
        businessName: _name.text.trim(),
        phone: contact,
        whatsapp: contact,
        logoPath: null,
        address: _address.text.trim(),
        latitude: _lat,
        longitude: _lng,
        deliveryFee: double.tryParse(_fee.text.trim()) ?? 0,
        minimumOrder: double.tryParse(_minOrder.text.trim()) ?? 0,
        serviceZones: List<String>.from(_zones),
        currencyCode: _currency,
        bankName: _bankName.text.trim().isEmpty ? null : _bankName.text.trim(),
        accountTitle: _accountTitle.text.trim().isEmpty
            ? null
            : _accountTitle.text.trim(),
        accountNumber: _accountNumber.text.trim().isEmpty
            ? null
            : _accountNumber.text.trim(),
        updatedAt: DateTime.now(),
      );
      await SettingsRepository.instance.saveCompany(company);
      Currencies.setCurrency(_currency);

      if (!mounted) return;
      if (widget.editMode) {
        Navigator.of(context).pop();
      } else {
        Navigator.of(context).pushReplacementNamed(AppRouter.shell);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // void _addZone([String? preset]) {
  //   final z = (preset ?? _zone.text).trim();
  //   if (z.isEmpty) return;
  //   final exists = _zones.any((e) => e.toLowerCase() == z.toLowerCase());
  //   if (exists) {
  //     if (preset == null) _zone.clear();
  //     return;
  //   }
  //   setState(() {
  //     _zones.add(z);
  //     if (preset == null) _zone.clear();
  //   });
  // }

  Future<void> _confirmDelete() async {
    final scheme = Theme.of(context).colorScheme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.warning_amber_rounded, color: scheme.error),
        title: const Text('Delete company profile?'),
        content: const Text(
          'Customers, products and orders will NOT be deleted. '
          'You will be returned to onboarding.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await SettingsRepository.instance.deleteCompany();
      if (!mounted) return;
      context.showSnack('Company profile deleted');
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const OnboardingScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final currencySymbol = Currencies.supported
        .firstWhere(
          (c) => c.code == _currency,
          orElse: () => const CurrencyInfo('PKR', 'Rs', 'Pakistani Rupee'),
        )
        .symbol;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        title: Text(
          widget.editMode ? 'Company Profile' : 'Set up your company',
        ),
        automaticallyImplyLeading: widget.editMode,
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
          child: Row(
            children: [
              if (widget.editMode) ...[
                OutlinedButton.icon(
                  onPressed: _saving ? null : _confirmDelete,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: scheme.error,
                    side: BorderSide(
                      color: scheme.error.withValues(alpha: 0.5),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                  ),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Delete'),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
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
                      : Text(
                          widget.editMode ? 'Save changes' : 'Save & continue',
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            if (!widget.editMode) ...[
              _SetupBanner(scheme: scheme, theme: theme),
              const SizedBox(height: 16),
            ],
            _SectionCard(
              icon: Icons.storefront_outlined,
              title: 'Business & WhatsApp',
              subtitle: 'Used for customer contact and order receipts',
              children: [
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Business name *',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _whatsapp,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'WhatsApp / Phone number *',
                    hintText: 'e.g. +92 300 1234567',
                    prefixIcon: Icon(Icons.chat_outlined),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
              ],
            ),
            const SizedBox(height: 14),
            _SectionCard(
              icon: Icons.location_on_outlined,
              title: 'Depot Address',
              subtitle: 'Shop or plant street address',
              children: [
                TextFormField(
                  controller: _address,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Shop / plant address *',
                    alignLabelWithHint: true,
                    prefixIcon: Icon(Icons.home_work_outlined),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                // V2: Google Maps share link input.
                // const SizedBox(height: 12),
                // TextFormField(
                //   controller: _mapUrl,
                //   keyboardType: TextInputType.url,
                //   textInputAction: TextInputAction.next,
                //   onChanged: _onMapUrlChanged,
                //   decoration: InputDecoration(
                //     labelText: 'Google Maps URL',
                //     hintText: 'https://maps.google.com/?q=...',
                //     prefixIcon: const Icon(Icons.link),
                //     suffixIcon: IconButton(
                //       tooltip: 'Paste from clipboard',
                //       onPressed: _pasteMapUrl,
                //       icon: const Icon(Icons.content_paste, size: 20),
                //     ),
                //   ),
                // ),
              ],
            ),
            const SizedBox(height: 14),
            _SectionCard(
              icon: Icons.local_shipping_outlined,
              title: 'Currency & Delivery Rules',
              subtitle: 'Applies to catalog prices, orders, and totals',
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _currency,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Currency',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                  items: Currencies.supported
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.code,
                          child: Text(
                            '${c.code} · ${c.symbol} — ${c.name}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _currency = v ?? 'PKR'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _fee,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: 'Delivery fee',
                          prefixText: '$currencySymbol ',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _minOrder,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textInputAction: TextInputAction.done,
                        decoration: InputDecoration(
                          labelText: 'Minimum order',
                          prefixText: '$currencySymbol ',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            // _SectionCard(
            //   icon: Icons.map_outlined,
            //   title: 'Service Zones',
            //   subtitle: _zones.isEmpty
            //       ? 'Add areas you deliver to'
            //       : '${_zones.length} active zone${_zones.length == 1 ? '' : 's'}',
            //   children: [
            //     Row(
            //       children: [
            //         Expanded(
            //           child: TextFormField(
            //             controller: _zone,
            //             textCapitalization: TextCapitalization.words,
            //             decoration: const InputDecoration(
            //               labelText: 'Zone or sector name',
            //               hintText: 'e.g. Johar Town Block G',
            //             ),
            //             onFieldSubmitted: (_) => _addZone(),
            //           ),
            //         ),
            //         const SizedBox(width: 8),
            //         FilledButton.tonalIcon(
            //           onPressed: () => _addZone(),
            //           icon: const Icon(Icons.add, size: 18),
            //           label: const Text('Add'),
            //         ),
            //       ],
            //     ),
            //     const SizedBox(height: 10),
            //     if (_zones.isNotEmpty)
            //       Wrap(
            //         spacing: 8,
            //         runSpacing: 8,
            //         children: _zones
            //             .map(
            //               (z) => InputChip(
            //                 label: Text(z),
            //                 onDeleted: () => setState(() => _zones.remove(z)),
            //               ),
            //             )
            //             .toList(),
            //       )
            //     else
            //       Wrap(
            //         spacing: 8,
            //         runSpacing: 8,
            //         children: _suggestedZones
            //             .map(
            //               (s) => ActionChip(
            //                 avatar: const Icon(Icons.add, size: 16),
            //                 label: Text(s),
            //                 onPressed: () => _addZone(s),
            //               ),
            //             )
            //             .toList(),
            //       ),
            //   ],
            // ),
            // const SizedBox(height: 14),
            // _SectionCard(
            //   icon: Icons.account_balance_outlined,
            //   title: 'Bank & Payout Details',
            //   subtitle: 'Optional — printed on invoices and future QR codes',
            //   children: [
            //     TextFormField(
            //       controller: _bankName,
            //       textCapitalization: TextCapitalization.words,
            //       textInputAction: TextInputAction.next,
            //       decoration: const InputDecoration(
            //         labelText: 'Bank name',
            //         prefixIcon: Icon(Icons.account_balance_wallet_outlined),
            //       ),
            //     ),
            //     const SizedBox(height: 12),
            //     TextFormField(
            //       controller: _accountTitle,
            //       textCapitalization: TextCapitalization.words,
            //       textInputAction: TextInputAction.next,
            //       decoration: const InputDecoration(
            //         labelText: 'Account title',
            //         prefixIcon: Icon(Icons.person_outline),
            //       ),
            //     ),
            //     const SizedBox(height: 12),
            //     TextFormField(
            //       controller: _accountNumber,
            //       textCapitalization: TextCapitalization.characters,
            //       textInputAction: TextInputAction.done,
            //       decoration: const InputDecoration(
            //         labelText: 'Account number / IBAN',
            //         helperText:
            //             'Shown on receipts. Used for QR generation later.',
            //         prefixIcon: Icon(Icons.numbers),
            //       ),
            //     ),
            //   ],
            // ),
          ],
        ),
      ),
    );
  }
}

class _SetupBanner extends StatelessWidget {
  final ColorScheme scheme;
  final ThemeData theme;

  const _SetupBanner({required this.scheme, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.water_drop_rounded, color: scheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Quick workspace setup',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Configure your supplier profile once. You can edit zones, fees, and bank details anytime.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onPrimaryContainer.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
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
