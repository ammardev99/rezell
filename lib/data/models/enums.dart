// enums.dart
//
// Shared enums for Rezell V1.
// `OrderSource.customerApp` is reserved for V2 — never remove it.

enum OrderSource {
  guest('Guest'),
  local('Local Customer'),
  customerApp('Customer App'); // reserved for V2

  final String label;
  const OrderSource(this.label);
}

enum OrderStatus {
  pending('Pending'),
  outForDelivery('Out for Delivery'),
  delivered('Delivered'),
  cancelled('Cancelled');

  final String label;
  const OrderStatus(this.label);
}

enum PaymentStatus {
  paid('Paid'),
  pending('Pending');

  final String label;
  const PaymentStatus(this.label);
}

enum ProductType {
  refill('Refill'),
  newBottle('New Bottle');

  final String label;
  const ProductType(this.label);
}

/// Generic helper to parse an enum by its `.name`.
/// Returns [fallback] if [name] is null or unknown.
T enumFromName<T extends Enum>(List<T> values, String? name, T fallback) {
  if (name == null) return fallback;
  return values.firstWhere((e) => e.name == name, orElse: () => fallback);
}