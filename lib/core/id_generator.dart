// id_generator.dart
//
// Lightweight, dependency-free id generator.
// Uses microsecond timestamps with a tiny collision guard — if two ids are
// produced in the same microsecond (unlikely on one device), a counter suffix
// is appended so they never clash.

class IdGenerator {
  IdGenerator._();

  static int _lastMicros = 0;
  static int _counter = 0;

  static String _next(String prefix) {
    final now = DateTime.now().microsecondsSinceEpoch;
    if (now == _lastMicros) {
      _counter++;
    } else {
      _lastMicros = now;
      _counter = 0;
    }
    return _counter == 0 ? '${prefix}_$now' : '${prefix}_${now}_$_counter';
  }

  static String productId() => _next('p');
  static String orderId() => _next('o');
  static String generic([String prefix = 'x']) => _next(prefix);
}