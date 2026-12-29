import 'package:material_ui/material_ui.dart';

import '../sfx.dart';
import '../store.dart';
import '../words.dart';
import 'art.dart';

TextStyle type(double size, Color color, {double weight = 700, double height = 1.15}) => TextStyle(
  fontFamily: 'Baloo',
  fontSize: size,
  height: height,
  color: color,
  fontVariations: [FontVariation('wght', weight)],
);

/// Sign painter's lettering: a thick outline with a hard drop shadow.
class SignText extends StatelessWidget {
  const SignText(
    this.text,
    this.size, {
    super.key,
    this.color = gold,
    this.outline = ink,
    this.font = 'Galada',
    this.spread = 0.2,
  });
  final String text, font;
  final double size, spread;
  final Color color, outline;

  @override
  Widget build(BuildContext context) {
    TextStyle s(Paint p) => TextStyle(
      fontFamily: font,
      fontSize: size,
      height: 1.1,
      foreground: p,
      fontVariations: const [FontVariation('wght', 800)],
    );
    Widget t(TextStyle s) =>
        Text(text, style: s, textAlign: TextAlign.center, maxLines: 1, softWrap: false);
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.translate(
            offset: Offset(0, size * 0.09),
            child: t(s(line(outline, size * spread))),
          ),
          t(s(line(outline, size * spread))),
          if (font == 'Galada') t(s(line(cream, size * spread * 0.42))),
          t(s(fill(color))),
        ],
      ),
    );
  }
}

/// A chunky painted button.
class PaintButton extends StatefulWidget {
  const PaintButton({
    super.key,
    required this.child,
    required this.onTap,
    this.color = gold,
    this.padding = const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
    this.radius = 16,
    this.label,
    this.flowers = false,
  });
  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final EdgeInsets padding;
  final double radius;
  final String? label;

  /// Rickshaw art flowers at both ends.
  final bool flowers;

  @override
  State<PaintButton> createState() => _PaintButtonState();
}

class _PaintButtonState extends State<PaintButton> {
  bool _down = false, _focus = false;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: widget.onTap != null,
    label: widget.label,
    excludeSemantics: widget.label != null,
    onTap: widget.onTap,
    child: FocusableActionDetector(
      enabled: widget.onTap != null,
      mouseCursor: SystemMouseCursors.click,
      onShowFocusHighlight: (v) => setState(() => _focus = v),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onTap?.call()),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap == null
            ? null
            : () {
                Sfx.play('tap');
                widget.onTap!();
              },
        child: CustomPaint(
          painter: _ButtonPainter(widget.color, widget.radius, _down, _focus, widget.flowers),
          child: Transform.translate(
            offset: Offset(0, _down ? 4 : 0),
            child: Padding(padding: widget.padding, child: widget.child),
          ),
        ),
      ),
    ),
  );
}

class _ButtonPainter extends CustomPainter {
  const _ButtonPainter(this.color, this.radius, this.down, this.focus, this.flowers);
  final Color color;
  final double radius;
  final bool down, focus, flowers;

  @override
  void paint(Canvas c, Size size) {
    final r = Radius.circular(radius);
    final face = RRect.fromRectAndRadius(Offset(0, down ? 4 : 0) & size, r);
    c.drawRRect(RRect.fromRectAndRadius(const Offset(0, 5) & size, r), fill(ink));
    c.drawRRect(face, fill(color));
    c.save();
    c.clipRRect(face);
    c.drawRect(
      Rect.fromLTWH(0, face.top, size.width, size.height * 0.42),
      fill(const Color(0x2EFFFFFF)),
    );
    if (flowers) {
      for (final x in [size.height * 0.42, size.width - size.height * 0.42]) {
        flower(c, Offset(x, face.center.dy), size.height * 0.27, magenta, cream);
        for (final s in [-1.0, 1.0]) {
          c.drawOval(
            Rect.fromCenter(
              center: Offset(x, face.center.dy + s * size.height * 0.4),
              width: 9,
              height: 17,
            ),
            fill(leaf),
          );
        }
      }
    }
    c.restore();
    c.drawRRect(face, line(ink, 3));
    if (focus) c.drawRRect(face.inflate(4), line(cream, 3));
  }

  @override
  bool shouldRepaint(_ButtonPainter old) =>
      old.down != down || old.focus != focus || old.color != color;
}

class RoundIcon extends StatelessWidget {
  const RoundIcon(this.icon, this.label, this.onTap, {super.key, this.color = cream});
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: PaintButton(
      onTap: onTap,
      label: label,
      color: color,
      radius: 22,
      padding: const EdgeInsets.all(9),
      child: Icon(icon, size: 25, color: ink),
    ),
  );
}

class CoinIcon extends StatelessWidget {
  const CoinIcon(this.size, {super.key});
  final double size;
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const _CoinPainter());
}

void coin(Canvas c, Offset at, double r) {
  c.drawCircle(at, r, fill(ink));
  c.drawCircle(at, r * 0.86, fill(gold));
  c.drawCircle(at, r * 0.62, fill(const Color(0xFFFF9D1C)));
  flower(c, at, r * 0.5, cream, gold, petals: 5);
}

class _CoinPainter extends CustomPainter {
  const _CoinPainter();
  @override
  void paint(Canvas canvas, Size size) => coin(canvas, size.center(Offset.zero), size.width / 2);
  @override
  bool shouldRepaint(_CoinPainter old) => false;
}

/// How many coins the player has.
class Purse extends StatelessWidget {
  const Purse({super.key, this.extra = 0});

