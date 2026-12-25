// order_entry_screen.dart
//
// Unified order entry screen. Defaults to Guest mode when no customer is
// selected; picking a customer enables custom pricing, delivery fee, and
// empty-bottle tracking. Navigates to ReceiptScreen on save.

import 'package:flutter/material.dart';

import '../../core/currency.dart';
import '../../core/extensions.dart';
import '../../core/phone_normalizer.dart';
import '../../data/models/customer.dart';
import '../../data/models/enums.dart';
import '../../data/models/order.dart';
import '../../data/models/product.dart';
import '../../data/repositories/customer_repository.dart';
import '../../data/repositories/order_repository.dart';
import '../../data/repositories/product_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../widgets/empty_return_dialog.dart';
import '../../widgets/payment_toggle.dart';
import '../../widgets/qty_stepper.dart';
import 'receipt_screen.dart';

class OrderEntryScreen extends StatefulWidget {
  const OrderEntryScreen({super.key});

  @override
  State<OrderEntryScreen> createState() => _OrderEntryScreenState();
}

class _OrderEntryScreenState extends State<OrderEntryScreen> {
  Customer? _customer;
  List<Customer> _allCustomers = [];
  List<Product> _products = [];

  final _guestName = TextEditingController();
  final _guestPhone = TextEditingController();
  final _deliveryFeeController = TextEditingController();
  final _notes = TextEditingController();

  final Map<String, int> _qty = {};
  final Map<String, int> _emptiesReturned = {};
  PaymentStatus _payment = PaymentStatus.pending;
  OrderStatus _status = OrderStatus.delivered;

  bool _showGuestFields = false;
  bool _initialised = false;
  bool _saving = false;
  bool _feeManuallyEdited = false;

  bool get _isGuest => _customer == null;

  double _companyDeliveryFee() {
    final fee = SettingsRepository.instance.getCompany()?.deliveryFee ?? 0.0;
    return fee < 0 ? 0.0 : fee;
  }

  double _defaultDeliveryFeeFor({required bool isGuest}) {
    // Prefill from the store/company delivery fee for both Guest and Account
    // orders so the user can edit, clear, or reset it anytime.
    return _companyDeliveryFee();
  }

  String _formatFeeInput(double fee) {
    if (fee <= 0) return '';
    return fee == fee.truncateToDouble()
        ? fee.toStringAsFixed(0)
        : fee.toString();
  }

  void _syncDeliveryFeeField({required bool isGuest, bool force = false}) {
    if (_feeManuallyEdited && !force) return;
    final fee = _defaultDeliveryFeeFor(isGuest: isGuest);
    final formatted = _formatFeeInput(fee);
    if (_deliveryFeeController.text != formatted) {
      _deliveryFeeController.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _allCustomers = CustomerRepository.instance.getAll();
    _products = ProductRepository.instance
        .getAll()
        .where((p) => p.inStock)
        .toList();
    _syncDeliveryFeeField(isGuest: true, force: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialised) return;
    _initialised = true;
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is String && args.isNotEmpty) {
      _customer = CustomerRepository.instance.getByPhone(args);
    }
    _syncDeliveryFeeField(isGuest: _isGuest, force: true);
  }

  @override
  void dispose() {
    _guestName.dispose();
    _guestPhone.dispose();
    _deliveryFeeController.dispose();
    _notes.dispose();
    super.dispose();
  }

  double _unitPriceFor(Product p) =>
      _customer?.customPricing[p.id] ?? p.unitPrice;

  double _effectivePriceFor(Product p) =>
      _unitPriceFor(p) + (p.type == ProductType.newBottle ? p.deposit : 0);

  List<OrderItem> _items() {
    final list = <OrderItem>[];
    for (final p in _products) {
      final q = _qty[p.id] ?? 0;
      if (q == 0) continue;
      list.add(
        OrderItem.compute(
          productId: p.id,
          productSize: p.size,
          productType: p.type,
          unitPrice: _unitPriceFor(p),
          deposit: p.deposit,
          quantity: q,
        ),
      );
    }
    return list;
  }

