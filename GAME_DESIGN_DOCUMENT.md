# Slime Balance - Game Design Document

Numbers live in `src/game/catalog.gd`; this document says what they are for.

## 1. Vision

- **Pitch**: a slime sits on a plate and cannot sit still. Keep it there a little longer than last time.
- **Genre**: incremental physics arcade, with loot choices inside a run in the spirit of Vampire Survivors.
- **Session**: first runs last about 25 seconds, late ones 3 to 5 minutes. One click to go again.
- **Whole game**: 100% in at most 4 hours of play.
- **Platforms**: itch.io (browser and downloads) and Steam. Built and tested on Windows so far.
- **Pillars**
  1. *Always falling*: there is never a safe position.
  2. *The slime is the star*: soft, glossy, expressive, readable.
  3. *Every run pays*: each fall buys something that makes the next run better.

## 2. Loops

1. **Seconds**: tilt the plate, slide to drops, keep the combo, dodge hazards.
2. **A run**: drops fill the chest meter; chests let you pick one of three loot cards; goals pay extra chests; every 10 seconds is a level and the slime gets more restless until it falls.
3. **Between runs**: spend Drops on upgrades in the kitchen.
4. **When stuck**: ascend. Upgrades and Drops reset, Royal Jelly buys permanent perks, and the old level comes back much faster.
5. **On the side**: challenges with a rule and a target level give permanent prizes; hats for reaching levels.

## 3. Mechanics

- **Control**: the plate's tilt follows the mouse's horizontal position. The plate is still a physical thing: the slime's weight pushes it and it lags a little. Keyboard and gamepad stick work too.
- **No safe spot**: the plate is slightly crowned, the slime only has viscous grip and wobbles by itself. A level plate always loses (tested).
- **Hop**: an early upgrade. Click to bounce the slime, to catch high drops or jump a meatball.
- **Difficulty**: wobble grows by a fixed amount per level and grip falls slowly. Grip, calm and plate width push back. Past level 30 it gets steep.
- **Falling** ends the run unless a save is left. Saves put the slime back with a short protection.
- **Drops and combo**: eating without a pause raises a multiplier up to a cap.
- **Hazards**: chili (slippery), fly (steals drops; squash it), bomb (shoves), meatball (heavy, rolls).
- **Goals** on every second level: hold the light, eat stars, touch both rims, hang time, flies, wind, no chili. They pay a chest.
- **Powerups** (unlocked one by one): Deep Freeze, Rim Guard, Mega Magnet, Feeding Frenzy, Slow Motion, Star Slime.
- **Loot**: 14 kinds, four rarities, six slots per run so each pick matters. With the Recipe Book perk, maxed loot plus its partner evolves (6 evolutions).
- **Finale**: finishing level 30 serves the Grand Banquet.

## 4. Pacing targets

| Moment | Target | Scripted players, v0.2.0 |
|---|---|---|
| First run | 20-25 s | median 24-27 s, 60 runs per skill level |
| First ascend | 20-40 min | 13-41 min |
| Level 30 first reached | about 2 h | 1.4-2.3 h |
| 100% | under 4 h | 2.6-3.5 h in 14 games at three skill levels |

Scripted players are not people. The user's own play decides (PLAN item 12).

## 5. Look and sound

- 2D side view, everything pre-rendered in Blender: rounded toy-like shapes, a different kitchen every five levels. The slime is drawn live from the physics.
- Three layers of music; more join as the slime gets harder to hold. Wet, short, funny effects.
- Screen shake can be turned off. Nothing is shown by colour alone.

## 6. Rules for new content

- Stats multiply between sources and add inside one source, so new items stay in proportion.
- Challenges must be winnable by the scripted player with everything unlocked (tested).
- After any change to numbers, run `scripts/balance.sh`; no skill level may need more than 4 hours.

## 7. Open questions (for the user)

1. Business model: free on itch.io and a small price on Steam, or free on both?
2. Should there be an endless mode with its own record after the finale (PLAN item 57)?

