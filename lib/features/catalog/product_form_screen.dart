// product_form_screen.dart
//
// Add or edit a single product.

import 'package:flutter/material.dart';

import '../../core/currency.dart';
import '../../data/models/enums.dart';
import '../../data/models/product.dart';
import '../../data/repositories/product_repository.dart';

class ProductFormScreen extends StatefulWidget {
  final Product? product; // null = new
  const ProductFormScreen({super.key, this.product});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _size;
  late final TextEditingController _price;
  late final TextEditingController _deposit;
  late ProductType _type;
  late bool _inStock;
  bool _saving = false;

  static const _presets = ['1L', '1.5L', '5L', '19L'];

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _size = TextEditingController(text: p?.size ?? '');
    _price = TextEditingController(text: (p?.unitPrice ?? 0).toString());
    _deposit = TextEditingController(text: (p?.deposit ?? 0).toString());
    _type = p?.type ?? ProductType.refill;
    _inStock = p?.inStock ?? true;
  }

  @override
  void dispose() {
    _size.dispose();
    _price.dispose();
    _deposit.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);

    try {
      final base = widget.product ??
          Product.newProduct(
            size: _size.text.trim(),
            unitPrice: 0,
            type: _type,
          );
      final updated = base.copyWith(
        size: _size.text.trim(),
        unitPrice: double.tryParse(_price.text.trim()) ?? 0,
        type: _type,
        deposit: _type == ProductType.newBottle
            ? (double.tryParse(_deposit.text.trim()) ?? 0)
            : 0,
        inStock: _inStock,
      );
      await ProductRepository.instance.save(updated);
      if (!mounted) return;
      Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    if (widget.product == null || _saving) return;
    final scheme = Theme.of(context).colorScheme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.delete_outline, color: scheme.error),
        title: const Text('Delete product?'),
        content: const Text(
          'Past orders will keep their snapshot of this product. '
          'Only the catalog entry is removed.',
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
      await ProductRepository.instance.delete(widget.product!.id);
      if (!mounted) return;
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isEdit = widget.product != null;
    final currencySymbol = Currencies.symbol;
    final priceVal = double.tryParse(_price.text.trim()) ?? 0;
    final depositVal = double.tryParse(_deposit.text.trim()) ?? 0;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        title: Text(isEdit ? 'Edit product' : 'Add product'),
        actions: [
          if (isEdit)
            IconButton(
              tooltip: 'Delete product',
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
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
                : Text(isEdit ? 'Save changes' : 'Add product'),
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            _ProductSectionCard(
              icon: Icons.straighten_outlined,
              title: 'Container Size',
              subtitle: 'Pick a common volume or enter a custom label',
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _presets
                      .map(
                        (s) => ChoiceChip(
                          label: Text(s),
                          selected: _size.text.trim() == s,
                          onSelected: (_) => setState(() => _size.text = s),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _size,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Capacity size *',
                    hintText: 'e.g. 19L, 5G, 500ml',
                    prefixIcon: Icon(Icons.water_drop_outlined),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
              ],
            ),
            const SizedBox(height: 14),
            _ProductSectionCard(
              icon: Icons.category_outlined,
              title: 'Product Type & Availability',
              subtitle: 'Controls deposit handling and catalog visibility',
              children: [
                SegmentedButton<ProductType>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: ProductType.refill,
                      icon: Icon(Icons.sync_rounded, size: 18),
                      label: Text('Refill'),
                    ),
                    ButtonSegment(
                      value: ProductType.newBottle,
                      icon: Icon(Icons.inventory_2_outlined, size: 18),
                      label: Text('New Bottle'),
                    ),
                  ],
                  selected: {_type},
                  onSelectionChanged: (s) => setState(() => _type = s.first),
                ),
                const SizedBox(height: 12),
                // Container(
                //   decoration: BoxDecoration(
                //     color: scheme.surfaceContainerLowest,
                //     borderRadius: BorderRadius.circular(12),
                //     border: Border.all(
                //       color: scheme.outlineVariant.withValues(alpha: 0.65),
                //     ),
                //   ),
                //   child: SwitchListTile(
                //     contentPadding: const EdgeInsets.symmetric(
                //       horizontal: 12,
                //       vertical: 2,
                //     ),
                //     title: const Text(
                //       'In stock',
                //       style: TextStyle(fontWeight: FontWeight.w600),
                //     ),
                //     subtitle: Text(
                //       _inStock
                //           ? 'Available for new orders'
                //           : 'Hidden from quick selection',
                //       style: theme.textTheme.bodySmall?.copyWith(
                //         color: scheme.onSurfaceVariant,
                //       ),
                //     ),
                //     value: _inStock,
                //     onChanged: (v) => setState(() => _inStock = v),
                //   ),
                // ),
              ],
            ),
            const SizedBox(height: 14),
            _ProductSectionCard(
              icon: Icons.payments_outlined,
              title: 'Pricing',
              subtitle: 'Currency: ${Currencies.code}',
              children: [
                TextFormField(
                  controller: _price,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: _type == ProductType.newBottle
                      ? TextInputAction.next
                      : TextInputAction.done,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Unit price *',
                    prefixText: '$currencySymbol ',
                    prefixIcon: const Icon(Icons.sell_outlined),
                  ),
                  validator: (v) {
                    final p = double.tryParse(v?.trim() ?? '');
                    if (p == null || p < 0) return 'Enter a valid price';
                    return null;
                  },
                ),
                if (_type == ProductType.newBottle) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _deposit,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Bottle deposit',
                      prefixText: '$currencySymbol ',
                      helperText: 'Refundable amount per new bottle',
                      prefixIcon: const Icon(Icons.shield_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Upfront total per bottle',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onPrimaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '$currencySymbol ${(priceVal + depositVal).toStringAsFixed(0)}',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: scheme.onPrimaryContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductSectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final List<Widget> children;

  const _ProductSectionCard({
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