  double _subtotal() => _items().fold(0.0, (s, i) => s + i.lineTotal);

  double _deliveryFee() {
    final raw = _deliveryFeeController.text.trim();
    if (raw.isEmpty) return 0.0;
    final parsed = double.tryParse(raw);
    if (parsed == null || parsed.isNaN || parsed.isInfinite || parsed < 0) {
      return 0.0;
    }
    return parsed;
  }

  double _total() => _subtotal() + _deliveryFee();

  Future<void> _pickCustomer() async {
    final picked = await showModalBottomSheet<Customer>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CustomerPickerSheet(customers: _allCustomers),
    );
    if (picked != null) {
      setState(() {
        _customer = picked;
        _showGuestFields = false;
        _emptiesReturned.clear();
        _syncDeliveryFeeField(isGuest: false);
      });
    }
  }

  void _clearCustomer() {
    setState(() {
      _customer = null;
      _emptiesReturned.clear();
      _syncDeliveryFeeField(isGuest: true);
    });
  }

  Future<void> _returnEmpties() async {
    if (_customer == null) return;
    final sizes = <String>{
      ..._customer!.emptyBottleBalance.keys,
      ..._products.map((p) => p.size),
    }.toList()..sort();

    final result = await EmptyReturnDialog.show(
      context,
      customerBalance: _customer!.emptyBottleBalance,
      sizes: sizes,
    );
    if (result != null) {
      setState(() {
        _emptiesReturned
          ..clear()
          ..addAll(result);
      });
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final items = _items();
    if (items.isEmpty) {
      context.showSnack('Add at least one product', isError: true);
      return;
    }

    setState(() => _saving = true);
    try {
      final now = DateTime.now();
      final fee = _deliveryFee();
      final Order baseOrder;
      if (_isGuest) {
        baseOrder = Order.newOrder(
          source: OrderSource.guest,
          customerName: _guestName.text.trim().isEmpty
              ? null
              : _guestName.text.trim(),
          customerPhone: _guestPhone.text.trim().isEmpty
              ? null
              : _guestPhone.text.trim(),
          items: items,
          deliveryFee: fee,
          paymentStatus: _payment,
          notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        );
      } else {
        baseOrder = Order.newOrder(
          source: OrderSource.local,
          customerId: _customer!.phone,
          customerName: _customer!.name,
          items: items,
          deliveryFee: fee,
          emptiesReturned: Map<String, int>.from(_emptiesReturned),
          paymentStatus: _payment,
          notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
          deliveryAddress: _customer!.address,
          latitude: _customer!.latitude,
          longitude: _customer!.longitude,
        );
      }

      final order = baseOrder.copyWith(
        status: _status,
        deliveredAt: _status == OrderStatus.delivered ? now : null,
        cancelledAt: _status == OrderStatus.cancelled ? now : null,
      );

      final saved = await OrderRepository.instance.save(order);

      if (_customer != null) {
        var updated = _customer!;
        if (_emptiesReturned.isNotEmpty) {
          final map = Map<String, int>.from(updated.emptyBottleBalance);
          for (final e in _emptiesReturned.entries) {
            final next = (map[e.key] ?? 0) - e.value;
            if (next <= 0) {
              map.remove(e.key);
            } else {
              map[e.key] = next;
            }
          }
          updated = updated.copyWith(emptyBottleBalance: map);
        }
        if (_payment == PaymentStatus.pending) {
          updated = updated.copyWith(
            paymentBalance: updated.paymentBalance + saved.total,
          );
        }
        await CustomerRepository.instance.save(updated);
      }

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => ReceiptScreen(orderId: saved.id)),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final defaultFee = _defaultDeliveryFeeFor(isGuest: _isGuest);
    final currentFee = _deliveryFee();

    final guestLabel = [
      _guestName.text.trim(),
      _guestPhone.text.trim(),
    ].where((s) => s.isNotEmpty).join(' · ');

    return Scaffold(
      appBar: AppBar(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        title: const Text('New Order'),
      ),
      bottomNavigationBar: _products.isEmpty
          ? null
          : SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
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
                      : Text('Save & receipt · ${_total().asMoney}'),
                ),
              ),
            ),
      body: _products.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No in-stock products. Add products in Catalog first.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
              children: [
                // Minimal party bar: Guest by default, person icon picks account, + toggles guest name/phone
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _isGuest
                        ? scheme.surfaceContainerLowest
                        : scheme.primaryContainer.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _isGuest
                          ? scheme.outlineVariant.withValues(alpha: 0.7)
                          : scheme.primary.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: _pickCustomer,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _isGuest
                                        ? (guestLabel.isEmpty
                                              ? 'Guest'
                                              : guestLabel)
                                        : _customer!.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (!_isGuest)
                                    Text(
                                      PhoneNormalizer.display(_customer!.phone),
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: scheme.onPrimaryContainer,
                                          ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          if (!_isGuest) ...[
                            if (_customer!.totalEmptyBottles > 0)
                              Padding(
                                padding: const EdgeInsets.only(right: 4),
                                child: Text(
                                  '${_customer!.totalEmptyBottles} empty',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: Colors.orange.shade900,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            IconButton(
                              tooltip: 'Back to guest',
                              onPressed: _clearCustomer,
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.close, size: 18),
                            ),
                          ] else
                            IconButton(
                              tooltip: 'Add guest name & phone',
                              onPressed: () => setState(
                                () => _showGuestFields = !_showGuestFields,
                              ),
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                _showGuestFields ? Icons.remove : Icons.add,
                                size: 20,
                              ),
                            ),
                          IconButton(
                            tooltip: 'Select customer account',
                            onPressed: _pickCustomer,
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              _isGuest
                                  ? Icons.person_outline
                                  : Icons.person_rounded,
                              color: scheme.primary,
                            ),
                          ),
                        ],
                      ),
                      if (_isGuest && _showGuestFields) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _guestName,
                                textCapitalization: TextCapitalization.words,
                                onChanged: (_) => setState(() {}),
                                decoration: const InputDecoration(
                                  labelText: 'Name',
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _guestPhone,
                                keyboardType: TextInputType.phone,
                                onChanged: (_) => setState(() {}),
                                decoration: const InputDecoration(
                                  labelText: 'Phone',
                                  isDense: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Products list
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.7),
                    ),
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < _products.length; i++) ...[
                        if (i > 0)
                          Divider(
                            height: 12,
                            color: scheme.outlineVariant.withValues(
                              alpha: 0.45,
                            ),
                          ),
                        _ProductRow(
                          product: _products[i],
                          price: _effectivePriceFor(_products[i]),
                          hasCustomPrice:
                              _customer?.customPricing[_products[i].id] != null,
                          quantity: _qty[_products[i].id] ?? 0,
                          onChanged: (v) => setState(() {
                            if (v == 0) {
                              _qty.remove(_products[i].id);
                            } else {
                              _qty[_products[i].id] = v;
                            }
                          }),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Compact controls: status, delivery fee, empties (account only), payment, notes
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.7),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<OrderStatus>(
                        initialValue: _status,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Order status',
                          isDense: true,
                          prefixIcon: const Icon(
                            Icons.local_shipping_outlined,
                            size: 18,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        items: OrderStatus.values
                            .map(
                              (s) => DropdownMenuItem(
                                value: s,
                                child: Text(s.label),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _status = v);
                        },
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _deliveryFeeController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {
                          _feeManuallyEdited = true;
                        }),
                        decoration: InputDecoration(
                          labelText: 'Delivery fee (${Currencies.code})',
                          hintText: '0',
                          isDense: true,
                          prefixIcon: const Icon(
                            Icons.confirmation_number_outlined,
                            size: 18,
                          ),
                          suffixIcon: currentFee != defaultFee
                              ? IconButton(
                                  tooltip:
                                      'Reset to default (${defaultFee.asMoney})',
                                  onPressed: () => setState(() {
                                    _feeManuallyEdited = false;
                                    _syncDeliveryFeeField(
                                      isGuest: _isGuest,
                                      force: true,
                                    );
                                  }),
                                  icon: const Icon(Icons.refresh, size: 18),
                                )
                              : null,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (!_isGuest) ...[
                            ActionChip(
                              avatar: const Icon(
                                Icons.recycling_outlined,
                                size: 16,
                              ),
                              label: Text(
                                _emptiesReturned.isEmpty
                                    ? 'Empties'
                                    : '${_emptiesReturned.values.fold(0, (a, b) => a + b)} back',
                              ),
                              onPressed: _returnEmpties,
                            ),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: PaymentToggle(
                                value: _payment,
                                onChanged: (v) => setState(() => _payment = v),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _notes,
                        maxLines: 1,
                        decoration: const InputDecoration(
                          labelText: 'Note',
                          isDense: true,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Totals
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.7),
                    ),
                  ),
                  child: Column(
                    children: [
                      if (currentFee > 0) ...[
                        _TotalRow(
                          label: 'Subtotal',
                          value: _subtotal().asMoney,
                        ),
                        _TotalRow(label: 'Delivery', value: currentFee.asMoney),
                        const Divider(height: 12),
                      ],
                      _TotalRow(
                        label: 'Total',
                        value: _total().asMoney,
                        bold: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  final Product product;
  final double price;
  final bool hasCustomPrice;
  final int quantity;
  final ValueChanged<int> onChanged;

  const _ProductRow({
    required this.product,
    required this.price,
    required this.hasCustomPrice,
    required this.quantity,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.label,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(
                '${price.asMoney}${hasCustomPrice ? ' (custom)' : ''}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        QtyStepper(value: quantity, min: 0, onChanged: onChanged),
      ],
    );
  }
}

class _TotalRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  const _TotalRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
      fontSize: bold ? 16 : 14,
    );
    return Row(
      children: [
        Text(label, style: style),
        const Spacer(),
        Text(value, style: style),
      ],
    );
  }
}

class _CustomerPickerSheet extends StatefulWidget {
  final List<Customer> customers;
  const _CustomerPickerSheet({required this.customers});

  @override
  State<_CustomerPickerSheet> createState() => _CustomerPickerSheetState();
}

class _CustomerPickerSheetState extends State<_CustomerPickerSheet> {
  final _search = TextEditingController();
  List<Customer> _filtered = [];

  @override
  void initState() {
    super.initState();
    _filtered = widget.customers;
    _search.addListener(_filter);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _filter() {
    final q = _search.text.trim().toLowerCase();
    final digits = q.replaceAll(RegExp(r'[^0-9]'), '');
    setState(() {
      if (q.isEmpty) {
        _filtered = widget.customers;
      } else {
        _filtered = widget.customers.where((c) {
          final byName = c.name.toLowerCase().contains(q);
          final byPhone = digits.isNotEmpty && c.phone.contains(digits);
          final byAddress = c.address.toLowerCase().contains(q);
          final byLandmark =
              c.landmark != null && c.landmark!.toLowerCase().contains(q);
          return byName || byPhone || byAddress || byLandmark;
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _search,
                decoration: const InputDecoration(
                  hintText: 'Search customer, phone, address, or landmark',
                  prefixIcon: Icon(Icons.search),
                ),
                autofocus: true,
              ),
            ),
            Flexible(
              child: _filtered.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(32),
                      child: Text('No customers found.'),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: _filtered.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final c = _filtered[i];
                        final hasAddress = c.address.trim().isNotEmpty;
                        final hasLandmark =
                            c.landmark != null && c.landmark!.trim().isNotEmpty;
                        final locationLine = [
                          if (hasAddress) c.address.trim(),
                          if (hasLandmark) c.landmark!.trim(),
                        ].join(' | ');

                        return ListTile(
                          title: Text(
                            c.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                PhoneNormalizer.display(c.phone),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              if (locationLine.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  locationLine,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurface,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          onTap: () => Navigator.of(context).pop(c),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