## 8. Achievements (Steam, proposal)

First Splat - Chest Opener - Ascended - Served (level 30) - Evolved - All Six Recipes - Challenge Accepted (first) - Head Chef (all) - Full Combo - Hat Rack (all hats) - 100%.

## 9. Design decision log

| Date | Decision | Reason |
|---|---|---|
| 2026-12-31 | Incremental game: short first runs, upgrades with Drops, ascending for Royal Jelly, permanent perks | User brief; replaces the score attack with a three-minute cap |
| 2026-12-31 | The plate follows the mouse; no grabbing | User brief: the mouse controls the plate, physics controls the goo |
| 2026-12-31 | Chests with a choice of loot during the run, evolutions, powerups, goals | User brief: loot like Vampire Survivors, fun challenges |
| 2026-12-31 | 100% in at most 4 hours | User brief |
| 2026-12-31 | Six loot slots and a chest meter that slows down | Without limits every run ended with all loot maxed and a chest every 8 seconds |
| 2026-12-31 | Challenges open after the first ascend and give permanent prizes | They need some perks to be fair, and reward trying them |
| 2026-12-31 | No heat cap, kit slots, stars or split leaderboards | Belonged to the earlier score-attack design |
| 2026-11-14 | "Endgame bonuses" are prestige awards: permanent, earned across sessions, making challenges easier | User clarification |
| 2026-11-14 | Two modes: Freeplay with optional challenge modifiers, and a Challenge level ladder | User: challenges via levels or freeplay with modifiers |
| 2026-11-14 | Unlock method left open; a Drops currency is the working assumption, with the unlock rule kept as data | User has not decided; development must not block on it |
| 2026-11-14 | Best-score unlock thresholds dropped | Replaced by prestige awards |
| 2026-11-14 | Goo rests as a puddle with zero shape stiffness; Firm Up adds stiffness so it balls up | Prototype: any constant stiffness made a rigid ball, not a gel |
| 2026-11-14 | Invariant thresholds set to 10 s (hands off) and 20 s (frozen hand) at heat 0 | Prototype measures 3 s and 5-6.5 s across kits; thresholds leave room for tuning |
| 2026-11-14 | Starting ramp: grip 2.0 -> 0.1, wobble 1.0 -> 9.0, size 1.0 -> 1.5 | Prototype: the first, gentler ramp let even a slow scripted player reach the cap |
| 2026-11-14 | Heat is the single ramp, the timer and the goo's colour | One readable idea replaces three hidden curves; gives the cap a fiction (boil-off) |
| 2026-11-14 | Style bonuses: hang time and close call added to edge rider | Rewards the toss and recoveries; gives experts more to chase than time |
| 2026-11-14 | Gamepad triggers, keyboard and toggle-grab are scheduled, not ideas | Steam Deck and accessibility need them |
| 2026-11-14 | Three human play gates (fun, content, presentation) before release | An AI session can measure the game but cannot judge how it feels |
| 2026-11-14 | Mid-run events designed but built only if still wanted after the fun gate | Avoid piling content on an unproven core |
| 2026-11-14 | 2D side-on view, one tilt axis | Matches the brief's gravity and drag description; small scope; same controls on mouse and touch |
| 2026-11-14 | Plate on a free pivot, crowned surface, viscous-only goo grip | Guarantees no stable point by construction |
| 2026-11-14 | Grab-and-drag applies a spring force, not a direct angle | Plate must obey physics; gives weight, leverage and the toss skill |
| 2026-11-14 | Hard session cap at 3:00 with a perfect-run bonus (assumed) | Brief requires a maximum session length |
| 2026-11-14 | Unlocks at best-score thresholds; three kit slots | Brief: endgame bonuses that ease plate shape, plate properties, goo properties |
| 2026-11-14 | Split leaderboards: Classic and Open | Easier kits would otherwise make scores incomparable |
