import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../game/level.dart';
import '../sfx.dart';
import '../store.dart';
import '../words.dart';
import 'art.dart';
import 'kit.dart';
import 'scene.dart';

const _hop = 0.26, _comboWindow = 4.0;

/// Where everything stands on the screen.
class Geo {
  Geo(this.size, this.level, double safeTop, double safeBottom) {
    k = (size.height / 844).clamp(0.66, 1.25);
    w = min(size.width, 560 * k);
    x0 = (size.width - w) / 2;
    header = safeTop + 58;
    pathTop = header + 30 * k;
    pathEnd = pathTop + 60 * k;
    standTop = pathEnd + 32 * k;
    standEnd = standTop + 88 * k;
    lane = 30 * k;
    bar = safeBottom + 82;
    final room = size.height - bar - standEnd - 2 * lane - 4;
    cell = min(room / level.rows, (w - 2 * lane) / level.cols);
    cell = min(cell, 62 * k);
    final bw = cell * level.cols, bh = cell * level.rows;
    board = Rect.fromLTWH(
      (size.width - bw) / 2,
      standEnd + lane + max(0, (room - bh) * 0.4),
      bw,
      bh,
    );
    pitch = (w - 12) / 6;
    gap = 25.5 * k;
    perRow = ((w - 34 * k) / gap).floor();
  }
  final Size size;
  final Level level;
  late final double k, w, x0, header, pathTop, pathEnd, standTop, standEnd, lane, bar, pitch, gap;
  late double cell;
  late final int perRow;
  late final Rect board;

  double get laneTop => board.top - lane / 2;
  double get laneLow => board.bottom + lane / 2;
  double get laneLeft => board.left - lane / 2;
  double get laneRight => board.right + lane / 2;

  Offset spot(int i) => Offset(x0 + 6 + pitch * (i + 0.5), (standTop + standEnd) / 2);
  Offset cartHome(Cart c) => board.topLeft + Offset((c.c + c.w / 2) * cell, (c.r + c.h / 2) * cell);
  double standCell(Kind kind) => min(cell, kind == Kind.van ? 28.5 * k : min(38 * k, pitch / 1.2));

  /// Feet of the passenger [place] steps from the front. The line runs along
  /// the kerb and folds back once behind itself.
  Offset queue(double place) {
    final left = x0 + 24 * k, low = pathEnd - 7 * k, high = pathEnd - 36 * k;
    final last = perRow - 1.0;
    if (place <= last) return Offset(left + place * gap, low);
    if (place <= last + 1) {
      return Offset(left + last * gap + 5 * k, low + (high - low) * (place - last));
    }
    return Offset(left + (2 * last + 1 - place) * gap, high);
  }

  bool shows(double place) => place < perRow * 2 - 0.5;
}

class _Ride {
  _Ride(this.way, this.start, this.dur, this.arrive, this.standCell);
  final ui.PathMetric way;
  final double start, dur, arrive, standCell;
  ui.PathMetric? out;
  double leave = double.infinity;
}

class _Bit {
  _Bit(this.at, this.v, this.born, this.life, this.colour, this.size, this.shape);
  final Offset at, v;
  final double born, life, size;
  final Color colour;
  final int shape;
}

class _Shout {
  _Shout(this.text, this.at, this.born, this.big, this.coins);
  final String text;
  final Offset at;
  final double born;
  final bool big;
  final int coins;
}

/// Runs one level: the rules decide at once, then every ride and hop is given
/// its moment on the clock, so quick tapping never waits for an animation.
class JamPlay extends ChangeNotifier {
  JamPlay(this.level) : jam = Jam(level) {
    timeLeft = level.seconds.toDouble();
  }

  final Level level;
  Jam jam;
  Geo? geo;
  double now = 0, timeLeft = 0;
  bool paused = false;
  int combo = 0, bestCombo = 0, hinted = -1;
  bool helped = false;

  VoidCallback? onWon, onLost, onLate, onLook, onBlocked;
  void Function(String)? onSay;

  final _past = <Jam>[];
  final _rides = <int, _Ride>{};
  final _boardAt = <int, double>{};
  final _seatOf = <int, (int, int)>{};
  final _events = <(double, VoidCallback)>[];

  /// The win or loss about to be announced. Help bought in time calls it off.
  (double, VoidCallback)? _ending;

  /// When each full rickshaw left and the combo it made, oldest first.
  final _fulls = <int, (double, int)>{};

