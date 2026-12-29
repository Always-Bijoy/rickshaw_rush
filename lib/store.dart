import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game/generator.dart';
import 'game/level.dart';

/// The three things a player can decorate.
enum Part { hood, panel, trim }

/// Price of each design, cheapest first. The first is free.
const prices = {
  Part.hood: [0, 150, 300, 450, 700, 1000],
  Part.panel: [0, 200, 350, 800, 900, 500],
  Part.trim: [0, 200, 400, 600, 900],
};

const undoPrice = 20, hintPrice = 40, spotPrice = 80, timePrice = 40, dailyPrize = 150;

/// Progress and settings, kept on the device.
class Store extends ChangeNotifier {
  Store._();
  static final Store it = Store._();

  SharedPreferences? _prefs;
  List<Level> levels = const [];

  /// Best stars on each finished level.
  Map<int, int> stars = {};
  int coins = 120, streak = 0;
  String dailyDone = '';
  Set<String> owned = {};
  Map<Part, int> wearing = {for (final p in Part.values) p: 0};
  bool sound = true, buzz = true, symbols = false, bangla = false;

  /// First level not finished yet. Stays on the last one at the end.
  int get next {
    for (var i = 0; i < levelCount; i++) {
      if (!stars.containsKey(i)) return i;
    }
    return levelCount - 1;
  }

  bool get allDone => stars.length >= levelCount;
  bool get dailyIsDone => dailyDone == dayKey(DateTime.now());
  static String dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

  bool owns(Part p, int id) => id == 0 || owned.contains('${p.name}$id');

  Future<void> load() async {
    final raw = await rootBundle.loadString('assets/levels/levels.json');
    levels = [for (final j in jsonDecode(raw) as List) Level.fromJson((j as Map).cast())];
    try {
      final p = _prefs = await SharedPreferences.getInstance();
      stars = {
        for (final e in (jsonDecode(p.getString('stars') ?? '{}') as Map).entries)
          int.parse(e.key as String): e.value as int,
      };
      coins = p.getInt('coins') ?? 120;
      streak = p.getInt('streak') ?? 0;
      dailyDone = p.getString('daily') ?? '';
      owned = {...?p.getStringList('owned')};
      wearing = {for (final x in Part.values) x: p.getInt('wear_${x.name}') ?? 0};
      sound = p.getBool('sound') ?? true;
      buzz = p.getBool('buzz') ?? true;
      symbols = p.getBool('symbols') ?? false;
      bangla = p.getBool('bangla') ?? PlatformDispatcher.instance.locale.languageCode == 'bn';
    } catch (e) {
      debugPrint('Playing without saved progress: $e');
    }
    notifyListeners();
  }

  void finish(int level, int won, int earned) {
    if (won > (stars[level] ?? 0)) stars[level] = won;
    coins += earned;
    save();
  }

  void finishDaily(int earned) {
    coins += earned;
    if (!dailyIsDone) {
      final now = DateTime.now();
      final yesterday = DateTime(now.year, now.month, now.day - 1);
      streak = dailyDone == dayKey(yesterday) ? streak + 1 : 1;
      dailyDone = dayKey(now);
      coins += dailyPrize;
    }
    save();
  }

  bool pay(int price) {
    if (coins < price) return false;
    coins -= price;
    save();
    return true;
  }

  /// Buys a design if needed and puts it on. False when it costs too much.
  bool wear(Part p, int id) {
    if (!owns(p, id)) {
      if (!pay(prices[p]![id])) return false;
      owned.add('${p.name}$id');
    }
    wearing[p] = id;
    save();
    return true;
  }

  void change(void Function() edit) {
    edit();
    save();
  }

  Future<void> save() async {
    notifyListeners();
    final p = _prefs;
    if (p == null) return;
    try {
      await p.setString('stars', jsonEncode({for (final e in stars.entries) '${e.key}': e.value}));
      await p.setInt('coins', coins);
      await p.setInt('streak', streak);
      await p.setString('daily', dailyDone);
      await p.setStringList('owned', [...owned]);
      for (final x in Part.values) {
        await p.setInt('wear_${x.name}', wearing[x]!);
      }
      await p.setBool('sound', sound);
      await p.setBool('buzz', buzz);
      await p.setBool('symbols', symbols);
      await p.setBool('bangla', bangla);
    } catch (e) {
      debugPrint('Could not save: $e');
    }
  }
}
