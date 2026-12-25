// product_picker.dart
//
// Reusable product selector used by both Guest Order and Local Customer Order.
// `ProductPickerSheet.show(...)` returns Map<productId, quantity>.

import 'package:flutter/material.dart';

import '../data/models/enums.dart';
import '../data/models/product.dart';
import '../data/repositories/product_repository.dart';
import 'qty_stepper.dart';

class ProductPickerSheet extends StatefulWidget {
  /// If provided, only these products are shown (e.g. customer's preferred).
  final List<String>? restrictToProductIds;

  /// Optional custom prices (customerId -> {productId: price}).
  final Map<String, double>? customPricing;

  const ProductPickerSheet({
    super.key,
    this.restrictToProductIds,
    this.customPricing,
  });

  static Future<Map<String, int>?> show(
    BuildContext context, {
    List<String>? restrictToProductIds,
    Map<String, double>? customPricing,
  }) {
    return showModalBottomSheet<Map<String, int>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ProductPickerSheet(
        restrictToProductIds: restrictToProductIds,
        customPricing: customPricing,
      ),
    );
  }

  @override
  State<ProductPickerSheet> createState() => _ProductPickerSheetState();
}

class _ProductPickerSheetState extends State<ProductPickerSheet> {
  final Map<String, int> _qty = {};

  @override
  Widget build(BuildContext context) {
    final products = ProductRepository.instance
        .getAll()
        .where((p) => p.inStock)
        .where(
          (p) =>
              widget.restrictToProductIds == null ||
              widget.restrictToProductIds!.contains(p.id),
        )
        .toList();

    final total = _total(products);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
              child: Row(
                children: [
                  const Text(
                    'Select products',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(null),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            if (products.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Text('No in-stock products. Add products in Catalog.'),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: products.length,
                  // ignore: unnecessary_underscores
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) => _ProductRow(
                    product: products[i],
                    quantity: _qty[products[i].id] ?? 0,
                    customPrice: widget.customPricing?[products[i].id],
                    onChanged: (v) {
                      setState(() {
                        if (v == 0) {
                          _qty.remove(products[i].id);
                        } else {
                          _qty[products[i].id] = v;
                        }
                      });
                    },
                  ),
                ),
              ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Row(
                children: [
                  Text(
                    'Total: PKR ${total.toStringAsFixed(0)}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: _qty.isEmpty
                        ? null
                        : () => Navigator.of(context).pop(_qty),
                    child: const Text('Add to order'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  double _total(List<Product> products) {
    var sum = 0.0;
    for (final p in products) {
      final q = _qty[p.id] ?? 0;
      if (q == 0) continue;
      final unit = widget.customPricing?[p.id] ?? p.unitPrice;
      sum += (unit + (p.type == ProductType.newBottle ? p.deposit : 0)) * q;
    }
    return sum;
  }
}

class _ProductRow extends StatelessWidget {
  final Product product;
  final int quantity;
  final double? customPrice;
  final ValueChanged<int> onChanged;

  const _ProductRow({
    required this.product,
    required this.quantity,
    this.customPrice,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = customPrice ?? product.unitPrice;
    final effective =
        base + (product.type == ProductType.newBottle ? product.deposit : 0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  'PKR ${effective.toStringAsFixed(0)}'
                  '${product.type == ProductType.newBottle && product.deposit > 0 ? ' incl. deposit' : ''}'
                  '${customPrice != null ? ' • custom price' : ''}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          QtyStepper(
            value: quantity,
            min: 0,
            dense: true,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
