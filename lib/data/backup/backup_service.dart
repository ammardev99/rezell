// backup_service.dart
//
// JSON export/import of every V1 box. Uses the clipboard (no extra packages)
// so the supplier can paste the backup into any notes/email/cloud app.

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:hive_ce/hive.dart';

class BackupService {
  BackupService._();

  static const int schemaVersion = 1;
  static const List<String> _boxes = [
    'settings',
    'products',
    'customers',
    'orders',
  ];

  /// Serialize every box into one JSON-ready map.
  static Future<Map<String, dynamic>> exportData() async {
    final out = <String, dynamic>{
      'schema_version': schemaVersion,
      'exported_at': DateTime.now().toIso8601String(),
    };
    for (final name in _boxes) {
      final box = Hive.box(name);
      final map = <String, dynamic>{};
      for (final key in box.keys) {
        map[key.toString()] = box.get(key);
      }
      out[name] = map;
    }
    return out;
  }

  /// Pretty-printed JSON string of everything.
  static Future<String> exportJson() async {
    final data = await exportData();
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Copy the whole backup to the clipboard.
  static Future<void> copyBackupToClipboard() async {
    final json = await exportJson();
    await Clipboard.setData(ClipboardData(text: json));
  }

  /// Parse and write a backup JSON string. Clears every box first.
  /// Throws [FormatException] on version mismatch or invalid input.
  static Future<void> importFromJson(String jsonStr) async {
    final data = jsonDecode(jsonStr);
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Backup is not a JSON object');
    }
    final version = (data['schema_version'] as num?)?.toInt() ?? 0;
    if (version != schemaVersion) {
      throw FormatException('Unsupported backup version: $version');
    }
    for (final name in _boxes) {
      final box = Hive.box(name);
      await box.clear();
      final section = data[name];
      if (section is Map) {
        for (final entry in section.entries) {
          await box.put(entry.key.toString(), entry.value);
        }
      }
    }
  }

  /// Read clipboard and import. Throws if clipboard is empty.
  static Future<void> importFromClipboard() async {
    final clip = await Clipboard.getData('text/plain');
    final text = clip?.text;
    if (text == null || text.trim().isEmpty) {
      throw const FormatException('Clipboard is empty');
    }
    await importFromJson(text);
  }
}
