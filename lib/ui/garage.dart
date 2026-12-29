import 'package:material_ui/material_ui.dart';

import '../sfx.dart';
import '../store.dart';
import '../words.dart';
import 'art.dart';
import 'kit.dart';

/// Where coins turn into rickshaw art.
class GarageScreen extends StatefulWidget {
  const GarageScreen({super.key});
  @override
  State<GarageScreen> createState() => _GarageScreenState();
}

class _GarageScreenState extends State<GarageScreen> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: const Duration(seconds: 60))
    ..repeat();
  Part _part = Part.hood;

  /// The design being tried on, bought or not.
  final _try = <Part, int>{};

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  void _pick(int id) => setState(() {
    _try.clear();
    _try[_part] = id;
    if (Store.it.owns(_part, id)) Store.it.wear(_part, id);
  });

  void _buy(int id) {
    if (!Store.it.wear(_part, id)) return;
    Sfx.play('win');
    setState(_try.clear);
  }

  @override
  Widget build(BuildContext context) => PaintedPage(
    child: ListenableBuilder(
      listenable: Store.it,
      builder: (context, _) {
        final s = Store.it, count = prices[_part]!.length;
        final shown = {for (final p in Part.values) p: _try[p] ?? s.wearing[p]!};
        final trying = shown[_part]!, owned = s.owns(_part, trying), price = prices[_part]![trying];
        return Column(
          children: [
            TopBar(Words.garage),
            Expanded(
              child: AnimatedBuilder(
                animation: _time,
                builder: (_, _) =>
                    CustomPaint(size: Size.infinite, painter: _BigPainter(shown, _time.value * 60)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: SizedBox(
                height: 54,
                child: owned
                    ? Center(
                        child: Text(
                          Words.design(_part, trying),
                          style: type(23, cream, weight: 800),
                        ),
                      )
                    : Opacity(
                        opacity: s.coins < price ? 0.6 : 1,
                        child: PaintButton(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
                          onTap: s.coins < price ? null : () => _buy(trying),
                          child: FittedBox(
                            child: Row(
                              children: [
                                Text(
                                  Words.design(_part, trying),
                                  style: type(20, ink, weight: 800),
                                ),
                                const SizedBox(width: 14),
                                Price(price, size: 21),
                              ],
                            ),
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  for (final p in Part.values) ...[
                    if (p.index > 0) const SizedBox(width: 10),
                    Expanded(
                      child: PaintButton(
                        color: p == _part ? gold : cream,
                        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
                        onTap: () => setState(() {
                          _part = p;
                          _try.clear();
                        }),
                        child: Center(
                          child: FittedBox(child: Text(Words.part(p), style: type(17, ink))),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              child: Column(
                children: [
                  for (var r = 0; r < 2; r++)
                    Padding(
                      padding: EdgeInsets.only(top: r * 12),
                      child: Row(
                        children: [
                          for (var c = 0; c < 3; c++) ...[
                            if (c > 0) const SizedBox(width: 12),
                            Expanded(
                              child: r * 3 + c < count
                                  ? _Swatch(
                                      _part,
                                      r * 3 + c,
                                      chosen: trying == r * 3 + c,
                                      onTap: () => _pick(r * 3 + c),
                                    )
                                  : const SizedBox(),
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.part, this.id, {required this.chosen, required this.onTap});
  final Part part;
  final int id;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final owned = Store.it.owns(part, id), on = Store.it.wearing[part] == id;
    return PaintButton(
      color: chosen ? gold : cream,
      padding: const EdgeInsets.all(7),
      label: Words.design(part, id),
      onTap: onTap,
      child: Column(
        children: [
          SizedBox(
            height: 50,
            width: double.infinity,
            child: CustomPaint(painter: _SwatchPainter(part, id)),
          ),
          const SizedBox(height: 5),
          SizedBox(
            height: 21,
            child: FittedBox(
              child: owned
                  ? Text(
                      on ? Words.wearing : Words.use,
                      style: type(15, on ? const Color(0xFF087A52) : ink),
                    )
                  : Price(prices[part]![id], size: 15),
            ),
          ),
        ],
      ),
    );
  }
}

class _SwatchPainter extends CustomPainter {
  const _SwatchPainter(this.part, this.id);
  final Part part;
  final int id;
  @override
  void paint(Canvas c, Size size) {
    final r = Offset.zero & size, rr = RRect.fromRectAndRadius(r, const Radius.circular(9));
    c.save();
    c.clipRRect(rr);
    switch (part) {
      case Part.hood:
        c.drawRect(r, fill(magenta));
        hoodPattern(c, id, r, magenta, unit: 27);
      case Part.panel:
        backPanel(c, id, r);
      case Part.trim:
        c.drawRect(r, fill(const Color(0xFF3B1D6E)));
        c.translate(size.width / 2, 48);
        c.scale(0.15);
        rickshawBehind(c, hood: 0, panel: 0, trim: id, base: const Color(0xFF7D4BC0));
    }
    c.restore();
    c.drawRRect(rr, line(ink, 2.5));
  }

  @override
  bool shouldRepaint(_SwatchPainter old) => old.part != part || old.id != id;
}

class _BigPainter extends CustomPainter {
  const _BigPainter(this.look, this.t);
  final Map<Part, int> look;
  final double t;
  @override
  void paint(Canvas c, Size size) {
    final k = (size.height / 345).clamp(0.0, size.width / 330);
    final m = Offset(size.width / 2, size.height / 2 - 6);
    for (var i = 0; i < 16; i++) {
      final a = i * 2 * 3.14159265 / 16 + t * 0.05;
      c.drawPath(
        Path()
          ..moveTo(m.dx, m.dy)
          ..lineTo(
            m.dx + Offset.fromDirection(a, size.width).dx,
            m.dy + Offset.fromDirection(a, size.width).dy,
          )
          ..lineTo(
            m.dx + Offset.fromDirection(a + 0.2, size.width).dx,
            m.dy + Offset.fromDirection(a + 0.2, size.width).dy,
          )
          ..close(),
        fill(const Color(0x14FFF4DC)),
      );
    }
    c.translate(size.width / 2, size.height - 16 * k);
    c.scale(k);
    rickshawBehind(
      c,
      hood: look[Part.hood]!,
      panel: look[Part.panel]!,
      trim: look[Part.trim]!,
      t: t,
    );
  }

  @override
  bool shouldRepaint(_BigPainter old) => true;
}
