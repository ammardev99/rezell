// order.dart
//
// Order aggregate. Includes `source`, `customerId` (nullable for guests),
// `pointsEarned` (always 0 in V1) and `scheduledFor` (nullable, reserved for V2)
// so V2 can be built on top without a migration.

import 'enums.dart';

/// A single line item on an order. Price fields are snapshotted at order time,
/// so historical receipts stay correct even if the catalog changes later.
class OrderItem {
  final String productId;
  final String productSize;
  final ProductType productType;
  final double unitPrice;
  final double deposit;
  final int quantity;
  final double lineTotal; // (unitPrice + deposit) * quantity

  const OrderItem({
    required this.productId,
    required this.productSize,
    required this.productType,
    required this.unitPrice,
    required this.deposit,
    required this.quantity,
    required this.lineTotal,
  });

  factory OrderItem.compute({
    required String productId,
    required String productSize,
    required ProductType productType,
    required double unitPrice,
    required double deposit,
    required int quantity,
  }) {
    final effective =
        unitPrice + (productType == ProductType.newBottle ? deposit : 0);
    return OrderItem(
      productId: productId,
      productSize: productSize,
      productType: productType,
      unitPrice: unitPrice,
      deposit: deposit,
      quantity: quantity,
      lineTotal: effective * quantity,
    );
  }

  String get label => '$productSize ${productType.label}';

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'productSize': productSize,
      'productType': productType.name,
      'unitPrice': unitPrice,
      'deposit': deposit,
      'quantity': quantity,
      'lineTotal': lineTotal,
    };
  }

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      productId: map['productId'] as String? ?? '',
      productSize: map['productSize'] as String? ?? '',
      productType: enumFromName(
        ProductType.values,
        map['productType'] as String?,
        ProductType.refill,
      ),
      unitPrice: (map['unitPrice'] as num?)?.toDouble() ?? 0,
      deposit: (map['deposit'] as num?)?.toDouble() ?? 0,
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      lineTotal: (map['lineTotal'] as num?)?.toDouble() ?? 0,
    );
  }
}

class Order {
  final String id; // "" for new (repo assigns on save)
  final OrderSource source;
  final String?
  customerId; // normalized phone for local/customer_app, null for guest
  final String? customerName; // guest order (optional)
  final String? customerPhone; // guest order (raw, optional)
  final List<OrderItem> items;
  final double subtotal; // sum of item.lineTotal
  final double deliveryFee;
  final double total; // subtotal + deliveryFee
  final OrderStatus status;
  final Map<String, int>
  emptiesReturned; // size -> count returned on this delivery
  final PaymentStatus paymentStatus;
  final String? notes;
  final String? deliveryAddress; // snapshot at order time
  final double? latitude;
  final double? longitude;
  final DateTime? scheduledFor; // reserved for V2
  final DateTime createdAt;
  final DateTime? deliveredAt;
  final DateTime? cancelledAt;
  final int pointsEarned; // 0 in V1

  const Order({
    required this.id,
    required this.source,
    this.customerId,
    this.customerName,
    this.customerPhone,
    required this.items,
    required this.subtotal,
    this.deliveryFee = 0,
    required this.total,
    this.status = OrderStatus.pending,
    this.emptiesReturned = const {},
    this.paymentStatus = PaymentStatus.pending,
    this.notes,
    this.deliveryAddress,
    this.latitude,
    this.longitude,
    this.scheduledFor,
    required this.createdAt,
    this.deliveredAt,
    this.cancelledAt,
    this.pointsEarned = 0,
  });

  /// Build a new (unsaved) order. Computes subtotal & total.
  factory Order.newOrder({
    required OrderSource source,
    String? customerId,
    String? customerName,
    String? customerPhone,
    required List<OrderItem> items,
    double deliveryFee = 0,
    Map<String, int> emptiesReturned = const {},
    PaymentStatus paymentStatus = PaymentStatus.pending,
    String? notes,
    String? deliveryAddress,
    double? latitude,
    double? longitude,
    DateTime? scheduledFor,
  }) {
    final subtotal = items.fold<double>(0, (sum, i) => sum + i.lineTotal);
    final now = DateTime.now();
    return Order(
      id: '',
      source: source,
      customerId: customerId,
      customerName: customerName,
      customerPhone: customerPhone,
      items: items,
      subtotal: subtotal,
      deliveryFee: deliveryFee,
      total: subtotal + deliveryFee,
      status: OrderStatus.pending,
      emptiesReturned: emptiesReturned,
      paymentStatus: paymentStatus,
      notes: notes,
      deliveryAddress: deliveryAddress,
      latitude: latitude,
      longitude: longitude,
      scheduledFor: scheduledFor,
      createdAt: now,
      pointsEarned: 0,
    );
  }

