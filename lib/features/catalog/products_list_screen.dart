// products_list_screen.dart
//
// List of catalog products. FAB adds a new one.

import 'package:flutter/material.dart';

import '../../data/models/enums.dart';
import '../../data/models/product.dart';
import '../../data/repositories/product_repository.dart';
import 'product_form_screen.dart';

class ProductsListScreen extends StatefulWidget {
  const ProductsListScreen({super.key});

  @override
  State<ProductsListScreen> createState() => _ProductsListScreenState();
}

class _ProductsListScreenState extends State<ProductsListScreen> {
  List<Product> _products = [];

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() => _products = ProductRepository.instance.getAll());
  }

  Future<void> _openForm({Product? product}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ProductFormScreen(product: product)),
    );
    _reload();
  }

  Future<void> _toggleStock(Product p) async {
    await ProductRepository.instance.toggleStock(p.id);
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Catalog')),
      body: _products.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'No products yet.\nTap the + button to add one.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.only(bottom: 80),
              itemCount: _products.length,
              // ignore: unnecessary_underscores
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final p = _products[i];
                return ListTile(
                  onTap: () => _openForm(product: p),
                  title: Text(
                    p.label,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'PKR ${p.unitPrice.toStringAsFixed(0)}'
                    '${p.type == ProductType.newBottle && p.deposit > 0 ? ' + ${p.deposit.toStringAsFixed(0)} deposit' : ''}',
                  ),
                  trailing: Switch(
                    value: p.inStock,
                    onChanged: (_) => _toggleStock(p),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
