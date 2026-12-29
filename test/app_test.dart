import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rickshaw_rush/game/level.dart';
import 'package:rickshaw_rush/main.dart';
import 'package:rickshaw_rush/sfx.dart';
import 'package:rickshaw_rush/store.dart';
import 'package:rickshaw_rush/ui/city.dart';
import 'package:rickshaw_rush/ui/game.dart';
import 'package:rickshaw_rush/ui/garage.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _root = GlobalKey();

Future<void> shot(WidgetTester t, String name) async {
  final box = _root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await box.toImage(pixelRatio: 2);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    File('build/shots/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}

Future<void> settle(WidgetTester t, [int tenths = 10]) async {
  for (var i = 0; i < tenths * 2; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> open(
  WidgetTester t, {
  int solved = 0,
  bool bangla = false,
  int coins = 500,
  Map<String, Object> more = const {},
  Widget? page,
  Size size = const Size(390, 844),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({
    'stars': '{${[for (var i = 0; i < solved; i++) '"$i":${1 + i % 3}'].join(',')}}',
    'coins': coins,
    'bangla': bangla,
    ...more,
  });
  await t.runAsync(Store.it.load);
  await t.pumpWidget(
    RepaintBoundary(
      key: _root,
      child: page == null
          ? const RickshawApp()
          : MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: ThemeData(fontFamily: 'Baloo'),
              home: page,
            ),
    ),
  );
  await settle(t, 6);
}

/// Waits for the last rickshaw to drive off.
Future<void> finale(WidgetTester t) async {
  for (var k = 0; k < 60 && find.bySemanticsLabel('Jam cleared!').evaluate().isEmpty; k++) {
    await settle(t, 5);
  }
  expect(find.bySemanticsLabel('Jam cleared!'), findsOneWidget);
  await settle(t, 8);
}

GameScreenState game(WidgetTester t) => t.state(find.byType(GameScreen));

Future<void> tapCart(WidgetTester t, int i) async {
  final p = game(t).play;
  await t.tapAt(p.geo!.cartHome(p.level.carts[i]));
  await t.pump(const Duration(milliseconds: 16));
}

Future<void> solveAll(WidgetTester t, {int stopAt = 999, int gap = 6}) async {
  final p = game(t).play;
  for (var k = 0; k < stopAt && !p.jam.won; k++) {
    final before = p.jam.taps;
    await tapCart(t, p.jam.hint()!);
    expect(p.jam.taps, before + 1);
    await settle(t, gap);
  }
}

/// Always takes the least useful cart until stuck.
Future<void> loseIt(WidgetTester t) async {
  final p = game(t).play;
  while (!p.jam.lost && !p.jam.won) {
    await tapCart(t, p.jam.choices().last);
    await settle(t, 3);
  }
  expect(p.jam.lost, isTrue);
  await settle(t, 40);
}

void main() {
  Sfx.enabled = false;

  setUpAll(() async {
    for (final (name, file) in [('Baloo', 'BalooDa2'), ('Galada', 'Galada')]) {
      await (FontLoader(name)..addFont(
            Future.value(File('assets/fonts/$file.ttf').readAsBytesSync().buffer.asByteData()),
          ))
          .load();
    }
    final icons = File(
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (icons.existsSync()) {
      await (FontLoader(
        'MaterialIcons',
      )..addFont(Future.value(icons.readAsBytesSync().buffer.asByteData()))).load();
    }
  });

  testWidgets('home, first level, win, next level', (t) async {
    await open(t, coins: 120);
    await shot(t, '01_home');
    await t.tap(find.text('Play'));
    await settle(t, 6);
    await shot(t, '02_level1');
    await tapCart(t, game(t).play.jam.hint()!);
    await t.pump(const Duration(milliseconds: 350));
    await shot(t, '03_driving');
    await settle(t, 9);
    await shot(t, '04_boarding');
    await solveAll(t);
    await finale(t);
    expect(find.text('Next level'), findsOneWidget);
    expect(Store.it.stars[0], 3);
    expect(Store.it.coins, greaterThan(140));
    await shot(t, '05_won');
    await t.tap(find.text('Next level'));
    await settle(t, 6);
    expect(game(t).n, 1);
    expect(game(t).play.jam.taps, 0);
  });

  testWidgets('blocked cart bumps, then stuck, then undo and extra spot', (t) async {
    await open(t, page: const GameScreen(start: 28), solved: 28);
    final p = game(t).play;
    final stuck = [for (var i = 0; i < p.level.carts.length; i++) i]
        .firstWhere((i) => !p.jam.free(i));
    await tapCart(t, stuck);
    await t.pump(const Duration(milliseconds: 120));
    expect(p.jam.taps, 0);
    await loseIt(t);
    await shot(t, '06_lost');
    final coins = Store.it.coins, taps = p.jam.taps;
    await t.tap(find.text('Undo the last move'));
    await settle(t, 4);
    expect(p.jam.taps, taps - 1);
    expect(Store.it.coins, coins - undoPrice);
    expect(p.jam.lost, isFalse);
    await shot(t, '07_undone');
    await loseIt(t);
    await t.tap(find.text('Open an extra spot'));
    await settle(t, 4);
    expect(p.jam.spots.length, 6);
    expect(p.jam.lost, isFalse);
    await shot(t, '08_extra');
  });

  testWidgets('rush hour runs out, and more time helps', (t) async {
    await open(t, page: const GameScreen(start: 9), solved: 9);
    final p = game(t).play;
    await settle(t, 30);
    expect(p.timeLeft, p.level.seconds, reason: 'clock waits for the first tap');
    await shot(t, '09_rush');
    await solveAll(t, stopAt: 3);
    await settle(t, 900);
    expect(find.bySemanticsLabel('Time is up'), findsOneWidget);
    await shot(t, '10_late');
    await t.tap(find.text('30 more seconds'));
    await settle(t, 2);
    expect(p.timeLeft, greaterThan(28));
    await solveAll(t, gap: 5);
    await finale(t);
    expect(find.text('New Market is open'), findsOneWidget);
    await shot(t, '11_area_open');
  });

  for (final (n, name) in [
    (12, 'vip'),
    (20, 'rain'),
    (35, 'motijheel'),
    (45, 'gulshan'),
    (59, 'sadarghat'),
  ]) {
    testWidgets('play through $name', (t) async {
      await open(
        t,
        page: GameScreen(start: n),
        solved: n,
        more: {'wear_hood': n % 6, 'wear_trim': n % 5},
      );
      await shot(t, '12_$name');
      final p = game(t).play;
      await solveAll(t, stopAt: p.level.carts.length ~/ 2, gap: 2);
      await t.pump(const Duration(milliseconds: 300));
      await shot(t, '13_${name}_mid');
      await solveAll(t, gap: 2);
      await finale(t);
      expect(p.earned, greaterThan(p.level.carts.where((c) => c.kind != Kind.bus).length * 2 - 1));
      expect(Store.it.stars[n], isNotNull);
    });
  }

  testWidgets('undo in the middle keeps coins and riders right', (t) async {
    await open(t, page: const GameScreen(start: 14), solved: 14, coins: 5000);
    final p = game(t).play;
    for (var round = 0; round < 6; round++) {
      await solveAll(t, stopAt: 3, gap: 2);
      p.undo();
      await settle(t, 2);
      p.undo();
      await settle(t, 2);
    }
    await solveAll(t, gap: 3);
    await finale(t);
    expect(find.text('Next level'), findsOneWidget);
    expect(p.earned, greaterThanOrEqualTo(p.level.carts.length * 2));
  });

  testWidgets('daily jam', (t) async {
    await open(t, solved: 3);
    await t.tap(find.text('Daily jam'));
    await settle(t, 6);
    await shot(t, '14_daily');
    await solveAll(t, gap: 3);
    await finale(t);
    expect(Store.it.dailyIsDone, isTrue);
    expect(Store.it.streak, 1);
  });

  testWidgets('garage: try, buy and keep', (t) async {
    await open(t, page: const GarageScreen(), coins: 1000);
    await shot(t, '15_garage');
    await t.tap(find.bySemanticsLabel('Flowers'));
    await settle(t, 3);
    await t.tap(find.text('300').first);
    await settle(t, 3);
    expect(Store.it.wearing[Part.hood], 2);
    expect(Store.it.coins, 700);
    await t.tap(find.text('Back plate'));
    await settle(t, 3);
    await t.tap(find.bySemanticsLabel('Tiger'));
    await settle(t, 3);
    expect(Store.it.wearing[Part.panel], 0, reason: 'only trying it on');
    await shot(t, '16_garage_tiger');
    await t.tap(find.text('Trim'));
    await settle(t, 3);
    await t.tap(find.bySemanticsLabel('Marigolds'));
    await settle(t, 3);
    await shot(t, '17_garage_trim');
  });

  testWidgets('city map, settings, Bangla, symbols', (t) async {
    const worn = {'wear_hood': 4, 'wear_panel': 3, 'wear_trim': 1, 'symbols': true};
    await open(t, solved: 23, bangla: true, more: worn);
    await shot(t, '18_home_bn');
    await t.tap(find.text('শহরের ম্যাপ'));
    await settle(t, 6);
    expect(find.byType(CityScreen), findsOneWidget);
    await shot(t, '19_city_bn');
    await t.tap(find.bySemanticsLabel('ফিরুন').first);
    await settle(t, 6);
    await t.tap(find.bySemanticsLabel('সেটিংস').first);
    await settle(t, 6);
    await shot(t, '20_settings_bn');
    await t.tap(find.text('English'));
    await settle(t, 3);
    expect(find.text('Settings'), findsOneWidget);
    await open(t, page: const GameScreen(start: 23), solved: 23, bangla: true, more: worn);
    await shot(t, '21_symbols_bn');
  });

  testWidgets('fits small phones, tablets and both languages', (t) async {
    for (final size in [const Size(320, 568), const Size(360, 640), const Size(820, 1180)]) {
      for (final bn in [false, true]) {
        final w = size.width.toInt();
        await open(t, size: size, bangla: bn, solved: 30);
        if (bn) await shot(t, '22_home_$w');
        await open(
          t,
          size: size,
          bangla: bn,
          page: GarageScreen(key: UniqueKey()),
        );
        if (bn) await shot(t, '23_garage_$w');
        await open(
          t,
          size: size,
          bangla: bn,
          page: GameScreen(key: UniqueKey(), start: 49),
          solved: 49,
        );
        await shot(t, '24_game_$w');
        await loseIt(t);
        if (bn) await shot(t, '25_lost_$w');
      }
    }
  });

  /// Makes the losing move and stops before the panel appears.
  Future<void> justLost(WidgetTester t) async {
    final p = game(t).play;
    while (!p.jam.lost) {
      expect(p.jam.won, isFalse);
      await tapCart(t, p.jam.choices().last);
      if (!p.jam.lost) await settle(t, 3);
    }
    await settle(t, 2);
    expect(find.bySemanticsLabel('Stuck in traffic'), findsNothing);
  }

  testWidgets('undo right after the losing move prevents the stuck panel', (t) async {
    await open(t, solved: 15, page: const GameScreen(start: 15));
    await justLost(t);
    await t.tap(find.text('Undo'));
    await settle(t, 40);
    expect(find.bySemanticsLabel('Stuck in traffic'), findsNothing);
    expect(game(t).play.jam.lost, isFalse);
    expect(Store.it.coins, 480);
    // Losing again still says so.
    await loseIt(t);
    expect(find.bySemanticsLabel('Stuck in traffic'), findsOneWidget);
  });

  testWidgets('extra spot right after the losing move prevents the stuck panel', (t) async {
    await open(t, solved: 15, page: const GameScreen(start: 15));
    await justLost(t);
    final p = game(t).play;
    await t.tapAt(p.geo!.spot(standSize));
    await settle(t, 40);
    expect(find.bySemanticsLabel('Stuck in traffic'), findsNothing);
    expect(p.paused, isFalse);
    expect(Store.it.coins, 420);
  });

  testWidgets('undo and replay does not build a combo', (t) async {
    await open(t, solved: 15, page: const GameScreen(start: 15));
    final p = game(t).play;
    while (p.bestCombo == 0) {
      await tapCart(t, p.jam.hint()!);
      await settle(t, 20);
    }
    final best = p.bestCombo, earned = p.earned;
    for (var k = 0; k < 4; k++) {
      p.undo();
      expect(p.bestCombo, 0);
      expect(p.earned, 0);
      await settle(t, 1);
      await tapCart(t, p.jam.hint()!);
      await settle(t, 20);
    }
    expect(p.bestCombo, best);
    expect(p.earned, earned);
  });

  testWidgets('resizing while rickshaws leave, on a win and on a loss', (t) async {
    await open(t, page: const GameScreen());
    final p = game(t).play;
    var tall = true;
    Future<void> resize() async {
      tall = !tall;
      t.view.physicalSize = Size(390, tall ? 844 : 700);
      await t.pump(const Duration(milliseconds: 50));
      expect(t.takeException(), isNull);
    }

    while (!p.jam.won) {
      await tapCart(t, p.jam.hint()!);
      await resize();
    }
    await finale(t);

    await open(t, solved: 15, page: GameScreen(key: UniqueKey(), start: 15));
    await justLost(t);
    await resize();
    await settle(t, 40);
    expect(find.bySemanticsLabel('Stuck in traffic'), findsOneWidget);
  });
}
