// extensions.dart
//
// Currency-aware formatting + small helpers used across screens.

import 'package:flutter/material.dart';

import 'currency.dart';

// ---------------- DateTime ----------------

extension DateTimeX on DateTime {
  bool isSameDay(DateTime other) =>
      year == other.year && month == other.month && day == other.day;

  DateTime get startOfDay => DateTime(year, month, day);
  DateTime get endOfDay => DateTime(year, month, day, 23, 59, 59, 999);

  String get formattedDate {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '$day ${months[month - 1]} $year';
  }

  String get formattedTime {
    final h24 = hour;
    final h12 = h24 == 0 ? 12 : (h24 > 12 ? h24 - 12 : h24);
    final mm = minute.toString().padLeft(2, '0');
    final ampm = h24 >= 12 ? 'PM' : 'AM';
    return '$h12:$mm $ampm';
  }

  String get formattedDateTime => '$formattedDate, $formattedTime';

  String get friendlyDate {
    final now = DateTime.now();
    if (isSameDay(now)) return 'Today';
    if (isSameDay(now.subtract(const Duration(days: 1)))) return 'Yesterday';
    return formattedDate;
  }
}

// ---------------- num (currency) ----------------

extension NumberX on num {
  /// Currency-aware. `1250.0.asMoney` → `"Rs 1,250"`.
  String get asMoney => Currencies.format(this);

  /// Compact. `1250000.0.asMoneyCompact` → `"Rs 1.3M"`.
  String get asMoneyCompact => Currencies.format(this, compact: true);

  // Deprecated aliases kept so existing call sites keep working.
  String get asPkr => asMoney;
  String get asPkrCompact => asMoneyCompact;
}

// ---------------- String ----------------

extension StringX on String {
  bool get isBlank => trim().isEmpty;
  bool get isNotBlank => trim().isNotEmpty;

  String get capitalized =>
      isEmpty ? this : this[0].toUpperCase() + substring(1);

  String truncated(int max) =>
      length <= max ? this : '${substring(0, max - 1)}…';
}

// ---------------- BuildContext ----------------

extension BuildContextX on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get textTheme => Theme.of(this).textTheme;
  Size get screenSize => MediaQuery.sizeOf(this);

  void showSnack(String message, {bool isError = false}) {
    final messenger = ScaffoldMessenger.maybeOf(this);
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? colors.error : null,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}

// // extensions.dart
// //
// // Small, reusable extensions used across screens.
// // Kept dependency-free (no `intl`) to avoid adding a package until needed.

// import 'package:flutter/material.dart';

// // ---------------- DateTime ----------------

// extension DateTimeX on DateTime {
//   /// True if both timestamps fall on the same calendar day.
//   bool isSameDay(DateTime other) =>
//       year == other.year && month == other.month && day == other.day;

//   /// 00:00:00.000 of the same day.
//   DateTime get startOfDay => DateTime(year, month, day);

//   /// 23:59:59.999 of the same day.
//   DateTime get endOfDay => DateTime(year, month, day, 23, 59, 59, 999);

//   /// "25 Dec 2026"
//   String get formattedDate {
//     const months = [
//       'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
//       'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
//     ];
//     return '$day ${months[month - 1]} $year';
//   }

//   /// "3:45 PM"
//   String get formattedTime {
//     final h24 = hour;
//     final h12 = h24 == 0 ? 12 : (h24 > 12 ? h24 - 12 : h24);
//     final mm = minute.toString().padLeft(2, '0');
//     final ampm = h24 >= 12 ? 'PM' : 'AM';
//     return '$h12:$mm $ampm';
//   }

//   /// "25 Dec 2026, 3:45 PM"
//   String get formattedDateTime => '$formattedDate, $formattedTime';

//   /// "Today", "Yesterday", or "25 Dec 2026".
//   String get friendlyDate {
//     final now = DateTime.now();
//     if (isSameDay(now)) return 'Today';
//     if (isSameDay(now.subtract(const Duration(days: 1)))) return 'Yesterday';
//     return formattedDate;
//   }
// }

// // ---------------- double ----------------

// extension DoubleX on double {
//   /// "PKR 1,250" — grouped thousands, no decimals.
//   String get asPkr {
//     final rounded = round();
//     final sign = rounded < 0 ? '-' : '';
//     final str = rounded.abs().toString();
//     final buf = StringBuffer();
//     for (var i = 0; i < str.length; i++) {
//       if (i > 0 && (str.length - i) % 3 == 0) buf.write(',');
//       buf.write(str[i]);
//     }
//     return 'PKR $sign$buf';
//   }

//   /// "PKR 12.5k" / "PKR 1.2M" for compact dashboards.
//   String get asPkrCompact {
//     final v = abs();
//     if (v >= 1000000) return 'PKR ${(this / 1000000).toStringAsFixed(1)}M';
//     if (v >= 1000) return 'PKR ${(this / 1000).toStringAsFixed(1)}k';
//     return asPkr;
//   }
// }

// // ---------------- String ----------------

// extension StringX on String {
//   bool get isBlank => trim().isEmpty;
//   bool get isNotBlank => trim().isNotEmpty;

//   /// "hello world" -> "Hello world"
//   String get capitalized =>
//       isEmpty ? this : this[0].toUpperCase() + substring(1);

//   /// Truncate to [max] chars with an ellipsis.
//   String truncated(int max) =>
//       length <= max ? this : '${substring(0, max - 1)}…';
// }

// // ---------------- BuildContext ----------------

// extension BuildContextX on BuildContext {
//   ThemeData get theme => Theme.of(this);
//   ColorScheme get colors => Theme.of(this).colorScheme;
//   TextTheme get textTheme => Theme.of(this).textTheme;
//   Size get screenSize => MediaQuery.sizeOf(this);
//   EdgeInsets get viewPadding => MediaQuery.viewPaddingOf(this);

//   /// Quick floating snackbar. Red-tinted when [isError] is true.
//   void showSnack(String message, {bool isError = false}) {
//     final messenger = ScaffoldMessenger.maybeOf(this);
//     if (messenger == null) return;
//     messenger.hideCurrentSnackBar();
//     messenger.showSnackBar(
//       SnackBar(
//         content: Text(message),
//         backgroundColor: isError ? colors.error : null,
//         duration: const Duration(seconds: 3),
//       ),
//     );
//   }
// }
