// currency.dart
//
// Single source of truth for currency. Set the code once (from Company or
// during setup) and every `.asMoney` / `.asPkr` call in the app follows.

class Currencies {
  Currencies._();

  static String _code = 'PKR';
  static String get code => _code;
  static const List<CurrencyInfo> supported = [
    // Existing
    CurrencyInfo('PKR', 'Rs', 'Pakistani Rupee'),
    CurrencyInfo('USD', r'$', 'US Dollar'),
    CurrencyInfo('AED', 'AED', 'UAE Dirham'),
    CurrencyInfo('SAR', 'SAR', 'Saudi Riyal'),
    CurrencyInfo('INR', '₹', 'Indian Rupee'),
    CurrencyInfo('EUR', '€', 'Euro'),
    CurrencyInfo('GBP', '£', 'British Pound'),
    CurrencyInfo('BDT', '৳', 'Bangladeshi Taka'),

    // Middle East (GCC)
    CurrencyInfo('QAR', 'QAR', 'Qatari Riyal'),
    CurrencyInfo('KWD', 'KWD', 'Kuwaiti Dinar'),
    CurrencyInfo('OMR', 'OMR', 'Omani Rial'),
    CurrencyInfo('BHD', 'BHD', 'Bahraini Dinar'),
    CurrencyInfo('JOD', 'JOD', 'Jordanian Dinar'),
    CurrencyInfo('EGP', 'E£', 'Egyptian Pound'),
    CurrencyInfo('TRY', '₺', 'Turkish Lira'),

    // Major Global
    CurrencyInfo('CAD', r'CA$', 'Canadian Dollar'),
    CurrencyInfo('AUD', r'A$', 'Australian Dollar'),
    CurrencyInfo('NZD', r'NZ$', 'New Zealand Dollar'),
    CurrencyInfo('CHF', 'CHF', 'Swiss Franc'),
    CurrencyInfo('JPY', '¥', 'Japanese Yen'),
    CurrencyInfo('CNY', '¥', 'Chinese Yuan'),
    CurrencyInfo('SGD', r'S$', 'Singapore Dollar'),
    CurrencyInfo('HKD', r'HK$', 'Hong Kong Dollar'),

    // South & Southeast Asia
    CurrencyInfo('MYR', 'RM', 'Malaysian Ringgit'),
    CurrencyInfo('IDR', 'Rp', 'Indonesian Rupiah'),
    CurrencyInfo('PHP', '₱', 'Philippine Peso'),
    CurrencyInfo('THB', '฿', 'Thai Baht'),
    CurrencyInfo('LKR', 'Rs', 'Sri Lankan Rupee'),
    CurrencyInfo('NPR', 'Rs', 'Nepalese Rupee'),
    CurrencyInfo('AFN', '؋', 'Afghan Afghani'),
    CurrencyInfo('VND', '₫', 'Vietnamese Dong'),

    // Africa & Others
    CurrencyInfo('ZAR', 'R', 'South African Rand'),
    CurrencyInfo('NGN', '₦', 'Nigerian Naira'),
    CurrencyInfo('KES', 'KSh', 'Kenyan Shilling'),
    CurrencyInfo('BRL', r'R$', 'Brazilian Real'),
    CurrencyInfo('MXN', r'MX$', 'Mexican Peso'),
    CurrencyInfo('RUB', '₽', 'Russian Ruble'),
  ];

  static CurrencyInfo get current {
    for (final c in supported) {
      if (c.code == _code) return c;
    }
    return supported.first;
  }

  static void setCurrency(String code) {
    for (final c in supported) {
      if (c.code == code) {
        _code = code;
        return;
      }
    }
  }

  static String get symbol => current.symbol;

  /// `format(1250)` → `"Rs 1,250"` (default)
  /// `format(1250, compact: true)` → `"Rs 1.3k"`
  static String format(num amount, {bool compact = false}) {
    if (compact) {
      final v = amount.abs();
      final sign = amount < 0 ? '-' : '';
      if (v >= 1000000) {
        return '$symbol $sign${(v / 1000000).toStringAsFixed(1)}M';
      }
      if (v >= 1000) return '$symbol $sign${(v / 1000).toStringAsFixed(1)}k';
    }
    final rounded = amount.round();
    final sign = rounded < 0 ? '-' : '';
    final str = rounded.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buf.write(',');
      buf.write(str[i]);
    }
    return '$symbol $sign$buf';
  }
}

class CurrencyInfo {
  final String code;
  final String symbol;
  final String name;
  const CurrencyInfo(this.code, this.symbol, this.name);
}


// class CountryDialCode {
//   final String code; // e.g. '92'
//   final String label; // e.g. 'Pakistan (+92)'
//   const CountryDialCode(this.code, this.label);
// }

// const kCountryDialCodes = <CountryDialCode>[
//   CountryDialCode('92', 'Pakistan (+92)'),
//   CountryDialCode('1', 'US / Canada (+1)'),
//   CountryDialCode('44', 'United Kingdom (+44)'),
//   CountryDialCode('971', 'UAE (+971)'),
//   CountryDialCode('966', 'Saudi Arabia (+966)'),
//   CountryDialCode('91', 'India (+91)'),
//   CountryDialCode('61', 'Australia (+61)'),
//   CountryDialCode('49', 'Germany (+49)'),
// ];
