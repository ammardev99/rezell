// order_repository.dart
//
// Order CRUD + filters + daily dashboard aggregation.
// Stored in the `orders` box, keyed by order id.

import 'package:hive_ce/hive.dart';
import 'package:hive_ce/hive_ce.dart';
import '../models/enums.dart';
import '../models/order.dart';

class OrderRepository {
  OrderRepository._();
  static final OrderRepository instance = OrderRepository._();

  static const String _boxName = 'orders';

  Box get _box {
    if (!Hive.isBoxOpen(_boxName)) {
      throw StateError('Hive box "$_boxName" is not open. Init Hive in main.dart.');
    }
    return Hive.box(_boxName);
  }

  String _generateId() => 'o_${DateTime.now().microsecondsSinceEpoch}';

  /// All orders, newest first.
  List<Order> getAll() {
    final list = _box.values
        .map((raw) => Order.fromMap(Map<String, dynamic>.from(raw as Map)))
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Order? getById(String id) {
    final raw = _box.get(id);
    if (raw == null) return null;
    return Order.fromMap(Map<String, dynamic>.from(raw as Map));
  }

  /// Insert a new order or update an existing one.
  /// If `order.id` is empty, a new id is generated and returned.
  Future<Order> save(Order order) async {
    if (order.id.isEmpty) {
      final created = order.copyWith(id: _generateId());
      await _box.put(created.id, created.toMap());
      return created;
    }
    await _box.put(order.id, order.toMap());
    return order;
  }

  /// Update just the status; also stamps deliveredAt / cancelledAt.
  Future<Order?> updateStatus(String id, OrderStatus status) async {
    final order = getById(id);
    if (order == null) return null;
    final now = DateTime.now();
    final updated = order.copyWith(
      status: status,
      deliveredAt: status == OrderStatus.delivered ? now : order.deliveredAt,
      cancelledAt: status == OrderStatus.cancelled ? now : order.cancelledAt,
    );
    await _box.put(updated.id, updated.toMap());
    return updated;
  }

  /// Update just the payment status.
  Future<Order?> updatePaymentStatus(String id, PaymentStatus status) async {
    final order = getById(id);
    if (order == null) return null;
    final updated = order.copyWith(paymentStatus: status);
    await _box.put(updated.id, updated.toMap());
    return updated;
  }

  Future<void> delete(String id) async {
    await _box.delete(id);
  }

  /// Flexible filter. All parameters are optional.
  List<Order> filter({
    DateTime? fromDate,       // inclusive (start of day)
    DateTime? toDate,         // inclusive (end of day)
    OrderStatus? status,
    PaymentStatus? paymentStatus,
    OrderSource? source,
    String? customerId,       // normalized phone for local orders
  }) {
    Iterable<Order> result = getAll();

    if (fromDate != null) {
      final from = DateTime(fromDate.year, fromDate.month, fromDate.day);
      result = result.where((o) => !o.createdAt.isBefore(from));
    }
    if (toDate != null) {
      final to = DateTime(toDate.year, toDate.month, toDate.day)
          .add(const Duration(days: 1));
      result = result.where((o) => o.createdAt.isBefore(to));
    }
    if (status != null) {
      result = result.where((o) => o.status == status);
    }
    if (paymentStatus != null) {
      result = result.where((o) => o.paymentStatus == paymentStatus);
    }
    if (source != null) {
      result = result.where((o) => o.source == source);
    }
    if (customerId != null) {
      result = result.where((o) => o.customerId == customerId);
    }
    return result.toList();
  }

  /// Orders for a specific customer (by raw or normalized phone).
  List<Order> getByCustomer(String rawPhone) {
    final key = _normalizeLikeCustomerRepo(rawPhone);
    return filter(customerId: key);
  }

  /// Today's orders.
  List<Order> getToday() {
    final now = DateTime.now();
    return filter(
      fromDate: now,
      toDate: now,
    );
  }

  /// Orders that still need action (pending or out for delivery).
  List<Order> getOpen() {
    return getAll()
        .where((o) => o.isOpen)
        .toList();
  }

  /// Aggregated summary for a day (defaults to today).
  DashboardSummary summaryForDay({DateTime? date}) {
    final day = date ?? DateTime.now();
    final orders = filter(fromDate: day, toDate: day);

    var totalOrders = 0;
    var bottlesDelivered = 0;
    var cashCollected = 0.0;
    var pendingDues = 0.0;

    for (final o in orders) {
      if (o.status == OrderStatus.cancelled) continue;
      totalOrders++;
      if (o.status == OrderStatus.delivered) {
        bottlesDelivered += o.totalBottles;
      }
      if (o.paymentStatus == PaymentStatus.paid) {
        cashCollected += o.total;
      } else {
        pendingDues += o.total;
      }
    }

    return DashboardSummary(
      totalOrders: totalOrders,
      bottlesDelivered: bottlesDelivered,
      cashCollected: cashCollected,
      pendingDues: pendingDues,
    );
  }

  // Local copy so this file doesn't need to import customer_repository.
  String _normalizeLikeCustomerRepo(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length == 11 && digits.startsWith('0')) {
      return '92${digits.substring(1)}';
    }
    if (digits.length == 10) {
      return '92$digits';
    }
    return digits;
  }
}