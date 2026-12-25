// settings_repository.dart
//
// Stores the single Company document in the `settings` box.

import 'package:hive_ce/hive.dart';

import '../models/company.dart';

class SettingsRepository {
  SettingsRepository._();
  static final SettingsRepository instance = SettingsRepository._();

  static const String _boxName = 'settings';
  static const String _companyKey = 'company';

  Box get _box {
    if (!Hive.isBoxOpen(_boxName)) {
      throw StateError(
        'Hive box "$_boxName" is not open. Init Hive in main.dart.',
      );
    }
    return Hive.box(_boxName);
  }

  bool hasCompany() => _box.containsKey(_companyKey);

  Company? getCompany() {
    final raw = _box.get(_companyKey);
    if (raw == null) return null;
    return Company.fromMap(Map<String, dynamic>.from(raw as Map));
  }

  Future<void> saveCompany(Company company) async {
    final stamped = company.copyWith(updatedAt: DateTime.now());
    await _box.put(_companyKey, stamped.toMap());
  }

  Future<void> deleteCompany() async {
    await _box.delete(_companyKey);
  }
}
