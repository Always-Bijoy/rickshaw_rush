import 'dart:math';

import 'level.dart';
import 'rng.dart';

const areaCount = 6, levelsPerArea = 10, levelCount = areaCount * levelsPerArea;

/// What kind of level to make.
class Recipe {
  const Recipe({
    required this.cols,
    required this.rows,
    required this.carts,
    required this.colours,
    required this.load,
    required this.target,
    this.vans = 0,
    this.vips = 0,
    this.covered = 0,
    this.rushHour = false,
  });
  final int cols, rows, carts, colours;

  /// Places at the stand the planned solution uses at once.
  final int load;

  /// How often a hasty player should win, 0 to 1.
  final double target;

  /// Share of long carts, number of VIPs, share of rain sheets.
  final double vans;
  final int vips;
  final double covered;
  final bool rushHour;
}

/// The difficulty curve. [n] counts from 0.
Recipe recipeFor(int n) {
  if (n == 0) {
    return const Recipe(cols: 5, rows: 5, carts: 5, colours: 2, load: 1, target: 1);
  }
  if (n == 1) {
    return const Recipe(cols: 5, rows: 6, carts: 8, colours: 3, load: 2, target: 1);
  }
  final area = n ~/ levelsPerArea, step = n % levelsPerArea;
  final boss = step == 9;
  // Each area starts a little easier than the last one ended.
  final heat = (area * 0.15 + step * 0.026).clamp(0.0, 1.0);
  final breather = step == 5;
  return Recipe(
    cols: n < 5 ? 6 : (heat < 0.42 ? 7 : 8),
    rows: n < 5
        ? 6
        : (heat < 0.25
              ? 7
              : heat < 0.55
              ? 8
              : 9),
    carts: 60,
    colours: min(colourCount, 3 + (heat * 5.2).floor() + (n > 5 ? 1 : 0)),
    load: breather ? 2 : min(5, 2 + (heat * 4.2).floor()),
    target: breather || boss ? max(0.45, 0.95 - heat * 0.6) : max(0.12, 0.98 - heat * 1.05),
    vans: n < 4 ? 0 : 0.22 + 0.1 * (n % 3),
    vips: n < 12 ? 0 : (n % 4 == 0 ? 2 : n % 2),
    covered: n >= 20 && (n % 3 == 2 || n == 20) ? 0.3 + heat * 0.35 : 0,
    rushHour: boss,
  );
}

Recipe dailyRecipe(int seed) => Recipe(
  cols: 7 + seed % 2,
  rows: 8 + seed % 2,
  carts: 60,
  colours: 5 + seed % 3,
  load: 4,
  target: 0.35,
  vans: 0.3,
  vips: 2,
  covered: seed % 3 == 0 ? 0.4 : 0,
  rushHour: seed % 4 == 1,
);

/// The same daily jam for everyone on the same date.
Level dailyLevel(DateTime day) {
  final seed = day.year * 372 + day.month * 31 + day.day;
  return makeLevel(dailyRecipe(seed), seed * 101, tries: 6, games: 16);
}

/// Makes several jams and keeps the one closest to the wanted difficulty.
Level makeLevel(Recipe want, int seed, {int tries = 40, int games = 60}) {
  final rng = Rng(seed);
  Level? best;
  var bestMiss = 1e9;
  for (var made = 0, k = 0; made < tries && k < tries * 40; k++) {
    final level = _attempt(want, rng);
    if (level == null) continue;
    made++;
    final miss = (winRate(level, rng, games) - want.target).abs();
    if (miss < bestMiss) {
      bestMiss = miss;
      best = level;
    }
  }
  return best!;
}

/// How often a player who usually takes the obvious cart, and sometimes just
/// any cart, gets through.
double winRate(Level level, Rng rng, int games) {
  var wins = 0;
  for (var g = 0; g < games; g++) {
    final jam = Jam(level);
    while (!jam.won && !jam.lost) {
      final c = jam.choices();
      jam.tap(rng.real() < 0.72 ? c.first : rng.pick(c));
    }
    if (jam.won) wins++;
  }
  return wins / games;
}

