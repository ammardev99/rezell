// settings_repository.dart
//
// Company document + onboarding flag.

import 'package:hive_ce/hive.dart';

import '../models/company.dart';

class SettingsRepository {
  SettingsRepository._();
  static final SettingsRepository instance = SettingsRepository._();

  static const String _boxName = 'settings';
  static const String _companyKey = 'company';
  static const String _onboardingKey = 'onboarding_seen';

  Box get _box {
    if (!Hive.isBoxOpen(_boxName)) {
      throw StateError('Hive box "$_boxName" is not open.');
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
    await _box.put(
      _companyKey,
      company.copyWith(updatedAt: DateTime.now()).toMap(),
    );
  }

  Future<void> deleteCompany() async {
    await _box.delete(_companyKey);
  }

  Future<void> clearAll() async {
    await _box.clear();
  }

  bool hasSeenOnboarding() =>
      _box.get(_onboardingKey, defaultValue: false) as bool;

  Future<void> markOnboardingSeen() => _box.put(_onboardingKey, true);
}
