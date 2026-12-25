// product.dart
//
// A single product entry in the catalog (e.g. "19L Refill", "19L New Bottle").

import 'enums.dart';

class Product {
  final String id;             // "" for new (repo assigns on save)
  final String size;           // "1L", "1.5L", "5L", "19L", "1G", "2G", "5G", custom
  final double unitPrice;
  final ProductType type;
  final double deposit;        // only meaningful for newBottle, 0 otherwise
  final bool inStock;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Product({
    required this.id,
    required this.size,
    required this.unitPrice,
    required this.type,
    this.deposit = 0,
    this.inStock = true,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Convenience factory for a brand-new (unsaved) product.
  factory Product.newProduct({
    required String size,
    required double unitPrice,
    required ProductType type,
    double deposit = 0,
    bool inStock = true,
  }) {
    final now = DateTime.now();
    return Product(
      id: '',
      size: size,
      unitPrice: unitPrice,
      type: type,
      deposit: deposit,
      inStock: inStock,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Price per unit including deposit if this is a new bottle.
  double get effectiveUnitPrice => unitPrice + (type == ProductType.newBottle ? deposit : 0);

  String get label => '$size ${type.label}';

  Product copyWith({
    String? id,
    String? size,
    double? unitPrice,
    ProductType? type,
    double? deposit,
    bool? inStock,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id ?? this.id,
      size: size ?? this.size,
      unitPrice: unitPrice ?? this.unitPrice,
      type: type ?? this.type,
      deposit: deposit ?? this.deposit,
      inStock: inStock ?? this.inStock,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'size': size,
      'unitPrice': unitPrice,
      'type': type.name,
      'deposit': deposit,
      'inStock': inStock,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as String? ?? '',
      size: map['size'] as String? ?? '',
      unitPrice: (map['unitPrice'] as num?)?.toDouble() ?? 0,
      type: enumFromName(
        ProductType.values,
        map['type'] as String?,
        ProductType.refill,
      ),
      deposit: (map['deposit'] as num?)?.toDouble() ?? 0,
      inStock: map['inStock'] as bool? ?? true,
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'] as String)
          : DateTime.now(),
      updatedAt: map['updatedAt'] != null
          ? DateTime.parse(map['updatedAt'] as String)
          : DateTime.now(),
    );
  }
}