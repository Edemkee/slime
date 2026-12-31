# Slime Balance

A slime sits on a plate. Tilt the plate with the mouse and keep it there. Runs start at about 25 seconds; upgrades, loot and Royal Jelly make them longer. Made with Godot 4.7 and Blender. Planned for itch.io and Steam.

**Status**: complete playable game, v0.2.0. No store build yet (PLAN.md item 29).

## Play

- **Windows**: double-click `play.cmd`. It looks for Godot 4.7.2 in `Downloads`; set the `GODOT` variable if yours is elsewhere. The first start takes a little longer because Godot imports the art.
- **Any system**: import `project.godot` in Godot 4.7.x and press Play.

| Control | |
|---|---|
| Mouse left / right (or A / D, arrows, left stick) | Tilt the plate |
| Click (or Space, gamepad A) | Hop, once bought |
| 1-4, R | Pick a chest card, reroll |
| Esc | Pause, sound, fullscreen |

The save is one file: `%APPDATA%\Godot\app_userdata\Slime Balance\slime.json`.

## Test

```sh
GODOT=/path/to/godot bash scripts/run_tests.sh      # everything, headless, under a minute
GODOT=/path/to/godot bash scripts/balance.sh 6 wall=200   # scripted players play the whole game to 100%
python3 tools/reference_sim.py --check              # the first prototype's design invariant
```

## Layout

```
src/sim/     physics of plate and slime, no engine calls
src/game/    rules of a run, content and balance numbers (catalog.gd), save file
src/view/    drawing, effects, sound
src/ui/      HUD, chest cards, kitchen (shop), menus
art/blender/ scripts that model and render all art; assets/ holds the results
tools/       scripted player, balance report, screenshots, sound generator
tests/       tests
scripts/     run tests, balance report, get Godot, release tagging
```

## Documents

- [GAME_DESIGN_DOCUMENT.md](GAME_DESIGN_DOCUMENT.md) - what the game is
- [PLAN.md](PLAN.md) - what is done and what is next
- [ARCHITECTURE.md](ARCHITECTURE.md) - tech and structure
- [FEATURES.md](FEATURES.md) - features and their tests
- [CHANGELOG.md](CHANGELOG.md) - changes per version
- [CLAUDE.md](CLAUDE.md) - working decisions
- [assets/CREDITS.md](assets/CREDITS.md) - where art, sound and fonts come from
