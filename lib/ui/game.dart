import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../game/generator.dart';
import '../game/level.dart';
import '../sfx.dart';
import '../store.dart';
import '../words.dart';
import 'art.dart';
import 'jam_view.dart';
import 'kit.dart';
import 'scene.dart';

enum _End { none, won, lost, late }

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, this.start = 0, this.daily});
  final int start;

  /// Set for the daily jam instead of a numbered level.
  final Level? daily;
  @override
  State<GameScreen> createState() => GameScreenState();
}

class GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late int n = widget.start;
  late JamPlay play;
  _End _end = _End.none;
  String? _tip;
  Timer? _tipOff;
  int _earned = 0, _stars = 0;
  bool _firstDaily = false;
  var _round = 0;

  bool get daily => widget.daily != null;
  Level get level => widget.daily ?? Store.it.levels[n];
  int get area => daily ? DateTime.now().day % areaCount : n ~/ levelsPerArea;
  int get comboGoal => n < 3 && !daily ? 2 : 3;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _begin();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tipOff?.cancel();
    play.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_end == _End.none) play.paused = state != AppLifecycleState.resumed;
  }

  void _begin() {
    _end = _End.none;
    _round++;
    play = JamPlay(level)
      ..onLook = _look
      ..onSay = _say
      ..onBlocked = _blocked
      ..onWon = _won
      ..onLost = (() => _finish(_End.lost))
      ..onLate = (() => _finish(_End.late));
    _tipOff?.cancel();
    _tip = daily
        ? null
        : switch (n) {
            0 => Words.tip1,
            4 => Words.tipVan,
            9 => Words.tipRush,
            12 => Words.tipVip,
            20 => Words.tipRain,
            _ => null,
          };
    if (!daily && n == 0) play.hinted = play.jam.choices().first;
    if (level.rushHour) Sfx.play('whistle');
  }

  void _restart() => setState(() {
    final old = play;
    _begin();
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  });

  void _look() {
    if (!mounted) return;
    setState(() {
      final taps = play.jam.taps;
      if (!daily && n == 0 && _end == _End.none) {
        if (taps == 1) _tip = Words.tip2;
        if (taps > 2) _tip = null;
        if (taps < 2 && !play.jam.won) play.hinted = play.jam.choices().first;
      } else if (taps > 0 && _tipOff?.isActive != true) {
        _tip = null;
      }
    });
  }

  void _blocked() {
    if (!daily && n < 3) _say(Words.tipBlocked);
  }

  void _say(String text) {
    _tipOff?.cancel();
    setState(() => _tip = text);
    _tipOff = Timer(const Duration(milliseconds: 3200), () {
      if (mounted) setState(() => _tip = null);
    });
  }

  void _finish(_End end) {
    if (!mounted) return;
    Sfx.play('lose');
    setState(() {
      _end = end;
      _tip = null;
    });
  }

  void _won() {
    if (!mounted) return;
    Sfx.play('win');
    Sfx.heavy();
    _stars = 1 + (play.helped ? 0 : 1) + (play.bestCombo >= comboGoal ? 1 : 0);
    _earned = play.earned + 20;
    _firstDaily = daily && !Store.it.dailyIsDone;
    if (daily) {
      Store.it.finishDaily(_earned);
    } else {
      Store.it.finish(n, _stars, _earned);
    }
    if (_firstDaily) _earned += dailyPrize;
    setState(() {
      _end = _End.won;
      _tip = null;
    });
  }

  bool _pay(int price) {
    if (Store.it.pay(price)) return true;
    Sfx.play('horn');
    _say(Words.noCoins);
    return false;
  }

  void _undo() {
    if (!play.canUndo || !_pay(undoPrice)) return;
    setState(() => _end = _End.none);
    play.undo();
  }

  void _hint() {
    if (_end != _End.none || play.jam.won || play.hinted >= 0) return;
    if (Store.it.coins < hintPrice) {
      _pay(hintPrice);
    } else if (play.showHint()) {
      Store.it.pay(hintPrice);
      setState(() {});
    } else {
      _say(Words.noWay);
    }
  }

  void _spot() {
    if (play.extraSpot || play.jam.won || !_pay(spotPrice)) return;
    setState(() => _end = _End.none);
    play.addSpot();
  }

  void _time() {
    if (!_pay(timePrice)) return;
    setState(() => _end = _End.none);
    play.addTime();
  }

  @override
  Widget build(BuildContext context) {
    final a = Area.all[area];
    final title = daily ? Words.daily : Words.level(n + 1);
    return Scaffold(
      backgroundColor: a.road,
      body: Stack(
        fit: StackFit.expand,
        children: [
          JamView(play, area, key: ValueKey(_round), onBuySpot: _spot),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
                      child: Row(
                        children: [
                          RoundIcon(
                            Icons.arrow_back_rounded,
                            Words.back,
                            () => Navigator.pop(context),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: SignText(title, 25, font: 'Baloo', color: cream, spread: 0.24),
                            ),
                          ),
                          if (level.rushHour) ...[_Clock(play), const SizedBox(width: 6)],
                          Purse(extra: _end == _End.won ? 0 : play.earned),
                        ],
                      ),
                    ),
                    const Spacer(),
                    if (_tip != null) _TipCard(_tip!),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 6, 12, 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: _Tool(
                              Icons.refresh_rounded,
                              Words.restart,
                              0,
                              play.jam.taps > 0 ? _restart : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _Tool(
                              Icons.undo_rounded,
                              Words.undo,
                              undoPrice,
                              play.canUndo ? _undo : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _Tool(Icons.lightbulb_rounded, Words.hint, hintPrice, _hint),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_end != _End.none) _panel(),
        ],
      ),
    );
  }

  Widget _panel() => ColoredBox(
    color: const Color(0x99200A30),
    child: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: PopIn(
              key: ValueKey(_end),
              child: Plate(
                border: _end == _End.won ? magenta : const Color(0xFF5B2A86),
                padding: const EdgeInsets.fromLTRB(26, 26, 26, 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: _end == _End.won ? _wonBody() : _lostBody(),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  List<Widget> _wonBody() {
    final last = !daily && n == levelCount - 1;
    final opens = !daily && !last && (n + 1) % levelsPerArea == 0 && Store.it.next == n + 1;
    final area = Area.all[(n + 1) ~/ levelsPerArea % areaCount];
    return [
      FittedBox(child: SignText(Words.won, 40)),
      const SizedBox(height: 14),
      Stars(_stars, 50, blank: const Color(0x2E2B1238)),
      const SizedBox(height: 16),
      for (final (ok, text) in [
        (true, Words.starDone),
        (!play.helped, Words.starAlone),
        (play.bestCombo >= comboGoal, Words.starCombo(comboGoal)),
      ])
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                ok ? Icons.check_circle_rounded : Icons.circle_outlined,
                size: 21,
                color: ok ? leaf : const Color(0xFF9A8AA4),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(text, style: type(17, ink, weight: ok ? 700 : 500)),
              ),
            ],
          ),
        ),
      const SizedBox(height: 14),
      Price(_earned, size: 30),
      if (last || opens) ...[
        const SizedBox(height: 10),
        Text(
          last ? Words.wonAll : Words.opened(Store.it.bangla ? area.nameBn : area.name),
          textAlign: TextAlign.center,
          style: type(18, magenta, weight: 800),
        ),
      ],
      const SizedBox(height: 18),
      _wide(
        daily || last ? Words.done : Words.next,
        gold,
        daily || last
            ? () => Navigator.pop(context)
            : () {
                n++;
                _restart();
              },
        flowers: true,
      ),
    ];
  }

  List<Widget> _lostBody() {
    final late = _end == _End.late;
    return [
      FittedBox(
        child: SignText(late ? Words.late : Words.lost, 34, color: const Color(0xFFFF6B5E)),
      ),
      const SizedBox(height: 10),
      Text(
        late ? Words.lateHow : Words.lostHow,
        textAlign: TextAlign.center,
        style: type(17, ink, weight: 600, height: 1.3),
      ),
      const SizedBox(height: 18),
      if (late)
        _wide(Words.moreTime, gold, _time, price: timePrice)
      else ...[
        if (!play.extraSpot) ...[
          _wide(Words.openSpot, gold, _spot, price: spotPrice),
          const SizedBox(height: 14),
        ],
        _wide(Words.undoMove, const Color(0xFF7FE0EC), _undo, price: undoPrice),
      ],
      const SizedBox(height: 14),
      _wide(Words.again, const Color(0xFFFFFFFF), _restart),
      const SizedBox(height: 16),
      const Purse(),
    ];
  }

  Widget _wide(
    String text,
    Color color,
    VoidCallback onTap, {
    int price = 0,
    bool flowers = false,
  }) {
    final broke = price > Store.it.coins;
    return Opacity(
      opacity: broke ? 0.45 : 1,
      child: SizedBox(
        width: double.infinity,
        child: PaintButton(
          color: color,
          flowers: flowers,
          onTap: broke ? null : onTap,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                Text(text, style: type(20, ink, weight: 800)),
                if (price > 0) ...[const SizedBox(width: 12), Price(price, size: 19)],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tool extends StatelessWidget {
  const _Tool(this.icon, this.text, this.price, this.onTap);
  final IconData icon;
  final String text;
  final int price;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Opacity(
    opacity: onTap == null ? 0.55 : 1,
    child: PaintButton(
      onTap: onTap,
      label: text,
      color: cream,
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
      child: SizedBox(
        height: 44,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            children: [
              Icon(icon, size: 27, color: magenta),
              const SizedBox(width: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(text, style: type(16, ink)),
                  if (price > 0) Price(price, size: 14),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _TipCard extends StatelessWidget {
  const _TipCard(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: PopIn(
      key: ValueKey(text),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: ink,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: gold, width: 2.5),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: type(16, cream, weight: 600, height: 1.25),
        ),
      ),
    ),
  );
}

class _Clock extends StatelessWidget {
  const _Clock(this.play);
  final JamPlay play;
  @override
  Widget build(BuildContext context) {
    final s = play.timeLeft.ceil(), hot = s <= 10;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 5, 12, 5),
      decoration: BoxDecoration(
        color: hot ? const Color(0xFFE0263C) : cream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ink, width: 2.5),
      ),
      child: Row(
        children: [
          Icon(Icons.timer_rounded, size: 20, color: hot ? cream : ink),
          const SizedBox(width: 4),
          Text(
            '${num_(s ~/ 60)}:${num_(s % 60 ~/ 10)}${num_(s % 10)}',
            style: type(18, hot ? cream : ink),
          ),
        ],
      ),
    );
  }
}
