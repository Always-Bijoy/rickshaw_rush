import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../game/generator.dart';
import '../store.dart';
import '../words.dart';
import 'art.dart';
import 'city.dart';
import 'game.dart';
import 'garage.dart';
import 'kit.dart';
import 'scene.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late final _spin = AnimationController(vsync: this, duration: const Duration(seconds: 60))
    ..repeat();

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  void _go(Widget page) => Navigator.push(context, slide(page));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Store.it,
    builder: (context, _) {
      final s = Store.it, area = s.next ~/ levelsPerArea;
      return Scaffold(
        backgroundColor: Area.all[area].road,
        body: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(child: CustomPaint(painter: _HomePainter(area))),
            CustomPaint(painter: _RidePainter(_spin, {...s.wearing})),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Purse(),
                            RoundIcon(
                              Icons.tune_rounded,
                              Words.settings,
                              () => showSettings(context),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Flexible(
                          flex: 3,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Transform.rotate(
                              angle: -0.05,
                              child: Column(
                                children: [
                                  SignText(s.bangla ? 'রিকশা' : 'Rickshaw', 76),
                                  Transform.translate(
                                    offset: const Offset(34, -20),
                                    child: SignText(
                                      s.bangla ? 'রাশ' : 'Rush',
                                      84,
                                      color: const Color(0xFFFF4F93),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const Spacer(flex: 5),
                        SizedBox(
                          width: double.infinity,
                          child: PaintButton(
                            flowers: true,
                            radius: 22,
                            label: '${Words.play}, ${Words.level(s.next + 1)}',
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            onTap: () => _go(GameScreen(start: s.next)),
                            child: Column(
                              children: [
                                Text(Words.play, style: type(31, ink, weight: 800, height: 1.05)),
                                Text(
                                  Words.level(s.next + 1),
                                  style: type(16, ink, weight: 600, height: 1.1),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _Card(
                                Icons.wb_sunny_rounded,
                                Words.daily,
                                s.dailyIsDone ? Words.dailyDone(s.streak) : Words.dailyNew,
                                const Color(0xFFFF9CC4),
                                () => _go(GameScreen(daily: dailyLevel(DateTime.now()))),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _Card(
                                Icons.brush_rounded,
                                Words.garage,
                                Words.garageHow,
                                const Color(0xFF7FE0EC),
                                () => _go(const GarageScreen()),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: PaintButton(
                            color: cream,
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                            onTap: () => _go(const CityScreen()),
                            child: Row(
                              children: [
                                const Icon(Icons.map_rounded, color: magenta, size: 24),
                                const SizedBox(width: 10),
                                Expanded(child: Text(Words.city, style: type(18, ink))),
                                Text(
                                  s.bangla ? Area.all[area].nameBn : Area.all[area].name,
                                  style: type(16, magenta),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _Card extends StatelessWidget {
  const _Card(this.icon, this.title, this.note, this.color, this.onTap);
  final IconData icon;
  final String title, note;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => PaintButton(
    color: color,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    onTap: onTap,
    child: Row(
      children: [
        Icon(icon, color: ink, size: 26),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(title, style: type(18, ink)),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(note, style: type(14, ink, weight: 500)),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _HomePainter extends CustomPainter {
  const _HomePainter(this.area);
  final int area;
  @override
  void paint(Canvas c, Size size) {
    final a = Area.all[area], y = size.height * 0.56;
    paintSkyline(c, Size(size.width, y), area);
    c.drawRect(Rect.fromLTRB(0, y, size.width, y + 14), fill(a.path));
    for (var x = 0.0; x < size.width; x += 36) {
      c.drawRect(Rect.fromLTWH(x, y + 14, 18, 8), fill(const Color(0xFFE0263C)));
      c.drawRect(Rect.fromLTWH(x + 18, y + 14, 18, 8), fill(cream));
    }
    c.drawRect(Rect.fromLTRB(0, y + 22, size.width, size.height), fill(a.road));
    // Lane marks running towards the viewer.
    final m = size.width / 2;
    for (var i = 0; i < 5; i++) {
      final t0 = y + 30 + i * i * 14.0 + i * 26, t1 = t0 + 18 + i * 8;
      for (final s in [-1.0, 1.0]) {
        double x(double t) => m + s * (size.width * 0.3 + (t - y) * 0.5);
        c.drawPath(
          Path()..addPolygon([
            Offset(x(t0), t0),
            Offset(x(t0) + s * (4 + i), t0),
            Offset(x(t1) + s * (6 + i), t1),
            Offset(x(t1), t1),
          ], true),
          fill(a.paint.withValues(alpha: 0.6)),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_HomePainter old) => old.area != area;
}

class _RidePainter extends CustomPainter {
  _RidePainter(this.time, this.wearing) : super(repaint: time);
  final Animation<double> time;
  final Map<Part, int> wearing;
  @override
  void paint(Canvas c, Size size) {
    final t = time.value * 60, k = min(size.width * 0.6, size.height * 0.27) / 300;
    c.translate(size.width / 2, size.height * 0.635 - (sin(t * 2 * pi) * 1.5).abs());
    c.scale(k);
    rickshawBehind(
      c,
      hood: wearing[Part.hood]!,
      panel: wearing[Part.panel]!,
      trim: wearing[Part.trim]!,
      t: t,
    );
  }

  @override
  bool shouldRepaint(_RidePainter old) => true;
}

void showSettings(BuildContext context) => showDialog<void>(
  context: context,
  barrierColor: const Color(0x99200A30),
  builder: (context) => ListenableBuilder(
    listenable: Store.it,
    builder: (context, _) {
      final s = Store.it;
      Widget row(String text, bool on, void Function(bool) set) => MergeSemantics(
        child: Row(
          children: [
            Expanded(child: Text(text, style: type(18, ink, weight: 600))),
            const SizedBox(width: 8),
            Switch(
              value: on,
              activeThumbColor: cream,
              activeTrackColor: leaf,
              inactiveThumbColor: ink,
              onChanged: (v) => s.change(() => set(v)),
            ),
          ],
        ),
      );
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Material(
              type: MaterialType.transparency,
              child: Plate(
                border: leaf,
                padding: const EdgeInsets.fromLTRB(26, 24, 26, 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(Words.settings, style: type(27, magenta, weight: 800)),
                    const SizedBox(height: 10),
                    row(Words.sound, s.sound, (v) => s.sound = v),
                    row(Words.buzz, s.buzz, (v) => s.buzz = v),
                    row(Words.symbols, s.symbols, (v) => s.symbols = v),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (final (name, bn) in [('English', false), ('বাংলা', true)]) ...[
                          if (bn) const SizedBox(width: 12),
                          Expanded(
                            child: PaintButton(
                              color: s.bangla == bn ? gold : const Color(0xFFFFFFFF),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              onTap: () => s.change(() => s.bangla = bn),
                              child: Center(child: Text(name, style: type(18, ink))),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: PaintButton(
                        color: const Color(0xFF7FE0EC),
                        onTap: () => Navigator.pop(context),
                        child: Center(child: Text(Words.close, style: type(19, ink))),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  ),
);
