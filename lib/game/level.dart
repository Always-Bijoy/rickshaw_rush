/// The rules of the jam. Nothing in this file knows about drawing or time.
library;

/// What can be stuck in the street: cells long, cells wide, seats.
enum Kind {
  rickshaw(2, 1, 2),
  van(3, 1, 4),
  bus(4, 2, 0);

  const Kind(this.long, this.wide, this.seats);
  final int long, wide, seats;
}

/// Directions: 0 up, 1 right, 2 down, 3 left.
const dirX = [0, 1, 0, -1], dirY = [-1, 0, 1, 0];

/// Number of passenger colours the art knows.
const colourCount = 7;

/// Everyone starts with this many places at the stand.
const standSize = 5;

class Cart {
  const Cart(this.kind, this.colour, this.dir, this.c, this.r, {this.covered = false});
  final Kind kind;

  /// Index of the passenger colour. The bus has -1.
  final int colour;
  final int dir;

  /// Top left cell.
  final int c, r;

  /// Wrapped in plastic against the rain, so its colour is a surprise.
  final bool covered;

  bool get upright => dir.isEven;
  int get w => upright ? kind.wide : kind.long;
  int get h => upright ? kind.long : kind.wide;

  bool holds(int x, int y) => x >= c && x < c + w && y >= r && y < r + h;

  Iterable<int> cells(int cols) sync* {
    for (var y = r; y < r + h; y++) {
      for (var x = c; x < c + w; x++) {
        yield y * cols + x;
      }
    }
  }

  /// Cells between the front wheel and the edge of the street, nearest first.
  Iterable<int> road(int cols, int rows) sync* {
    var a = switch (dir) {
      0 => r - 1,
      1 => c + w,
      2 => r + h,
      _ => c - 1,
    };
    final end = switch (dir) {
      1 => cols,
      2 => rows,
      _ => -1,
    };
    final step = dir == 0 || dir == 3 ? -1 : 1;
    for (; a != end; a += step) {
      for (var k = 0; k < kind.wide; k++) {
        yield upright ? a * cols + c + k : (r + k) * cols + a;
      }
    }
  }

  Cart copy({int? colour, bool? covered}) =>
      Cart(kind, colour ?? this.colour, dir, c, r, covered: covered ?? this.covered);

  List<int> toJson() => [kind.index, colour, dir, c, r, covered ? 1 : 0];
  factory Cart.fromJson(List j) =>
      Cart(Kind.values[j[0]], j[1], j[2], j[3], j[4], covered: j[5] == 1);
}

class Level {
  const Level(
    this.cols,
    this.rows,
    this.carts,
    this.queue, {
    this.vips = const {},
    this.seconds = 0,
  });
  final int cols, rows;
  final List<Cart> carts;

  /// Passenger colours, front of the queue first.
  final List<int> queue;

  /// Place in the queue, and how many taps that VIP is willing to wait.
  final Map<int, int> vips;

  /// Rush hour clock. 0 means no clock.
  final int seconds;

  bool get rushHour => seconds > 0;
  bool get rain => carts.any((c) => c.covered);

  Map<String, Object> toJson() => {
    'c': cols,
    'r': rows,
    'v': [for (final c in carts) c.toJson()],
    'q': queue.join(),
    if (vips.isNotEmpty)
      'vip': [
        for (final e in vips.entries) [e.key, e.value],
      ],
    if (seconds > 0) 's': seconds,
  };

  factory Level.fromJson(Map<String, dynamic> j) => Level(
    j['c'],
    j['r'],
    [for (final c in j['v'] as List) Cart.fromJson(c)],
    [for (final q in (j['q'] as String).split('')) int.parse(q)],
    vips: {for (final v in (j['vip'] ?? const []) as List) v[0]: v[1]},
    seconds: j['s'] ?? 0,
  );
}

/// One passenger taking a seat.
typedef Boarding = ({int who, int cart, int seat, bool departs});

enum Tap { drove, busLeft, blocked, noRoom, nothing }

class TapResult {
  const TapResult(this.kind, {this.blocker = -1, this.spot = -1, this.boardings = const []});
  final Tap kind;
  final int blocker, spot;
  final List<Boarding> boardings;
}

/// A jam being played.
class Jam {
  Jam(this.level)
    : gone = List.filled(level.carts.length, false),
      sat = List.filled(level.carts.length, 0),
      spots = List.filled(standSize, -1, growable: true),
      parked = [] {
    _fill();
  }
  Jam._(
    this.level,
    this.gone,
    this.sat,
    this.spots,
    this.parked,
    this.served,
    this.taps,
    this._grid,
  );

