import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'store.dart';

/// Short sounds and vibration. Trouble with audio never stops the game.
abstract final class Sfx {
  static bool enabled = true;
  static final _pool = <AudioPlayer>[];
  static var _turn = 0;

  static Future<void> init() async {
    if (!enabled) return;
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
      );
      for (var i = 0; i < 6; i++) {
        _pool.add(AudioPlayer()..setReleaseMode(ReleaseMode.stop));
      }
    } catch (e) {
      debugPrint('No sound: $e');
    }
  }

  static Future<void> play(String name) async {
    if (!enabled || !Store.it.sound || _pool.isEmpty) return;
    try {
      final p = _pool[_turn++ % _pool.length];
      await p.stop();
      await p.play(AssetSource('sfx/$name.wav'));
    } catch (e) {
      debugPrint('Sound $name failed: $e');
    }
  }

  static void light() {
    if (enabled && Store.it.buzz) HapticFeedback.lightImpact();
  }

  static void heavy() {
    if (enabled && Store.it.buzz) HapticFeedback.heavyImpact();
  }
}
