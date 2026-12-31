# Features and test coverage

Tests are in `tests/unit/` and run with `scripts/run_tests.sh`. Content and numbers are in `src/game/catalog.gd`.

## Feature: Slime physics  (major)
- Description: soft slime on a tilting plate that follows the mouse; never at rest by itself.
- Related minor features: hop, rim guard, wind and pushes, freezing.
- Config: `src/sim/sim_params.gd`.
- Tests: `test_sim.gd` (a level plate always loses, same seed same result, puddle shape and area, frozen slime stays round, plate follows and respects its limit, hop height, rim guard, better players last longer). Not covered: how it feels.
- Changes:
  - v0.2.0: added.

## Feature: A run  (major)
- Description: drops with combo, chests and loot cards, evolutions, powerups, hazards, goals, saves, levels, finale at level 30.
- Config: `Run.LOOT_SLOTS`, `Run.HOP_COOLDOWN`; everything else in the catalog.
- Tests: `test_run.gd` (15 tests, one per rule). Not covered: exact odds of rarities.
- Changes:
  - v0.2.0: added.

## Feature: Upgrades, ascending, challenges, hats  (major)
- Description: the meta game and its save file with backup.
- Config: save at `user://slime.json`, backup `.bak`.
- Tests: `test_profile.gd` (buying, limits, ascending, save round trip, damaged save, edited save, completion), `test_progress.gd` (first runs are short, upgrades and perks make them longer, first upgrade affordable after two runs, every challenge can be won).
- Changes:
  - v0.2.0: added.

## Feature: Screens  (major)
- Description: title, run with HUD, chest cards, kitchen with four tabs, pause and settings.
- Related minor features: mouse, keyboard and gamepad stick; pause when the window loses focus; screen shake off switch; fullscreen; sound and music volume; erase progress.
- Tests: `test_game.gd` drives the real scene (first play, run to kitchen to run, chest, pause and give up, every tab, every event). `scripts/run_tests.sh` also starts and quits the real game (regression: it crashed on quit).
- Checked by hand: every screen with `tools/capture.gd`; frame rate with its `perf` shot. Text must be animated by scaling, not by font size: resizing froze a 4K screen for over a second. Not covered: sound quality, gamepad on real hardware, gamepad in menus (not supported yet).
- Changes:
  - v0.2.0: added.

## Feature: Balance report  (major, tooling, not shipped)
- Description: `scripts/balance.sh` lets scripted players play from an empty save to 100% and prints the pace.
- Config: `seed`, `delay` and `noise` (skill), `wall` (real seconds allowed), `verbose=1`.
- Tests: `test_progress.gd` uses the same player. Results are in ARCHITECTURE.md "Tuning".
- Changes:
  - v0.2.0: added.

## Feature: Release tagging  (major, tooling)
- Description: every version merged to `main` gets an annotated tag `v<VERSION>`.
- Related minor features: VERSION format check; no-op when the tag exists.
- Config: `VERSION` file; `GITHUB_SHA`; `PUSH_TAG=0` skips the push (used by tests).
- Tests: `tests/test_tag_release.sh` (new version, existing tag, malformed VERSION); run in CI. Not covered: the push to GitHub itself.
- Changes:
  - v0.1.0: added.

## Feature: Reference simulation  (major, tooling, not shipped)
- Description: Python prototype of the plate and goo simulation; source of the starting parameters and the port reference.
- Related minor features: scripted players (released, frozen, PD bot); scenario report.
- Config: parameter dictionary `P` at the top of `tools/reference_sim.py`.
- Tests: `python3 tools/reference_sim.py --check` (hands-off loss within 10 s, frozen-hand loss within 20 s, 3 seeds); run in CI. Not covered: bot survival times (reported, not asserted).
- Changes:
  - v0.1.1: added.
