# Architecture

## Tech

- **Engine**: Godot 4.7.2, GDScript only, Compatibility renderer, 1920x1080 base with `canvas_items` / `expand`.
- **Art**: Blender 5.3 scripts, run headless. **Sound**: `tools/gen_audio.py` (needs numpy; Blender's Python has it).
- **Tests**: GUT 9.7.1, headless, locally and in GitHub Actions.

## Components

```mermaid
flowchart TD
    Main[main.gd: states, input, 120 Hz fixed step] -->|tilt, hop| Run
    Profile[Profile: wallet, upgrades, perks, save file] -->|Stats| Run
    Catalog[Catalog: all content and numbers] --> Run
    Catalog --> Profile
    Run[Run: rules of one run] -->|SimParams| Sim[GooSim: plate and slime physics]
    Run -->|events, read only state| View[World, GooView, Fx, Sound]
    Run --> UI[Hud, Cards]
    Profile --> Kitchen[Kitchen, Menu]
    Run -->|finished run| Profile
    Bot[Pilot, BotPlayer] -->|tilt| Run
```

## Rules

- **`src/sim/` and `src/game/` are pure**: no nodes, input, time or global random calls. Same seed and same input give the same run.
- **Views read and never write.** The run queues events; the view drains them each frame.
- **All content is data in `catalog.gd`.** A new item needs code only when it brings a new stat.
- **Static caches must be cleared in `Main._exit_tree`** (`Look.clear`, `Ui.click`). Freed after the renderer, they crash the game on quit.
- **Never animate font size.** Draw at one size and scale (`Hud._str` has `zoom`): each new size makes the font redraw its letters.

## Simulation

Each tick (1/120 s, 24 ring particles, 4 iterations):
1. **Plate**: a damped spring pulls the tilt to the angle the mouse asks for; the slime's weight and things on the plate push against it. A hop moves the plate up and back.
2. **Slime**: predict, then keep skin length, keep area, optional firmness, collide with the crowned plate from above only, optional rim walls.
3. **Contact**: sliding speed along the plate decays with the grip rate. There is no static friction, so the slime never parks. The reaction turns the plate.
4. **Lost** when the slime's centre is below the lower rim plus a margin.

Firmness needs the full area (`fill` near 1): with the puddle's 0.65 the skin has slack and crumples into spikes (tested).

`tools/reference_sim.py` is the earlier Python prototype with grab control. The game's simulation started from it and has since replaced it.

## Stats

`(1 + sum of upgrades) * (1 + sum of perks and prizes) * (1 + sum of loot) * challenge modifiers`. Stats in `Catalog.ADDITIVE` just add up.

## Save file

`user://slime.json`, written to `.tmp` first and then swapped in; the previous file stays as `.bak` and is used if the main one is damaged. Unknown ids and impossible levels are dropped when loading. The screenshot tool and tests use their own files.

## Performance

At 3840x2054 on an RTX 5080: about 1,000 frames per second, worst single frame 49 ms (first use of new text). Not measured on weak hardware or in a browser. Ten simulated seconds take about 40 ms, so physics needs about 0.4% of real time on that PC.

## Tuning

| Date | Version | Change | Result with `scripts/balance.sh` |
|---|---|---|---|
| 2026-12-31 | 0.2.0 | Jelly `3 + n^1.35`, chest need +6 per chest | 41-65% after 2.2-2.5 h |
| 2026-12-31 | 0.2.0 | Jelly `4 + n^1.5`, cheaper perks, chest need +13 | 100% in 2.7-3.4 h for good and average players; weak ones up to 4.2 h |
| 2026-12-31 | 0.2.0 | Jelly `5 + 1.2 n^1.5`, chest need +18 | 100% in 2.6-3.5 h for all 14 games (reaction delay 0.22, 0.27 and 0.32 s) |

n = level minus 10. The report counts 4 s per chest card, 7 s between runs and 2.5 s per purchase as player time.

## Change log

- v0.2.0: the game. Replaces the planned structure; no modifier stack, `UnlockRule` or platform layer yet.
- v0.1.2: prestige awards, challenge modifiers and levels; `UnlockRule` interface.
- v0.1.1: simulation spec, parameter table, layout, testing strategy; reference prototype added.
- v0.1.0: initial planned architecture.
