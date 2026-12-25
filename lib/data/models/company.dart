// company.dart
//
// Company profile + delivery settings (single document in the `settings` box
// under the key `company`).

class Company {
  final String businessName;
  final String phone;
  final String? whatsapp;
  final String? logoPath;         // local file path
  final String address;
  final double? latitude;
  final double? longitude;
  final double deliveryFee;
  final double minimumOrder;
  final List<String> serviceZones; // free-form zone names
  final DateTime updatedAt;

  const Company({
    required this.businessName,
    required this.phone,
    this.whatsapp,
    this.logoPath,
    required this.address,
    this.latitude,
    this.longitude,
    this.deliveryFee = 0,
    this.minimumOrder = 0,
    this.serviceZones = const [],
    required this.updatedAt,
  });

  Company copyWith({
    String? businessName,
    String? phone,
    String? whatsapp,
    String? logoPath,
    String? address,
    double? latitude,
    double? longitude,
    double? deliveryFee,
    double? minimumOrder,
    List<String>? serviceZones,
    DateTime? updatedAt,
  }) {
    return Company(
      businessName: businessName ?? this.businessName,
      phone: phone ?? this.phone,
      whatsapp: whatsapp ?? this.whatsapp,
      logoPath: logoPath ?? this.logoPath,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      minimumOrder: minimumOrder ?? this.minimumOrder,
      serviceZones: serviceZones ?? this.serviceZones,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'businessName': businessName,
      'phone': phone,
      'whatsapp': whatsapp,
      'logoPath': logoPath,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'deliveryFee': deliveryFee,
      'minimumOrder': minimumOrder,
      'serviceZones': serviceZones,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Company.fromMap(Map<String, dynamic> map) {
    return Company(
      businessName: map['businessName'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      whatsapp: map['whatsapp'] as String?,
      logoPath: map['logoPath'] as String?,
      address: map['address'] as String? ?? '',
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      deliveryFee: (map['deliveryFee'] as num?)?.toDouble() ?? 0,
      minimumOrder: (map['minimumOrder'] as num?)?.toDouble() ?? 0,
      serviceZones: List<String>.from(map['serviceZones'] ?? const []),
      updatedAt: map['updatedAt'] != null
          ? DateTime.parse(map['updatedAt'] as String)
          : DateTime.now(),
    );
  }
}