  /// Coins earned in this level but not banked yet.
  final int extra;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Store.it,
    builder: (_, _) => Container(
      padding: const EdgeInsets.fromLTRB(6, 4, 13, 4),
      decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CoinIcon(26),
          const SizedBox(width: 7),
          Text(num_(Store.it.coins + extra), style: type(18, cream)),
        ],
      ),
    ),
  );
}

class Price extends StatelessWidget {
  const Price(this.amount, {super.key, this.size = 16, this.color = ink});
  final int amount;
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      CoinIcon(size * 1.15),
      SizedBox(width: size * 0.25),
      Text(num_(amount), style: type(size, color)),
    ],
  );
}

class Stars extends StatelessWidget {
  const Stars(this.got, this.size, {super.key, this.blank = const Color(0x40FFFFFF)});
  final int got;
  final double size;
  final Color blank;
  @override
  Widget build(BuildContext context) => Semantics(
    label: '$got / 3',
    child: CustomPaint(size: Size(size * 3.1, size), painter: _StarsPainter(got, blank)),
  );
}

class _StarsPainter extends CustomPainter {
  const _StarsPainter(this.got, this.blank);
  final int got;
  final Color blank;
  @override
  void paint(Canvas c, Size size) {
    final r = size.height / 2;
    for (var i = 0; i < 3; i++) {
      final p = star(Offset(r + i * size.height * 1.05, r * 1.05), r, inner: 0.5);
      if (i < got) {
        c.drawPath(p, line(ink, r * 0.4));
        c.drawPath(p, fill(gold));
      } else {
        c.drawPath(p, fill(blank));
      }
    }
  }

  @override
  bool shouldRepaint(_StarsPainter old) => old.got != got;
}

/// The painted tin plate that dialogs and cards sit on.
class Plate extends StatelessWidget {
  const Plate({
    super.key,
    required this.child,
    this.color = cream,
    this.border = magenta,
    this.padding = const EdgeInsets.all(22),
  });
  final Widget child;
  final Color color, border;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _PlatePainter(color, border),
    child: Padding(padding: padding, child: child),
  );
}

class _PlatePainter extends CustomPainter {
  const _PlatePainter(this.color, this.border);
  final Color color, border;
  @override
  void paint(Canvas c, Size size) {
    final r = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(24));
    c.drawRRect(r.shift(const Offset(0, 6)), fill(ink));
    c.drawRRect(r, fill(border));
    c.drawRRect(r, line(ink, 3));
    final inner = r.deflate(9);
    c.drawRRect(inner, fill(color));
    // A string of dots around the frame, as on every rickshaw plate.
    final m = (Path()..addRRect(r.deflate(4.8))).computeMetrics().first;
    final n = (m.length / 13).floor();
    for (var i = 0; i < n; i++) {
      c.drawCircle(
        m.getTangentForOffset(i * m.length / n)!.position,
        2.2,
        fill(i.isEven ? gold : cream),
      );
    }
    for (final o in [
      inner.outerRect.topLeft,
      inner.outerRect.topRight,
      inner.outerRect.bottomLeft,
      inner.outerRect.bottomRight,
    ]) {
      final d = Offset(o.dx < size.width / 2 ? 5 : -5, o.dy < size.height / 2 ? 5 : -5);
      flower(c, o + d, 13, border == leaf ? magenta : leaf, gold, petals: 6, turn: 0.4);
    }
  }

  @override
  bool shouldRepaint(_PlatePainter old) => old.color != color || old.border != border;
}

/// A page kept to phone width on a flat painted ground with big faint flowers.
class PaintedPage extends StatelessWidget {
  const PaintedPage({super.key, required this.child, this.color = const Color(0xFF0B7A75)});
  final Widget child;
  final Color color;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: color,
    body: Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: CustomPaint(painter: _GroundPainter(color))),
        SafeArea(
          child: Center(
            child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: child),
          ),
        ),
      ],
    ),
  );
}

class _GroundPainter extends CustomPainter {
  const _GroundPainter(this.color);
  final Color color;
  @override
  void paint(Canvas c, Size size) {
    final a = lighter(color, 0.07), b = darker(color, 0.1);
    for (var y = 0; y * 120 < size.height + 120; y++) {
      for (var x = 0; x * 140 < size.width + 140; x++) {
        final o = Offset(x * 140.0 + (y.isOdd ? 70 : 0), y * 120.0);
        flower(c, o, 46, a, b, petals: 8, turn: (x + y) * 0.3);
      }
    }
  }

  @override
  bool shouldRepaint(_GroundPainter old) => old.color != color;
}

class TopBar extends StatelessWidget {
  const TopBar(this.title, {super.key});
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
    child: Row(
      children: [
        RoundIcon(Icons.arrow_back_rounded, Words.back, () => Navigator.pop(context)),
        const SizedBox(width: 14),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(title, style: type(26, cream, weight: 800)),
          ),
        ),
        const SizedBox(width: 8),
        const Purse(),
      ],
    ),
  );
}

/// Pops its child in with a small bounce.
class PopIn extends StatelessWidget {
  const PopIn({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 380),
    curve: Curves.easeOutBack,
    builder: (_, t, c) => Opacity(
      opacity: (t * 1.6).clamp(0.0, 1.0),
      child: Transform.scale(scale: 0.8 + 0.2 * t, child: c),
    ),
    child: child,
  );
}

Route<T> slide<T>(Widget page) => PageRouteBuilder<T>(
  pageBuilder: (_, _, _) => page,
  transitionDuration: const Duration(milliseconds: 260),
  transitionsBuilder: (_, a, _, child) => FadeTransition(
    opacity: a,
    child: SlideTransition(
      position: Tween(
        begin: const Offset(0, 0.04),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: a, curve: Curves.easeOut)),
      child: child,
    ),
  ),
);