Level? _attempt(Recipe want, Rng rng) {
  final carts = _layout(want, rng);
  if (carts == null) return null;
  // Carts were placed last one out first, so any order that respects the jam
  // clears the street. Pick one at random as the planned solution.
  final bare = Level(want.cols, want.rows, carts, const [-2]);
  final order = <int>[];
  {
    final gone = <int>{};
    final jam = Jam(bare);
    while (order.length < carts.length) {
      final open = [
        for (var i = 0; i < carts.length; i++)
          if (!gone.contains(i) &&
              carts[i].road(want.cols, want.rows).every((x) {
                final b = jam.cartAt(x % want.cols, x ~/ want.cols);
                return b < 0 || gone.contains(b);
              }))
            i,
      ];
      final pick = rng.pick(open);
      gone.add(pick);
      order.add(pick);
    }
  }

  // Colours, dealt evenly so that no colour is rare.
  final deal = <int>[];
  while (deal.length < carts.length) {
    final round = [for (var i = 0; i < want.colours; i++) i];
    rng.shuffle(round);
    deal.addAll(round);
  }
  var d = 0;
  for (final i in order) {
    if (carts[i].kind != Kind.bus) carts[i] = carts[i].copy(colour: deal[d++]);
  }

  // Walk the solution and let passengers queue for whatever is at the stand.
  final queue = <int>[], stand = <int, int>{};
  final line = [...order];
  while (line.isNotEmpty || stand.isNotEmpty) {
    while (line.isNotEmpty && (stand.length < want.load || carts[line.first].kind == Kind.bus)) {
      final i = line.removeAt(0);
      if (carts[i].kind != Kind.bus) stand[i] = carts[i].kind.seats;
    }
    if (stand.isEmpty) continue;
    final i = rng.pick(stand.keys.toList());
    for (var k = min(1 + rng.below(3), stand[i]!); k > 0; k--) {
      queue.add(carts[i].colour);
      stand[i] = stand[i]! - 1;
    }
    if (stand[i] == 0) stand.remove(i);
  }

  if (want.covered > 0) {
    final jam = Jam(Level(want.cols, want.rows, carts, queue));
    for (var i = 0; i < carts.length; i++) {
      if (carts[i].kind != Kind.bus && !jam.free(i) && rng.real() < want.covered) {
        carts[i] = carts[i].copy(covered: true);
      }
    }
  }

  // Replay with the real rules, noting when each passenger is picked up.
  final jam = Jam(Level(want.cols, want.rows, carts, queue));
  final at = <int>[];
  for (final i in order) {
    if (jam.lost) return null;
    if (jam.won) break;
    for (final _ in jam.tap(i).boardings) {
      at.add(jam.taps);
    }
  }
  if (!jam.won) return null;

  final vips = <int, int>{};
  for (var v = 0; v < want.vips; v++) {
    final part = queue.length ~/ (want.vips + 1);
    final who = part * (v + 1) - 2 + rng.below(4);
    vips[who] = at[who] + 2;
  }
  return Level(
    want.cols,
    want.rows,
    carts,
    queue,
    vips: vips,
    seconds: want.rushHour ? ((carts.length * 3.6 + 25) / 5).round() * 5 : 0,
  );
}

/// Packs the street. Every new cart has a clear road past the ones already
/// there, so taking them out in reverse always works.
List<Cart>? _layout(Recipe want, Rng rng) {
  final cols = want.cols, rows = want.rows;
  final grid = List.filled(cols * rows, false);
  final carts = <Cart>[];
  final roads = <Set<int>>[];

  bool add(Kind kind, {bool inner = false}) {
    Cart? best;
    var bestScore = -1e9;
    for (var dir = 0; dir < 4; dir++) {
      final up = dir.isEven;
      final w = up ? kind.wide : kind.long, h = up ? kind.long : kind.wide;
      for (var r = 0; r + h <= rows; r++) {
        for (var c = 0; c + w <= cols; c++) {
          final cart = Cart(kind, -1, dir, c, r);
          if (cart.cells(cols).any((x) => grid[x])) continue;
          final road = cart.road(cols, rows).toList();
          if (road.any((x) => grid[x])) continue;
          final mine = cart.cells(cols).toSet();
          final blocks = roads.where((e) => e.any(mine.contains)).length;
          final off = ((c + w / 2) - cols / 2).abs() / cols + ((r + h / 2) - rows / 2).abs() / rows;
          final score = blocks * 0.5 - off * (inner ? 5 : 3.2) + rng.real() * 1.3;
          if (score > bestScore) {
            bestScore = score;
            best = cart;
          }
        }
      }
    }
    if (best == null) return false;
    carts.add(best);
    grid.setAll(0, [
      for (var x = 0; x < grid.length; x++) grid[x] || best.holds(x % cols, x ~/ cols),
    ]);
    roads.add(best.road(cols, rows).toSet());
    return true;
  }

  final busAt = want.rushHour ? 4 + rng.below(3) : -1;
  while (carts.length < want.carts) {
    if (carts.length == busAt) {
      if (!add(Kind.bus, inner: true)) return null;
      continue;
    }
    final van = rng.real() < want.vans;
    if (!add(van ? Kind.van : Kind.rickshaw) && !add(Kind.rickshaw)) break;
  }
  if (carts.length < min(want.carts, cols * rows ~/ 3)) return null;
  return carts;
}
