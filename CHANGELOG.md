# Changelog

## v0.2.0 - 2026-12-31
### Added
- The complete game: tilt the plate with the mouse, eat drops, survive as the slime gets more restless
- 19 upgrades bought with Drops, ascending for Royal Jelly, 12 permanent perks
- Chests with a choice of loot (14 kinds, 4 rarities, 6 evolutions), 6 powerups, 4 hazards, 7 goals that pop up during a run
- 12 challenges with permanent prizes, 8 hats, 6 kitchens, a finale at level 30
- All art rendered with Blender, all sound and music synthesized
- Scripted players that play the whole game to 100% to check the pacing; automated tests, also in CI
- `play.cmd` to start the game on Windows
### Changed
- Design: from a score attack with a three-minute cap to an incremental game with short first runs
- The plate follows the mouse instead of being grabbed and dragged

## v0.1.2 - 2026-11-14
### Changed
- Design: "endgame bonuses" are now prestige awards earned across sessions (working assumption: a Drops currency), replacing best-score unlock thresholds
- Design: two modes, Freeplay with optional challenge modifiers and a Challenge level ladder
- Plan: items 19 and 20 rewritten for prestige awards and the shop; new items 51 (challenge modifiers) and 52 (challenge levels)

## v0.1.1 - 2026-11-14
### Added
- Reference simulation prototype (tools/reference_sim.py) with a design-invariant check in CI
- Simulation spec, parameter table, layout and testing strategy in ARCHITECTURE.md
- Design round 2: heat as the single difficulty ramp and timer, hang-time and close-call bonuses, alternate inputs, mid-run events, achievements list
### Changed
- PLAN.md restructured into self-contained work items with acceptance criteria, dependencies and human gates
- Goo defaults and difficulty ramp replaced with values measured in the prototype

## v0.1.0 - 2026-11-14
### Added
- Game design document and milestone plan
- Architecture, features and decision documents
- Godot-ready .gitignore and .env.example
- Automatic release tagging from VERSION, with tests and CI
