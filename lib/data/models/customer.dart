// customer.dart
//
// Local customer record. The Hive box is keyed by the *normalized* phone
// number (digits only, country code prepended — see CustomerRepository).

class Customer {
  final String name;
  final String phone;                          // normalized, also the box key
  final String address;
  final String? landmark;
  final double? latitude;
  final double? longitude;

  /// Product IDs the customer commonly buys (optional).
  final List<String> preferredProductIds;

  /// Per-product custom price overrides (productId -> price). Empty by default.
  final Map<String, double> customPricing;

  /// size -> count of empty bottles the customer currently holds.
  /// Example: {"19L": 3} means the customer owes us 3 empty 19L bottles.
  final Map<String, int> emptyBottleBalance;

  /// Running cash balance the customer owes us.
  /// Positive = customer owes us. 0 = settled.
  final double paymentBalance;

  final DateTime createdAt;
  final DateTime updatedAt;

  const Customer({
    required this.name,
    required this.phone,
    required this.address,
    this.landmark,
    this.latitude,
    this.longitude,
    this.preferredProductIds = const [],
    this.customPricing = const {},
    this.emptyBottleBalance = const {},
    this.paymentBalance = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Build a brand-new customer (timestamps auto-filled).
  factory Customer.create({
    required String name,
    required String phone,
    required String address,
    String? landmark,
    double? latitude,
    double? longitude,
    List<String> preferredProductIds = const [],
    Map<String, double> customPricing = const {},
    Map<String, int> emptyBottleBalance = const {},
    double paymentBalance = 0,
  }) {
    final now = DateTime.now();
    return Customer(
      name: name,
      phone: phone,
      address: address,
      landmark: landmark,
      latitude: latitude,
      longitude: longitude,
      preferredProductIds: preferredProductIds,
      customPricing: customPricing,
      emptyBottleBalance: emptyBottleBalance,
      paymentBalance: paymentBalance,
      createdAt: now,
      updatedAt: now,
    );
  }

  int emptyCountFor(String size) => emptyBottleBalance[size] ?? 0;

  int get totalEmptyBottles =>
      emptyBottleBalance.values.fold(0, (sum, v) => sum + v);

  bool get hasDues => paymentBalance > 0;

  Customer copyWith({
    String? name,
    String? phone,
    String? address,
    String? landmark,
    double? latitude,
    double? longitude,
    List<String>? preferredProductIds,
    Map<String, double>? customPricing,
    Map<String, int>? emptyBottleBalance,
    double? paymentBalance,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Customer(
      name: name ?? this.name,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      landmark: landmark ?? this.landmark,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      preferredProductIds: preferredProductIds ?? this.preferredProductIds,
      customPricing: customPricing ?? this.customPricing,
      emptyBottleBalance: emptyBottleBalance ?? this.emptyBottleBalance,
      paymentBalance: paymentBalance ?? this.paymentBalance,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'phone': phone,
      'address': address,
      'landmark': landmark,
      'latitude': latitude,
      'longitude': longitude,
      'preferredProductIds': preferredProductIds,
      'customPricing': customPricing,
      'emptyBottleBalance': emptyBottleBalance,
      'paymentBalance': paymentBalance,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Customer.fromMap(Map<String, dynamic> map) {
    return Customer(
      name: map['name'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      address: map['address'] as String? ?? '',
      landmark: map['landmark'] as String?,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      preferredProductIds:
          List<String>.from(map['preferredProductIds'] ?? const []),
      customPricing: Map<String, double>.from(
        (map['customPricing'] as Map?)?.map(
              (k, v) => MapEntry(k as String, (v as num).toDouble()),
            ) ??
            const {},
      ),
      emptyBottleBalance: Map<String, int>.from(
        (map['emptyBottleBalance'] as Map?)?.map(
              (k, v) => MapEntry(k as String, (v as num).toInt()),
            ) ??
            const {},
      ),
      paymentBalance: (map['paymentBalance'] as num?)?.toDouble() ?? 0,
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'] as String)
          : DateTime.now(),
      updatedAt: map['updatedAt'] != null
          ? DateTime.parse(map['updatedAt'] as String)
          : DateTime.now(),
    );
  }
}