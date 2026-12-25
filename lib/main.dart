// main.dart
//
// App entry point. Initializes Hive (opens all V1 boxes) before running
// the widget tree so every repository can read/write immediately.

import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/hive_init.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await HiveInit.init();
  runApp(const RezellApp());
}