  final Level level;

  /// Carts that have left the street.
  final List<bool> gone;

  /// Passengers on each cart.
  final List<int> sat;

  /// Cart in each place at the stand, or -1.
  final List<int> spots;

  /// Carts at the stand in the order they came.
  final List<int> parked;
  int served = 0, taps = 0;
  late List<int> _grid;

  Jam clone() =>
      Jam._(level, [...gone], [...sat], [...spots], [...parked], served, taps, [..._grid]);

  void _fill() {
    _grid = List.filled(level.cols * level.rows, -1);
    for (var i = 0; i < level.carts.length; i++) {
      for (final x in level.carts[i].cells(level.cols)) {
        _grid[x] = i;
      }
    }
  }

  bool get won => served == level.queue.length;
  bool get full => !spots.contains(-1);
  bool get lost => !won && full;

  /// The first cart in the way of [i], or -1.
  int blocker(int i) {
    for (final x in level.carts[i].road(level.cols, level.rows)) {
      if (_grid[x] >= 0) return _grid[x];
    }
    return -1;
  }

  bool free(int i) => !gone[i] && blocker(i) < 0;

  /// Whether the rain sheet still hides this cart's colour.
  bool hidden(int i) => level.carts[i].covered && !gone[i] && blocker(i) >= 0;

  int cartAt(int c, int r) =>
      c < 0 || r < 0 || c >= level.cols || r >= level.rows ? -1 : _grid[r * level.cols + c];

  TapResult tap(int i) {
    if (gone[i] || won) return const TapResult(Tap.nothing);
    final b = blocker(i);
    if (b >= 0) return TapResult(Tap.blocked, blocker: b);
    final cart = level.carts[i];
    final bus = cart.kind == Kind.bus;
    final spot = bus ? -1 : spots.indexOf(-1);
    if (!bus && spot < 0) return const TapResult(Tap.noRoom);
    gone[i] = true;
    taps++;
    for (final x in cart.cells(level.cols)) {
      _grid[x] = -1;
    }
    if (bus) return const TapResult(Tap.busLeft);
    spots[spot] = i;
    parked.add(i);
    return TapResult(Tap.drove, spot: spot, boardings: _board());
  }

  List<Boarding> _board() {
    final out = <Boarding>[];
    while (served < level.queue.length) {
      final want = level.queue[served];
      final at = parked.indexWhere((p) => level.carts[p].colour == want);
      if (at < 0) break;
      final p = parked[at], seat = sat[p]++;
      final fullNow = sat[p] == level.carts[p].kind.seats;
      out.add((who: served, cart: p, seat: seat, departs: fullNow));
      served++;
      if (fullNow) {
        parked.removeAt(at);
        spots[spots.indexOf(p)] = -1;
      }
    }
    return out;
  }

  /// Carts that can leave now, most useful first: the ones whose passengers
  /// come soonest and do not already have a seat waiting.
  List<int> choices() {
    final spare = List.filled(colourCount, 0);
    for (final p in parked) {
      spare[level.carts[p].colour] += level.carts[p].kind.seats - sat[p];
    }
    final first = List.filled(colourCount, 9999);
    for (var q = served; q < level.queue.length; q++) {
      final c = level.queue[q];
      if (spare[c] > 0) {
        spare[c]--;
      } else if (first[c] == 9999) {
        first[c] = q - served;
      }
    }
    int rank(int i) => level.carts[i].colour < 0 ? -1 : first[level.carts[i].colour];
    return [
      for (var i = 0; i < gone.length; i++)
        if (free(i)) i,
    ]..sort((a, b) => rank(a) != rank(b) ? rank(a) - rank(b) : a - b);
  }

  /// A cart that leads to a win from here. Null when no way was found.
  int? hint({int effort = 6000}) {
    final path = solve(effort: effort);
    return path == null || path.isEmpty ? null : path.first;
  }

  /// Taps that win from here, or null.
  List<int>? solve({int effort = 6000}) {
    final seen = <String>{};
    var left = effort;
    List<int>? go(Jam j) {
      if (j.won) return [];
      if (j.lost || left-- <= 0) return null;
      if (!seen.add('${j.gone.map((g) => g ? 1 : 0).join()}${j.spots}')) return null;
      for (final i in j.choices()) {
        final rest = go(j.clone()..tap(i));
        if (rest != null) return [i, ...rest];
      }
      return null;
    }

    return go(this);
  }
}
