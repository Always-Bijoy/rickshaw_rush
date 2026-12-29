# Rickshaw Rush

A colour puzzle in Flutter, set in a Dhaka traffic jam. Tap a rickshaw and it
drives out of the jam to the stand, if the road ahead is clear. Passengers
board in order, and only their own colour. Full rickshaws leave. When all five
places at the stand are taken and nobody can board, you are stuck.

- 60 levels in 6 areas of the city, and a daily jam that is the same for everyone
- Long vans (level 5), rush hour with a bus and a clock (every 10th level),
  VIPs (level 13), rain that hides colours (level 21)
- Quick departures build combos and pay more coins
- Coins buy undo, hints, an extra place, and 14 pieces of rickshaw art that also
  show on the rickshaws in play
- English and Bangla, a shape for each colour, plays offline

## Run it

    flutter pub get
    flutter run --release        # phone connected by USB
    flutter build apk --release

iPhone builds need a Mac with Xcode. Before a store release, replace the debug
signing key in `android/app/build.gradle.kts` with your own.

## Where things are

| Path | What |
|---|---|
| `lib/game/level.dart` | The rules, and the solver behind hints |
| `lib/game/generator.dart` | Makes levels; difficulty curve in `recipeFor` |
| `lib/ui/jam_view.dart` | Touch, timing, combos and drawing of a level |
| `lib/ui/art.dart` | Rickshaws, passengers, patterns and painted plates |
| `lib/ui/scene.dart` | The 6 city areas and their colours |
| `lib/store.dart` | Saved progress, prices |
| `lib/words.dart` | All text in both languages |
| `tool/build_levels.dart` | Rebuilds `assets/levels/levels.json` |
| `tool/icon_test.dart` | Draws the app icon |

`flutter test` checks that every level can be won, plays the game, and saves
screenshots to `build/shots`.

Fonts: Baloo Da 2 and Galada (SIL Open Font License, `assets/fonts`).
Pictures and sounds were made for this game.