  /// [onLook] is held back while the screen is being built.
  bool _building = false, _lookDue = false;
  final _shake = <int, (double, double)>{};
  final _bits = <_Bit>[];
  final _shouts = <_Shout>[];
  final _cartPay = <int, int>{}, _vipPay = <int, int>{};
  double _boardClock = 0, _lastFull = -99, _standFlash = -9, _shownAt = 0;
  final _spotFree = List.filled(standSize + 1, 0.0);
  final _rand = Random(7);

  int get earned =>
      _cartPay.values.fold(0, (a, b) => a + b) + _vipPay.values.fold(0, (a, b) => a + b);
  bool get canUndo => _past.isNotEmpty && !jam.won;
  bool get extraSpot => jam.spots.length > standSize;
  bool get quiet => _events.isEmpty && _ending == null;

  /// Seconds left in which the next full rickshaw still builds the combo.
  double get comboLeft => combo < 1 ? 0 : (_comboWindow - (now - _lastFull)).clamp(0, _comboWindow);

  void _look() {
    if (_building) {
      _lookDue = true;
    } else {
      onLook?.call();
    }
  }

  void tick(double dt) {
    if (_lookDue) {
      _lookDue = false;
      onLook?.call();
    }
    if (paused) return;
    now += dt;
    if (level.rushHour && jam.taps > 0 && !jam.won && !jam.lost && timeLeft > 0) {
      final was = timeLeft.ceil();
      timeLeft -= dt;
      if (timeLeft.ceil() != was) {
        if (was <= 11) Sfx.play('tick');
        onLook?.call();
      }
      if (timeLeft <= 0) {
        timeLeft = 0;
        paused = true;
        onLate?.call();
      }
    }
    _run(now);
    final ending = _ending;
    if (ending != null && now >= ending.$1) {
      _ending = null;
      ending.$2();
    }
    _bits.removeWhere((b) => now - b.born > b.life);
    _shouts.removeWhere((s) => now - s.born > 1.3);
    notifyListeners();
  }

  void _run(double until) {
    while (_events.isNotEmpty) {
      var first = 0;
      for (var i = 1; i < _events.length; i++) {
        if (_events[i].$1 < _events[first].$1) first = i;
      }
      if (_events[first].$1 > until) return;
      _events.removeAt(first).$2();
    }
  }

  /// The cart under [p]. A tap that lands on empty road picks the closest one.
  int cartAt(Offset p) {
    final g = geo!;
    final q = (p - g.board.topLeft) / g.cell;
    final hit = jam.cartAt(q.dx.floor(), q.dy.floor());
    if (hit >= 0) return hit;
    var best = -1, near = 0.55;
    for (var i = 0; i < level.carts.length; i++) {
      if (jam.gone[i]) continue;
      final c = level.carts[i];
      final dx = max(0.0, max(c.c - q.dx, q.dx - c.c - c.w)),
          dy = max(0.0, max(c.r - q.dy, q.dy - c.r - c.h));
      final d = sqrt(dx * dx + dy * dy);
      if (d < near) {
        near = d;
        best = i;
      }
    }
    return best;
  }

  void tap(int i) {
    if (paused || i < 0 || geo == null) return;
    final before = jam.clone();
    final res = jam.tap(i);
    switch (res.kind) {
      case Tap.nothing:
        return;
      case Tap.blocked:
        final c = level.carts[i];
        var room = 0;
        for (final x in c.road(level.cols, level.rows)) {
          if (jam.cartAt(x % level.cols, x ~/ level.cols) >= 0) break;
          room++;
        }
        _shake[i] = (now, room / c.kind.wide + 0.1);
        _shake[res.blocker] = (now + 0.1, -0.06);
        Sfx.play('horn');
        Sfx.heavy();
        onBlocked?.call();
      case Tap.noRoom:
        if (jam.lost) return;
        _standFlash = now;
        Sfx.play('horn');
        onSay?.call(Words.noRoom);
      case Tap.busLeft:
        _past.add(before);
        hinted = -1;
        _driveBus(i);
        Sfx.play('bus');
        Sfx.heavy();
      case Tap.drove:
        _past.add(before);
        hinted = -1;
        _drive(i, res);
        Sfx.play('go');
        Sfx.light();
    }
    if (res.kind == Tap.drove || res.kind == Tap.busLeft) {
      if (jam.won) {
        _ending = (_boardClock + 1.2, _win);
      } else if (jam.lost) {
        final end = _rides.values.fold(_boardClock, (a, r) => max(a, r.arrive));
        _ending = (
          end + 0.7,
          () {
            paused = true;
            onLost?.call();
          },
        );
      }
    }
    onLook?.call();
  }