  /// Total bottles (physical count) in this order.
  int get totalBottles => items.fold<int>(0, (sum, i) => sum + i.quantity);

  bool get isGuest => source == OrderSource.guest;
  bool get isLocal => source == OrderSource.local;
  bool get isOpen =>
      status == OrderStatus.pending || status == OrderStatus.outForDelivery;

  String get displayParty {
    final trimmedName = customerName?.trim();
    if (trimmedName != null && trimmedName.isNotEmpty) {
      return trimmedName;
    }
    if (isGuest) {
      final trimmedPhone = customerPhone?.trim();
      if (trimmedPhone != null && trimmedPhone.isNotEmpty) {
        return trimmedPhone;
      }
      return 'Guest';
    }
    return customerId ?? 'Unknown';
  }

  Order copyWith({
    String? id,
    OrderSource? source,
    String? customerId,
    String? customerName,
    String? customerPhone,
    List<OrderItem>? items,
    double? subtotal,
    double? deliveryFee,
    double? total,
    OrderStatus? status,
    Map<String, int>? emptiesReturned,
    PaymentStatus? paymentStatus,
    String? notes,
    String? deliveryAddress,
    double? latitude,
    double? longitude,
    DateTime? scheduledFor,
    DateTime? createdAt,
    DateTime? deliveredAt,
    DateTime? cancelledAt,
    int? pointsEarned,
  }) {
    return Order(
      id: id ?? this.id,
      source: source ?? this.source,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      items: items ?? this.items,
      subtotal: subtotal ?? this.subtotal,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      total: total ?? this.total,
      status: status ?? this.status,
      emptiesReturned: emptiesReturned ?? this.emptiesReturned,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      notes: notes ?? this.notes,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      scheduledFor: scheduledFor ?? this.scheduledFor,
      createdAt: createdAt ?? this.createdAt,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      pointsEarned: pointsEarned ?? this.pointsEarned,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'source': source.name,
      'customerId': customerId,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'items': items.map((i) => i.toMap()).toList(),
      'subtotal': subtotal,
      'deliveryFee': deliveryFee,
      'total': total,
      'status': status.name,
      'emptiesReturned': emptiesReturned,
      'paymentStatus': paymentStatus.name,
      'notes': notes,
      'deliveryAddress': deliveryAddress,
      'latitude': latitude,
      'longitude': longitude,
      'scheduledFor': scheduledFor?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'deliveredAt': deliveredAt?.toIso8601String(),
      'cancelledAt': cancelledAt?.toIso8601String(),
      'pointsEarned': pointsEarned,
    };
  }

  factory Order.fromMap(Map<String, dynamic> map) {
    return Order(
      id: map['id'] as String? ?? '',
      source: enumFromName(
        OrderSource.values,
        map['source'] as String?,
        OrderSource.guest,
      ),
      customerId: map['customerId'] as String?,
      customerName: map['customerName'] as String?,
      customerPhone: map['customerPhone'] as String?,
      items: (map['items'] as List? ?? const [])
          .map((e) => OrderItem.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0,
      deliveryFee: (map['deliveryFee'] as num?)?.toDouble() ?? 0,
      total: (map['total'] as num?)?.toDouble() ?? 0,
      status: enumFromName(
        OrderStatus.values,
        map['status'] as String?,
        OrderStatus.pending,
      ),
      emptiesReturned: Map<String, int>.from(
        (map['emptiesReturned'] as Map?)?.map(
              (k, v) => MapEntry(k as String, (v as num).toInt()),
            ) ??
            const {},
      ),
      paymentStatus: enumFromName(
        PaymentStatus.values,
        map['paymentStatus'] as String?,
        PaymentStatus.pending,
      ),
      notes: map['notes'] as String?,
      deliveryAddress: map['deliveryAddress'] as String?,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      scheduledFor: map['scheduledFor'] != null
          ? DateTime.parse(map['scheduledFor'] as String)
          : null,
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'] as String)
          : DateTime.now(),
      deliveredAt: map['deliveredAt'] != null
          ? DateTime.parse(map['deliveredAt'] as String)
          : null,
      cancelledAt: map['cancelledAt'] != null
          ? DateTime.parse(map['cancelledAt'] as String)
          : null,
      pointsEarned: (map['pointsEarned'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Result of aggregating orders for the daily dashboard.
class DashboardSummary {
  final int totalOrders;
  final int bottlesDelivered;
  final double cashCollected;
  final double pendingDues;

  const DashboardSummary({
    this.totalOrders = 0,
    this.bottlesDelivered = 0,
    this.cashCollected = 0,
    this.pendingDues = 0,
  });
}
