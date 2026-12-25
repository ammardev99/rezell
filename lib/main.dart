// main.dart
//
// App entry. Initializes Hive, seeds currency from stored company, runs app.

import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/currency.dart';
import 'core/hive_init.dart';
import 'data/repositories/settings_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await HiveInit.init();

  final company = SettingsRepository.instance.getCompany();
  if (company != null) {
    Currencies.setCurrency(company.currencyCode);
  }

  runApp(const RezellApp());
}