  void _win() {
    final g = geo!;
    for (var i = 0; i < 90; i++) {
      final a = -pi / 2 + (_rand.nextDouble() - 0.5) * 2.2, v = 260 + _rand.nextDouble() * 520;
      _bits.add(
        _Bit(
          Offset(g.size.width * (i.isEven ? 0.1 : 0.9), g.size.height * 0.75),
          Offset(cos(a) * v * 0.7, sin(a) * v),
          now + _rand.nextDouble() * 0.25,
          2.6,
          [magenta, gold, sky, leaf, cream][i % 5],
          5 + _rand.nextDouble() * 5,
          i % 3,
        ),
      );
    }
    onWon?.call();
  }

  static Path _rounded(List<Offset> pts, double r) {
    final p = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length - 1; i++) {
      final a = pts[i - 1], b = pts[i], c = pts[i + 1];
      final la = (a - b).distance, lc = (c - b).distance;
      if (la < 0.5 || lc < 0.5) continue;
      final q = min(r, min(la, lc) / 2);
      final p1 = b + (a - b) / la * q, p2 = b + (c - b) / lc * q;
      p.lineTo(p1.dx, p1.dy);
      p.quadraticBezierTo(b.dx, b.dy, p2.dx, p2.dy);
    }
    p.lineTo(pts.last.dx, pts.last.dy);
    return p;
  }

  void _drive(int i, TapResult res) {
    final g = geo!, c = level.carts[i], home = g.cartHome(c), at = g.spot(res.spot);
    final pts = [home];
    switch (c.dir) {
      case 0:
        pts.add(Offset(home.dx, g.laneTop));
      case 1:
        pts.addAll([Offset(g.laneRight, home.dy), Offset(g.laneRight, g.laneTop)]);
      case 3:
        pts.addAll([Offset(g.laneLeft, home.dy), Offset(g.laneLeft, g.laneTop)]);
      default:
        final left = (home.dx - g.laneLeft) + (at.dx - g.laneLeft).abs();
        final right = (g.laneRight - home.dx) + (at.dx - g.laneRight).abs();
        final side = left < right ? g.laneLeft : g.laneRight;
        pts.addAll([Offset(home.dx, g.laneLow), Offset(side, g.laneLow), Offset(side, g.laneTop)]);
    }
    pts.addAll([Offset(at.dx, g.laneTop), at]);
    final way = _rounded(pts, 20 * g.k).computeMetrics().first;
    final travel = 0.34 + way.length / (1150 * g.k);
    final arrive = max(now + travel, _spotFree[res.spot]);
    final ride = _rides[i] = _Ride(way, now, arrive - now, arrive, g.standCell(c.kind));
    _shake.remove(i);

    for (final b in res.boardings) {
      final t = max(max(_boardClock + 0.11, now), _rides[b.cart]!.arrive + 0.03);
      _boardClock = t;
      _boardAt[b.who] = t;
      _seatOf[b.who] = (b.cart, b.seat);
      _events.add((t, () => Sfx.play('sit')));
      final patience = level.vips[b.who];
      if (patience != null && jam.taps <= patience) {
        _events.add((
          t + _hop,
          () {
            _vipPay[b.who] = 15;
            _shouts.add(_Shout('VIP', _cartPose(b.cart).$1, now, false, 15));
            Sfx.play('coin');
          },
        ));
      }
      if (b.departs) {
        final r = _rides[b.cart]!, leave = t + _hop + 0.12;
        r.leave = leave;
        r.out = _wayOut(b.cart);
        _spotFree[jamSpotOf(b.cart, res, i)] = leave + 0.3;
        _events.add((leave, () => _departed(b.cart, leave)));
      }
    }
    _spotOf[i] = res.spot;
    // Kept for undo and for drawing a resting cart.
    if (ride.leave.isFinite) _spotFree[res.spot] = ride.leave + 0.3;
  }

  final _spotOf = <int, int>{};
  int jamSpotOf(int cart, TapResult res, int tapped) => cart == tapped ? res.spot : _spotOf[cart]!;

  ui.PathMetric _wayOut(int cart) {
    final g = geo!, a = _rides[cart]!.way;
    final from = a.getTangentForOffset(a.length)!.position;
    final y = g.pathEnd + 17 * g.k;
    return _rounded([
      from,
      Offset(from.dx, y),
      Offset(g.size.width + 90, y),
    ], 24 * g.k).computeMetrics().first;
  }

  void _driveBus(int i) {
    final g = geo!, c = level.carts[i], home = g.cartHome(c), far = g.size.width + g.cell * 4;
    final pts = [home];
    switch (c.dir) {
      case 0:
        pts.addAll([Offset(home.dx, g.laneTop), Offset(far, g.laneTop)]);
      case 1:
        pts.add(Offset(far, home.dy));
      case 3:
        pts.add(Offset(-g.cell * 4, home.dy));
      default:
        pts.addAll([Offset(home.dx, g.laneLow), Offset(far, g.laneLow)]);
    }
    final way = _rounded(pts, 30 * g.k).computeMetrics().first;
    final dur = 0.7 + way.length / (620 * g.k);
    _rides[i] = _Ride(way, now, dur, now + dur, g.cell);
  }

  void _departed(int cart, double at) {
    combo = at - _lastFull <= _comboWindow ? combo + 1 : 1;
    _lastFull = at;
    bestCombo = max(bestCombo, combo);
    _fulls[cart] = (at, combo);
    final int pay = 2 * min<int>(combo, 5);
    _cartPay[cart] = pay;
    final from = _cartPose(cart).$1;
    _shouts.add(
      _Shout(combo > 1 ? '${Words.cheer(combo)} ×${num_(combo)}' : '', from, now, combo > 1, pay),
    );
    Sfx.play('full${min(combo - 1, 7)}');
    if (combo > 1) Sfx.light();
    for (var i = 0; i < 8 + min(combo, 5) * 3; i++) {
      final a = _rand.nextDouble() * 2 * pi, v = 60 + _rand.nextDouble() * 150;
      _bits.add(
        _Bit(
          from,
          Offset(cos(a) * v, sin(a) * v - 60),
          now,
          0.7,
          [gold, cream, cartColours[level.carts[cart].colour]][i % 3],
          4 + _rand.nextDouble() * 4,
          i % 3,
        ),
      );
    }
    _look();
  }

  void undo() {
    if (_past.isEmpty) return;
    helped = true;
    paused = false;
    _ending = null;
    _run(double.infinity);
    jam = _past.removeLast();
    _settle();
    onLook?.call();
  }

  /// Puts everything on screen where the rules say it is.
  void _settle() {
    final g = geo!;
    _events.clear();
    _rides.clear();
    _boardAt.clear();
    _seatOf.clear();
    _shake.clear();
    _spotOf.clear();
    paused = false;
    hinted = -1;
    _spotFree.fillRange(0, _spotFree.length, now);
    _boardClock = now;
    _shownAt = now;
    for (var s = 0; s < jam.spots.length; s++) {
      final i = jam.spots[s];
      if (i < 0) continue;
      final at = g.spot(s);
      final way =
          (Path()
                ..moveTo(at.dx, at.dy + 1)
                ..lineTo(at.dx, at.dy))
              .computeMetrics()
              .first;
      _rides[i] = _Ride(way, now - 1, 0.5, now - 0.5, g.standCell(level.carts[i].kind));
      _spotOf[i] = s;
    }
    // Riders already seated, dealt back in the order they boarded.
    final left = {for (final p in jam.parked) p: jam.sat[p]};
    for (final p in jam.parked) {
      for (var seat = 0; seat < left[p]!; seat++) {
        _seated[p] = left[p]!;
      }
    }
    _seated.removeWhere((c, _) => !jam.parked.contains(c) || jam.sat[c] == 0);
    _cartPay.removeWhere((c, _) => !jam.gone[c] || jam.parked.contains(c));
    _vipPay.removeWhere((w, _) => w >= jam.served);
    // A departure that was taken back no longer counts for the combo.
    _fulls.removeWhere((c, _) => !_cartPay.containsKey(c));
    final last = _fulls.values.lastOrNull;
    _lastFull = last?.$1 ?? -99;
    combo = last?.$2 ?? 0;
    bestCombo = _fulls.values.fold(0, (a, f) => max(a, f.$2));
    _firstShown = jam.served;
  }

  /// Riders on carts that were put back by [_settle].
  final _seated = <int, int>{};
  int _firstShown = 0;

  void relayout(Geo g) {
    final first = geo == null;
    geo = g;
    if (!first) {
      _building = true;
      _run(double.infinity);
      if (!jam.won) _settle();
      _building = false;
    }
  }

  void addSpot() {
    helped = true;
    paused = false;
    _ending = null;
    jam.spots.add(-1);
    for (final p in _past) {
      p.spots.add(-1);
    }
    onLook?.call();
  }

  void addTime() {
    helped = true;
    paused = false;
    timeLeft += 30;
    onLook?.call();
  }

  /// Marks a good next cart. False when no way through was found.
  bool showHint() {
    final h = jam.hint();
    if (h == null) return false;
    helped = true;
    hinted = h;
    return true;
  }

  // ---- drawing ----

  /// Middle, turn and cell size of a cart right now.
  (Offset, double, double) _cartPose(int i) {
    final g = geo!, c = level.carts[i], r = _rides[i];
    if (r == null) {
      var at = g.cartHome(c);
      final s = _shake[i];
      if (s != null) {
        final t = (now - s.$1) / (s.$2 > 0 ? 0.3 : 0.24);
        if (t >= 0 && t < 1) {
          final push = s.$2 > 0 ? s.$2 * sin(pow(t, 0.7) * pi) : s.$2 * sin(t * pi * 4) * (1 - t);
          at += Offset(dirX[c.dir].toDouble(), dirY[c.dir].toDouble()) * push * g.cell;
        }
      }
      return (at, c.dir * pi / 2, g.cell);
    }
    if (now >= r.leave && r.out != null) {
      final t = ((now - r.leave) / 0.85).clamp(0.0, 1.0);
      final tan = r.out!.getTangentForOffset(r.out!.length * Curves.easeIn.transform(t))!;
      return (tan.position, _turn(tan), r.standCell);
    }
    final t = ((now - r.start) / r.dur).clamp(0.0, 1.0);
    final f = const Cubic(0.4, 0.05, 0.6, 1).transform(t);
    final tan = r.way.getTangentForOffset(r.way.length * f)!;
    final shrink = ((f - 0.55) / 0.4).clamp(0.0, 1.0);
    return (tan.position, _turn(tan), g.cell + (r.standCell - g.cell) * shrink);
  }

  static double _turn(ui.Tangent t) => atan2(t.vector.dy, t.vector.dx) + pi / 2;

  bool _left(int i) {
    final r = _rides[i];
    if (r == null) return jam.gone[i];
    return level.carts[i].kind == Kind.bus ? now > r.arrive : now > r.leave + 0.85;
  }

  void _paintCart(Canvas c, int i, {bool lit = false}) {
    final (at, turn, cell) = _cartPose(i);
    final cart = level.carts[i], s = Store.it;
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(turn);
    c.scale(cell / 100 * 0.97);
    if (lit) {
      final pulse = 0.5 + 0.5 * sin(now * 7), h = cart.kind.long * 50.0, w = cart.kind.wide * 50.0;
      c.drawRRect(
        box(-w - 4, -h - 4, 2 * w + 8, 2 * h + 8, 30),
        line(Color.lerp(gold, const Color(0xFFFFFFFF), pulse)!, 12 + pulse * 6),
      );
    }
    if (_rides[i] == null && jam.hidden(i)) {
      c.drawPicture(CartArt.sheet(cart.kind));
    } else {
      c.drawPicture(
        cart.kind == Kind.bus
            ? CartArt.of(Kind.bus, 0)
            : CartArt.of(
                cart.kind,
                cart.colour,
                hood: s.wearing[Part.hood]!,
                trim: s.wearing[Part.trim]!,
                symbols: s.symbols,
              ),
      );
      final seats = seatsOf(cart.kind);
      for (var n = 0; n < (_seated[i] ?? 0); n++) {
        c.save();
        c.translate(seats[n].dx, seats[n].dy);
        riderAbove(c, cart.colour, i + n);
        c.restore();
      }
      _seatOf.forEach((who, seat) {
        if (seat.$1 != i || now < _boardAt[who]! + _hop) return;
        c.save();
        c.translate(seats[seat.$2].dx, seats[seat.$2].dy);
        riderAbove(c, cart.colour, who);
        c.restore();
      });
    }
    c.restore();
  }

  void paint(Canvas c) {
    final g = geo!;
    // The street, back to front.
    if (now - _standFlash < 0.5) {
      final a = (1 - (now - _standFlash) / 0.5) * 0.6;
      c.drawRect(
        Rect.fromLTRB(g.x0, g.standTop, g.x0 + g.w, g.standEnd),
        fill(const Color(0xFFFF2A3C).withValues(alpha: a)),
      );
    }
    if (level.rain) _puddles(c, g);
    final moving = <int>[];
    for (var i = 0; i < level.carts.length; i++) {
      if (_left(i)) continue;
      final r = _rides[i];
      if (r != null && (now < r.arrive || now > r.leave)) {
        moving.add(i);
      } else {
        _paintCart(c, i, lit: i == hinted);
      }
    }
    if (hinted >= 0) _paintCart(c, hinted, lit: true);
    _paintQueue(c, g);
    for (final i in moving) {
      _paintCart(c, i);
    }
    _paintHops(c, g);
    if (level.rain) _rain(c, g);
    _paintBits(c);
    _paintShouts(c, g);
  }

  void _paintQueue(Canvas c, Geo g) {
    var boarded = _firstShown.toDouble();
    for (final t in _boardAt.values) {
      if (now >= t) boarded += Curves.easeOut.transform(min(1, (now - t) / 0.13));
    }
    final waiting = <(double, int)>[];
    for (var who = _firstShown; who < level.queue.length; who++) {
      final t = _boardAt[who];
      if (t != null && now >= t) continue;
      final place = max(0.0, who - boarded);
      if (!g.shows(place)) break;
      waiting.add((place, who));
    }
    // The far row first, so the near row stands in front of it.
    for (final (place, who) in waiting.reversed) {
      final at = g.queue(place);
      final fade = g.shows(place + 1) ? 1.0 : 0.5;
      c.save();
      c.translate(at.dx, at.dy);
      c.scale(0.36 * g.k * (place < 0.5 ? 1.1 : 1) * fade.clamp(0.8, 1));
      final wait = level.vips[who], left = wait == null ? 0 : wait - jam.taps;
      final front = place < 0.5;
      person(
        c,
        level.queue[who],
        who,
        symbols: Store.it.symbols,
        bob: front ? sin((now - _shownAt) * 9).abs() * 6 : max(0, sin(now * 2.2 + who * 1.7)) * 1.6,
        vip: wait != null,
      );
      if (left > 0) umbrella(c, num_(left));
      c.restore();
    }
  }

  void _paintHops(Canvas c, Geo g) {
    _boardAt.forEach((who, t) {
      final p = (now - t) / _hop;
      if (p < 0 || p >= 1) return;
      final (cart, seat) = _seatOf[who]!;
      final (at, turn, cell) = _cartPose(cart);
      final o = seatsOf(level.carts[cart].kind)[seat] * (cell / 100);
      final to =
          at + Offset(o.dx * cos(turn) - o.dy * sin(turn), o.dx * sin(turn) + o.dy * cos(turn));
      final from = g.queue(0);
      final q = Offset.lerp(from, to, p)! - Offset(0, sin(p * pi) * 26 * g.k);
      c.save();
      c.translate(q.dx, q.dy);
      c.scale(0.36 * g.k * (1 - p * 0.45));
      person(c, level.queue[who], who, vip: level.vips.containsKey(who));
      c.restore();
    });
  }

  void _puddles(Canvas c, Geo g) {
    final r = Random(5);
    for (var i = 0; i < 9; i++) {
      final at = Offset(
        g.x0 + r.nextDouble() * g.w,
        g.standEnd + r.nextDouble() * (g.laneLow - g.standEnd),
      );
      final w = 30 + r.nextDouble() * 34;
      c.drawOval(
        Rect.fromCenter(center: at, width: w, height: w * 0.45),
        fill(const Color(0x3BBFE8FF)),
      );
      final t = (now * 1.3 + i * 0.37) % 1;
      c.drawOval(
        Rect.fromCenter(center: at, width: w * 0.8 * t, height: w * 0.34 * t),
        line(Color.fromRGBO(225, 245, 255, 0.55 * (1 - t)), 1.6),
      );
    }
  }

  void _rain(Canvas c, Geo g) {
    c.drawRect(Offset.zero & g.size, fill(const Color(0x1F16265C)));
    final p = line(const Color(0x66E2F3FF), 1.5);
    for (var i = 0; i < 70; i++) {
      final v = 640 + (i * 37) % 260, h = g.size.height + 60;
      final y = (now * v + i * 149) % h - 40, x = (i * 73.0 - y * 0.18) % (g.size.width + 40) - 10;
      c.drawLine(Offset(x, y), Offset(x - 3.4, y + 19), p);
    }
  }

  void _paintBits(Canvas c) {
    for (final b in _bits) {
      final t = now - b.born;
      if (t < 0) continue;
      final at = b.at + b.v * t + Offset(0, 330 * t * t);
      final col = b.colour.withValues(alpha: (1 - t / b.life).clamp(0, 1));
      c.save();
      c.translate(at.dx, at.dy);
      c.rotate(t * 6 + b.size);
      switch (b.shape) {
        case 0:
          c.drawPath(star(Offset.zero, b.size), fill(col));
        case 1:
          c.drawCircle(Offset.zero, b.size * 0.55, fill(col));
        default:
          c.drawRect(
            Rect.fromCenter(center: Offset.zero, width: b.size, height: b.size * 1.6),
            fill(col),
          );
      }
      c.restore();
    }
  }

  void _paintShouts(Canvas c, Geo g) {
    for (final s in _shouts) {
      final t = (now - s.born) / 1.3, a = (t < 0.7 ? 1.0 : (1 - t) / 0.3).clamp(0.0, 1.0);
      final at = s.at + Offset(0, 34 * g.k - 40 * t);
      final grow = Curves.easeOutBack.transform(min(1, t * 6));
      if (a <= 0) continue;
      c.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, a));
      if (s.text.isNotEmpty) {
        _sign(
          c,
          s.text,
          Offset(at.dx.clamp(g.x0 + 74, g.x0 + g.w - 74), at.dy + 24 * g.k),
          (s.big ? 27 : 20) * g.k * grow,
          s.big ? gold : cream,
        );
      }
      coin(c, at + Offset(-15 * g.k, 0), 9 * g.k);
      _sign(c, '+${num_(s.coins)}', at + Offset(9 * g.k, 0), 19 * g.k, cream);
      c.restore();
    }
  }

  static void _sign(Canvas c, String text, Offset at, double size, Color colour) {
    for (final p in [line(ink, size * 0.28), fill(colour)]) {
      final t = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: 'Baloo',
            fontSize: size,
            height: 1,
            foreground: p,
            fontVariations: const [FontVariation('wght', 800)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      t.paint(c, at - Offset(t.width / 2, t.height / 2));
    }
  }
}

