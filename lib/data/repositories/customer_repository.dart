// customer_repository.dart
//
// Local customer CRM. The `customers` box is keyed by the *normalized* phone
// number so V2 (phone OTP login) can auto-link to records created here.

import 'package:hive_ce/hive.dart';

import '../models/customer.dart';

class CustomerRepository {
  CustomerRepository._();
  static final CustomerRepository instance = CustomerRepository._();

  static const String _boxName = 'customers';

  Box get _box {
    if (!Hive.isBoxOpen(_boxName)) {
      throw StateError(
        'Hive box "$_boxName" is not open. Init Hive in main.dart.',
      );
    }
    return Hive.box(_boxName);
  }

  /// Normalize a phone number for use as a stable key.
  /// MVP assumption: Pakistan (+92). Adjust in one place if needed.
  ///   "0300-1234567"   -> "923001234567"
  ///   "+92 300 1234567" -> "923001234567"
  ///   "3001234567"     -> "923001234567"
  static String normalizePhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length == 11 && digits.startsWith('0')) {
      return '92${digits.substring(1)}';
    }
    if (digits.length == 10) {
      return '92$digits';
    }
    return digits;
  }

  List<Customer> getAll() {
    final list = _box.values
        .map((raw) => Customer.fromMap(Map<String, dynamic>.from(raw as Map)))
        .toList();
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  /// Look up by raw or normalized phone — handles both.
  Customer? getByPhone(String rawPhone) {
    final key = normalizePhone(rawPhone);
    final raw = _box.get(key);
    if (raw == null) return null;
    return Customer.fromMap(Map<String, dynamic>.from(raw as Map));
  }

  /// Insert or update. The phone is normalized before saving and used as key.
  Future<Customer> save(Customer customer) async {
    final key = normalizePhone(customer.phone);
    if (key.isEmpty) {
      throw ArgumentError('Customer phone is empty after normalization.');
    }
    final stored = customer.copyWith(phone: key, updatedAt: DateTime.now());
    await _box.put(key, stored.toMap());
    return stored;
  }

  Future<void> delete(String rawPhone) async {
    final key = normalizePhone(rawPhone);
    await _box.delete(key);
  }

  /// Add [delta] empty bottles of [size] to the customer's balance.
  /// Use a negative delta to return empties from the customer.
  Future<Customer?> adjustEmptyBottles(
    String rawPhone,
    String size,
    int delta,
  ) async {
    final customer = getByPhone(rawPhone);
    if (customer == null) return null;
    final current = customer.emptyBottleBalance[size] ?? 0;
    final next = current + delta;
    final map = Map<String, int>.from(customer.emptyBottleBalance);
    if (next <= 0) {
      map.remove(size);
    } else {
      map[size] = next;
    }
    return save(customer.copyWith(emptyBottleBalance: map));
  }

  /// Increase the customer's cash balance (they owe us more).
  Future<Customer?> addPaymentBalance(String rawPhone, double amount) async {
    final customer = getByPhone(rawPhone);
    if (customer == null) return null;
    return save(
      customer.copyWith(paymentBalance: customer.paymentBalance + amount),
    );
  }

  /// Reduce the customer's balance (they paid us [amount]).
  /// Clamps at 0 — overpayment is not tracked in V1.
  Future<Customer?> applyPayment(String rawPhone, double amount) async {
    final customer = getByPhone(rawPhone);
    if (customer == null) return null;
    final next = customer.paymentBalance - amount;
    return save(customer.copyWith(paymentBalance: next < 0 ? 0 : next));
  }
}
