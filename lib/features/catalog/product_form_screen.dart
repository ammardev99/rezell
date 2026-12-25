// product_form_screen.dart
//
// Add or edit a single product.

import 'package:flutter/material.dart';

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

  static const _presets = ['1L', '1.5L', '5L', '19L', '1G', '2G', '5G'];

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
    if (!_formKey.currentState!.validate()) return;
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
  }

  Future<void> _delete() async {
    if (widget.product == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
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
    final isEdit = widget.product != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit product' : 'Add product'),
        actions: [
          if (isEdit)
            IconButton(
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Size', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _presets
                  .map((s) => ChoiceChip(
                        label: Text(s),
                        selected: _size.text == s,
                        onSelected: (_) => setState(() => _size.text = s),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _size,
              decoration: const InputDecoration(labelText: 'Or type a custom size'),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            const Text('Type', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            SegmentedButton<ProductType>(
              segments: const [
                ButtonSegment(value: ProductType.refill, label: Text('Refill')),
                ButtonSegment(value: ProductType.newBottle, label: Text('New Bottle')),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _price,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Unit price (PKR)'),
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
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Deposit (PKR)',
                  helperText: 'Refundable amount per new bottle',
                ),
              ),
            ],
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('In stock'),
              value: _inStock,
              onChanged: (v) => setState(() => _inStock = v),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _save,
              child: Text(isEdit ? 'Save changes' : 'Add product'),
            ),
          ],
        ),
      ),
    );
  }
}