class JamView extends StatefulWidget {
  const JamView(this.play, this.area, {super.key, required this.onBuySpot});
  final JamPlay play;
  final int area;
  final VoidCallback onBuySpot;
  @override
  State<JamView> createState() => JamViewState();
}

class JamViewState extends State<JamView> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((t) {
    final dt = (t - _was).inMicroseconds / 1e6;
    _was = t;
    // After a pause in frames, carry on instead of jumping ahead.
    widget.play.tick(min(dt, 0.1));
  });
  Duration _was = Duration.zero;
  Size? _size;

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _down(TapDownDetails d) {
    final g = widget.play.geo!;
    final p = d.localPosition;
    if (p.dy > g.standTop && p.dy < g.standEnd) {
      if (!widget.play.extraSpot && (p - g.spot(standSize)).dx.abs() < g.pitch / 2)
        widget.onBuySpot();
      return;
    }
    widget.play.tap(widget.play.cartAt(p));
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final size = box.biggest, pad = MediaQuery.paddingOf(context);
      if (_size != size || widget.play.geo == null) {
        _size = size;
        widget.play.relayout(Geo(size, widget.play.level, pad.top, pad.bottom));
      }
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _down,
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(
                painter: _StreetPainter(widget.play.geo!, widget.area, widget.play.extraSpot),
              ),
            ),
            RepaintBoundary(child: CustomPaint(painter: _PlayPainter(widget.play))),
          ],
        ),
      );
    },
  );
}

