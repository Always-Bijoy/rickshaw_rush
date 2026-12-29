/// Small seeded random generator. It gives the same numbers on phones and on
/// the web, so a daily puzzle is identical for everyone.
class Rng {
  Rng(int seed) : _s = (seed.abs() % 2147483646) + 1 {
    for (var i = 0; i < 4; i++) {
      _next();
    }
  }
  int _s;

  int _next() => _s = _s * 48271 % 2147483647;

  double real() => _next() / 2147483647;
  int below(int n) => (real() * n).floor();
  T pick<T>(List<T> items) => items[below(items.length)];

  void shuffle<T>(List<T> items) {
    for (var i = items.length - 1; i > 0; i--) {
      final j = below(i + 1);
      final t = items[i];
      items[i] = items[j];
      items[j] = t;
    }
  }
}
