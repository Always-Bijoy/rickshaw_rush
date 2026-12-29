import 'package:material_ui/material_ui.dart';

import '../game/generator.dart';
import '../store.dart';
import '../words.dart';
import 'art.dart';
import 'game.dart';
import 'kit.dart';
import 'scene.dart';

/// Every area and its levels.
class CityScreen extends StatelessWidget {
  const CityScreen({super.key});

  @override
  Widget build(BuildContext context) => PaintedPage(
    color: const Color(0xFF8E1B5B),
    child: ListenableBuilder(
      listenable: Store.it,
      builder: (context, _) => Column(
        children: [
          TopBar(Words.city),
          Expanded(
            child: ListView.separated(
              controller: ScrollController(
                initialScrollOffset: (Store.it.next ~/ levelsPerArea) * 244.0,
              ),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              itemCount: areaCount,
              separatorBuilder: (_, _) => const SizedBox(height: 20),
              itemBuilder: (_, i) => _AreaCard(i),
            ),
          ),
        ],
      ),
    ),
  );
}

class _AreaCard extends StatelessWidget {
  const _AreaCard(this.i);
  final int i;

  @override
  Widget build(BuildContext context) {
    final s = Store.it, a = Area.all[i], first = i * levelsPerArea;
    final open = s.next >= first;
    return Container(
      decoration: BoxDecoration(
        color: ink,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: open ? gold : const Color(0xFF6B4A78), width: 3),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          SizedBox(
            height: 96,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColorFiltered(
                  colorFilter: open
                      ? const ColorFilter.mode(Color(0x00000000), BlendMode.dst)
                      : const ColorFilter.mode(Color(0xB32B1238), BlendMode.srcATop),
                  child: CustomPaint(painter: SkylinePainter(i)),
                ),
                Align(
                  alignment: Alignment.bottomLeft,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                    child: SignText(
                      s.bangla ? a.nameBn : a.name,
                      25,
                      font: 'Baloo',
                      color: cream,
                      spread: 0.26,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  for (var r = 0; r < 2; r++)
                    Padding(
                      padding: EdgeInsets.only(top: r * 10),
                      child: Row(
                        children: [
                          for (var c = 0; c < 5; c++) ...[
                            if (c > 0) const SizedBox(width: 9),
                            Expanded(child: _LevelButton(first + r * 5 + c)),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.lock_rounded, color: gold, size: 20),
                  const SizedBox(width: 8),
                  Text(Words.areaLocked(first), style: type(17, cream, weight: 600)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _LevelButton extends StatelessWidget {
  const _LevelButton(this.n);
  final int n;
  @override
  Widget build(BuildContext context) {
    final s = Store.it,
        got = s.stars[n],
        open = n <= s.next,
        boss = n % levelsPerArea == levelsPerArea - 1;
    return Opacity(
      opacity: open ? 1 : 0.45,
      child: PaintButton(
        radius: 12,
        padding: const EdgeInsets.only(top: 5, bottom: 6),
        color: got != null ? cream : (open ? gold : const Color(0xFF9C86A8)),
        label: Words.level(n + 1),
        onTap: open ? () => Navigator.push(context, slide(GameScreen(start: n))) : null,
        child: Center(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (boss)
                    const Icon(Icons.directions_bus_rounded, size: 18, color: Color(0xFFD7263D)),
                  Text(num_(n + 1), style: type(20, ink, weight: 800)),
                ],
              ),
              Stars(got ?? 0, 12, blank: const Color(0x332B1238)),
            ],
          ),
        ),
      ),
    );
  }
}