class _PlayPainter extends CustomPainter {
  _PlayPainter(this.play) : super(repaint: play);
  final JamPlay play;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    play.paint(canvas);
  }

  @override
  bool shouldRepaint(_PlayPainter old) => old.play != play;
}

/// Everything that does not move.
class _StreetPainter extends CustomPainter {
  const _StreetPainter(this.g, this.area, this.extra);
  final Geo g;
  final int area;
  final bool extra;

  @override
  void paint(Canvas c, Size size) {
    final a = Area.all[area], k = g.k;
    c.save();
    c.clipRect(Offset.zero & size);
    paintSkyline(c, Size(size.width, g.pathTop), area);
    // Footpath.
    c.drawRect(Rect.fromLTRB(0, g.pathTop, size.width, g.pathEnd), fill(a.path));
    final tile = line(darker(a.path, 0.12), 1.4);
    for (var y = g.pathTop + 20 * k; y < g.pathEnd; y += 20 * k) {
      c.drawLine(Offset(0, y), Offset(size.width, y), tile);
    }
    for (var x = g.x0 % (34 * k); x < size.width; x += 34 * k) {
      c.drawLine(Offset(x, g.pathTop), Offset(x - 9 * k, g.pathEnd), tile);
    }
    // Kerb, striped as the city paints it.
    c.drawRect(Rect.fromLTRB(0, g.pathEnd, size.width, g.pathEnd + 7 * k), fill(cream));
    for (var x = g.x0 % (32 * k) - 32 * k; x < size.width; x += 32 * k) {
      c.drawRect(Rect.fromLTWH(x, g.pathEnd, 16 * k, 7 * k), fill(const Color(0xFFE0263C)));
    }
    // Road.
    c.drawRect(Rect.fromLTRB(0, g.pathEnd + 7 * k, size.width, size.height), fill(a.road));
    c.drawRect(
      Rect.fromLTRB(0, g.pathEnd + 7 * k, size.width, g.pathEnd + 11 * k),
      fill(const Color(0x33100020)),
    );
    // Stand.
    for (var i = 0; i < standSize + 1; i++) {
      final m = g.spot(i), locked = i == standSize && !extra;
      final r = RRect.fromRectAndRadius(
        Rect.fromCenter(center: m, width: g.pitch - 6, height: g.standEnd - g.standTop),
        Radius.circular(10 * k),
      );
      c.drawRRect(r, fill(locked ? darker(a.road, 0.3) : lighter(a.road, 0.13)));
      if (!locked) {
        c.drawRRect(r, line(a.paint, 2.4));
        continue;
      }
      final dash = Path()..addRRect(r);
      for (final e in dash.computeMetrics()) {
        for (var d = 0.0; d < e.length; d += 11) {
          c.drawPath(e.extractPath(d, d + 6), line(gold, 2.2));
        }
      }
      final up = m - Offset(0, 11 * k);
      c.drawLine(up - Offset(11 * k, 0), up + Offset(11 * k, 0), line(gold, 5 * k));
      c.drawLine(up - Offset(0, 11 * k), up + Offset(0, 11 * k), line(gold, 5 * k));
      coin(c, m + Offset(-12 * k, 23 * k), 8 * k);
      final t = TextPainter(
        text: TextSpan(text: num_(spotPrice), style: type(16 * k, cream, height: 1)),
        textDirection: TextDirection.ltr,
      )..layout();
      t.paint(c, m + Offset(0, 23 * k - t.height / 2));
    }
    // Lane marks around the jam.
    final ring = RRect.fromRectAndRadius(
      g.board.inflate(g.lane / 2),
      Radius.circular(g.lane * 0.6),
    );
    for (final e in (Path()..addRRect(ring)).computeMetrics()) {
      for (var d = 0.0; d < e.length; d += 26 * k) {
        c.drawPath(e.extractPath(d, d + 11 * k), line(a.paint.withValues(alpha: 0.4), 2.2));
      }
    }
    final b = RRect.fromRectAndRadius(g.board.inflate(3), const Radius.circular(10));
    c.drawRRect(b, fill(a.jam));
    final r = Random(area * 31 + g.level.carts.length);
    c.save();
    c.clipRRect(b);
    for (var i = 0; i < 90; i++) {
      final o =
          g.board.topLeft + Offset(r.nextDouble() * g.board.width, r.nextDouble() * g.board.height);
      c.drawCircle(
        o,
        0.8 + r.nextDouble() * 1.5,
        fill(i.isEven ? darker(a.jam, 0.18) : lighter(a.jam, 0.14)),
      );
    }
    final hole =
        g.board.topLeft +
        Offset(g.board.width * (0.25 + 0.5 * r.nextDouble()), g.board.height * 0.5);
    c.drawCircle(hole, g.cell * 0.34, fill(darker(a.jam, 0.3)));
    c.drawCircle(hole, g.cell * 0.26, line(lighter(a.jam, 0.08), 2.5));
    c.restore();
    c.restore();
  }

  @override
  bool shouldRepaint(_StreetPainter old) => old.g != g || old.area != area || old.extra != extra;
}
