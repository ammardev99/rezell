// product_repository.dart
//
// CRUD for catalog products. Stored in the `products` box, keyed by product id.

import 'package:hive_ce/hive.dart';

import '../models/product.dart';

class ProductRepository {
  ProductRepository._();
  static final ProductRepository instance = ProductRepository._();

  static const String _boxName = 'products';

  Box get _box {
    if (!Hive.isBoxOpen(_boxName)) {
      throw StateError(
        'Hive box "$_boxName" is not open. Init Hive in main.dart.',
      );
    }
    return Hive.box(_boxName);
  }

  String _generateId() => 'p_${DateTime.now().microsecondsSinceEpoch}';

  /// All products, sorted by size (numeric part if possible) then type.
  List<Product> getAll() {
    final list = _box.values
        .map((raw) => Product.fromMap(Map<String, dynamic>.from(raw as Map)))
        .toList();
    list.sort((a, b) {
      final c = a.size.compareTo(b.size);
      return c != 0 ? c : a.type.index.compareTo(b.type.index);
    });
    return list;
  }

  Product? getById(String id) {
    final raw = _box.get(id);
    if (raw == null) return null;
    return Product.fromMap(Map<String, dynamic>.from(raw as Map));
  }

  /// Insert a new product or update an existing one.
  /// If `product.id` is empty, a new id is generated and returned.
  Future<Product> save(Product product) async {
    if (product.id.isEmpty) {
      final created = product.copyWith(
        id: _generateId(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await _box.put(created.id, created.toMap());
      return created;
    }
    final updated = product.copyWith(updatedAt: DateTime.now());
    await _box.put(updated.id, updated.toMap());
    return updated;
  }

  Future<void> delete(String id) async {
    await _box.delete(id);
  }

  Future<void> clearAll() async {
    await _box.clear();
  }

  Future<void> toggleStock(String id) async {
    final product = getById(id);
    if (product == null) return;
    await save(product.copyWith(inStock: !product.inStock));
  }
}
