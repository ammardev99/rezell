// hive_init.dart
//
// Single entry point for opening all Hive boxes.
// Box names MUST match the constants used by the repositories
// (settings / products / customers / orders).

import 'package:hive_ce_flutter/hive_flutter.dart';

class HiveInit {
  HiveInit._();

  // Box names
  static const String settingsBox = 'settings';
  static const String productsBox = 'products';
  static const String customersBox = 'customers';
  static const String ordersBox = 'orders';

  static const List<String> _allBoxes = [
    settingsBox,
    productsBox,
    customersBox,
    ordersBox,
  ];

  /// Call once at app startup (see main.dart).
  static Future<void> init() async {
    await Hive.initFlutter();
    for (final name in _allBoxes) {
      await Hive.openBox(name);
    }
  }

  /// Wipe every box. Used by Backup & Restore "restore" flow.
  static Future<void> clearAll() async {
    for (final name in _allBoxes) {
      final box = Hive.box(name);
      await box.clear();
    }
  }

  /// Close all boxes (rarely needed; useful in tests).
  static Future<void> close() async {
    await Hive.close();
  }
}