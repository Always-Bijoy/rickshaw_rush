// Rebuilds the levels: dart run tool/build_levels.dart
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:rickshaw_rush/game/generator.dart';
import 'package:rickshaw_rush/game/level.dart';
import 'package:rickshaw_rush/game/rng.dart';

Future<void> main() async {
  final out = List<Level?>.filled(levelCount, null);
  var next = 0;
  await Future.wait([
    for (var k = 0; k < Platform.numberOfProcessors; k++)
      () async {
        while (next < levelCount) {
          final n = next++;
          out[n] = await Isolate.run(() => makeLevel(recipeFor(n), 7001 + n * 977));
        }
      }(),
  ]);
  for (var n = 0; n < levelCount; n++) {
    final l = out[n]!, used = l.carts.fold(0, (a, c) => a + c.w * c.h);
    final open = [for (var i = 0; i < l.carts.length; i++) i].where(Jam(l).free).length;
    print(
      '${n + 1}\t${l.cols}x${l.rows}\tcarts ${l.carts.length}\tfill ${(100 * used / l.cols / l.rows).round()}%\t'
      'open $open\tpeople ${l.queue.length}\twin ${winRate(l, Rng(5), 300).toStringAsFixed(2)} '
      '(${recipeFor(n).target.toStringAsFixed(2)})\tvip ${l.vips}\train ${l.rain}\t${l.seconds}s',
    );
  }
  File('assets/levels/levels.json').writeAsStringSync('[\n${out.map(jsonEncode).join(',\n')}\n]\n');
}
