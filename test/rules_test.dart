import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rickshaw_rush/game/generator.dart';
import 'package:rickshaw_rush/game/level.dart';

final levels = [
  for (final j in jsonDecode(File('assets/levels/levels.json').readAsStringSync()) as List)
    Level.fromJson((j as Map).cast()),
];

void check(Level l, String name) {
  final used = <int>{};
  for (final c in l.carts) {
    expect(
      c.c >= 0 && c.r >= 0 && c.c + c.w <= l.cols && c.r + c.h <= l.rows,
      isTrue,
      reason: name,
    );
    for (final x in c.cells(l.cols)) {
      expect(used.add(x), isTrue, reason: '$name has overlapping carts');
    }
  }
  for (var c = 0; c < colourCount; c++) {
    final seats = l.carts.where((x) => x.colour == c).fold(0, (a, x) => a + x.kind.seats);
    expect(l.queue.where((q) => q == c).length, seats, reason: '$name seats for colour $c');
  }
  final way = Jam(l).solve(effort: 60000);
  expect(way, isNotNull, reason: '$name can be won');
  final jam = Jam(l);
  for (final i in way!) {
    expect(jam.lost, isFalse);
    jam.tap(i);
  }
  expect(jam.won, isTrue, reason: name);
}

void main() {
  test('there are 60 levels and each one can be won', () {
    expect(levels.length, levelCount);
    for (final (n, l) in levels.indexed) {
      check(l, 'level ${n + 1}');
      expect(l.rushHour, n % levelsPerArea == levelsPerArea - 1);
    }
  });

  test('60 days of daily jams can be won, and repeat exactly', () {
    for (var d = 0; d < 60; d++) {
      check(dailyLevel(DateTime(2026, 12, 29 + d)), 'day $d');
    }
    final a = dailyLevel(DateTime(2027, 1, 5)), b = dailyLevel(DateTime(2027, 1, 5));
    expect(jsonEncode(a), jsonEncode(b));
  });

  test('blocked, no room, boarding and undo snapshots', () {
    // Two red rickshaws nose to tail, both facing up.
    const l = Level(
      1,
      4,
      [Cart(Kind.rickshaw, 0, 0, 0, 0), Cart(Kind.rickshaw, 1, 0, 0, 2)],
      [1, 1, 0, 0],
    );
    final jam = Jam(l);
    expect(jam.tap(1).kind, Tap.blocked);
    expect(jam.taps, 0);
    final was = jam.clone();
    expect(jam.tap(0).boardings, isEmpty);
    final r = jam.tap(1);
    expect(r.boardings.map((b) => (b.who, b.cart, b.departs)), [
      (0, 1, false),
      (1, 1, true),
      (2, 0, false),
      (3, 0, true),
    ]);
    expect(jam.won, isTrue);
    expect(was.gone, [false, false]);
    expect(was.cartAt(0, 0), 0);
  });

  test('a full stand with the wrong colours is lost', () {
    final l = Level(
      6,
      2,
      [for (var i = 0; i < 6; i++) Cart(Kind.rickshaw, i, 0, i, 0)],
      [5, 5, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4],
    );
    final jam = Jam(l);
    for (var i = 0; i < 5; i++) {
      jam.tap(i);
    }
    expect(jam.lost, isTrue);
    expect(jam.tap(5).kind, Tap.noRoom);
    jam.spots.add(-1);
    jam.tap(5);
    expect(jam.won, isTrue);
  });

  test('a hint from any winnable position keeps it winnable', () {
    for (final n in [8, 24, 41, 59]) {
      final jam = Jam(levels[n]);
      while (!jam.won) {
        final h = jam.hint();
        expect(h, isNotNull, reason: 'level ${n + 1}');
        jam.tap(h!);
      }
    }
  });
}
