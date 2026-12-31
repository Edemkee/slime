# Plan

This plan is written so that a fresh session (for example Claude Opus 5.5) with no memory of earlier chats can pick up the next item and finish it. Everything needed is in this repository.

## 1. How to work this plan

**At the start of every session**

1. Read `CLAUDE.md`, this file, `CHANGELOG.md`, `GAME_DESIGN_DOCUMENT.md` (GDD), `ARCHITECTURE.md`, `FEATURES.md`. If the dev-workflow skill is available, follow it; this section agrees with it.
2. Check `VERSION`, the latest tag, and open PRs. If an earlier PR is still unmerged, tell the user before starting new work.
3. Tell the user in 2-3 sentences where the project stands and which item you are taking.

**Choosing the item**

- Take the item that is `in progress`. If none, take the lowest-numbered `open` item in the Scheduled table whose "Depends on" items are all `done`.
- Items marked **Human** in the "Who" column cannot be completed by you. Prepare what the spec says, then stop and ask the user. Do not start items that depend on an unfinished Human item.
- Do not start Ideas (section 5) unless the user asks.

**Doing the item**

- One item = one branch (`feature/<short-name>` or `fix/<short-name>`) = one pull request against `main`. Open the PR yourself and give the user the link.
- In that PR: set the item to `in progress` when you start and to `done` (with the version in Notes) in the final commit.
- Each item's spec in section 4 lists **Build**, **Accept** and **Tests**. The item is done only when every Accept line is true and the general checklist below passes.
- Build only what the spec says. If you think of something extra, check sections 3 and 5 for an item it overlaps and add a note there; otherwise add a new Ideas row. Never renumber or reuse item numbers.
- One version bump per PR: feature items raise MINOR, fixes/tuning/docs raise PATCH. Never raise MAJOR unless the user explicitly asks.

**Rules that prevent the usual mistakes**

- **You cannot judge how the game feels.** Never claim something "feels good". Use the measurable proxies (tests, balance report, frame rate) and leave feel to the user.
- **Never weaken a test, an invariant threshold or an Accept line to make it pass.** Change the implementation or the tunable parameters. If that fails after a real attempt, stop and tell the user what you tried.
- **Numbers may be tuned.** You may change tunables (in `src/game/catalog.gd` and `SimParams`) to meet Accept lines. Record every change in the tuning table in ARCHITECTURE.md with the reason.
- **Verify facts that change over time before relying on them**: current Godot 4.7.x patch version, the GUT release that supports it, GitHub Action versions, GodotSteam release, butler usage, Steam and itch.io requirements. Look them up; do not trust memory. Record what you pinned in `CLAUDE.md`.
- **The simulation stays pure** (ARCHITECTURE.md "Rules"). No scene-tree, rendering, input or time calls inside `src/sim/`.
- **No secrets in the repo.** Store credentials go into GitHub Actions secrets, which only the user can create.
- **Stop and ask the user** when: a GDD section 7 question blocks you; something needs an account, money, credentials or a repository setting; an Accept line cannot be met; or two documents contradict each other.

**Running Godot and tests**

- `scripts/get_godot.sh` downloads the pinned Godot build for Linux; `scripts/run_tests.sh` runs all tests headless; `scripts/balance.sh` checks the pacing after any change to numbers; `tools/capture.gd` takes screenshots.
- If the session cannot download Godot, push the branch and read the CI result with `gh api repos/Edemkee/slime/actions/runs`. Never mark an item done while CI is red.
- For anything visual: check it if the session can (a screenshot through a virtual display, or opening the playtest build from item 8 in a browser tool). If it cannot, say so in the PR and list exactly what the user should look at.

**General checklist for every PR**

- [ ] Every Accept line of the item is true; tests added or updated and passing locally or in CI
- [ ] Every bug found on the way has a regression test
- [ ] Staged diff reviewed for secrets
- [ ] `PLAN.md` and `CHANGELOG.md` updated; `FEATURES.md`, `ARCHITECTURE.md`, GDD, `CLAUDE.md` updated where the change touches them
- [ ] `VERSION` (and the Godot project version once it exists) bumped once
- [ ] PR opened; description says what changed, why, how it was tested, the version and bump kind; no Claude session link
- [ ] Reply to the user contains the PR link, what to look at, and what comes next

## 2. What the human must do, and when

| When | Action |
|---|---|
| Now | Play v0.2.0 and say what is fun, too hard, too easy or annoying (item 12) |
| Before item 8 | Repository Settings -> Pages -> Source: "GitHub Actions" |
| Before item 30 | Create the itch.io project page; add `BUTLER_API_KEY` as an Actions secret |
| Before item 31 | Steamworks partner account, app fee, app ID; create achievements and leaderboards in Steamworks |
| Item 33 | Approve store text and images; submit page and build for Valve review |
| Item 34 | Final release decision; say explicitly if this should be version 1.0.0 |

## 3. Scheduled items

States: `open`, `in progress`, `rejected`, `done`. "Who": AI = a session can finish it; Human = needs the user.

On 2026-12-31 the user asked for the whole game at once instead of item by item, with a new incremental design. Items 4-27 were built or replaced by that in v0.2.0.

| # | Item | State | Depends on | Who | Notes |
|---|------|-------|------------|-----|-------|
| 1 | Repo setup: docs, VERSION, .gitignore, tag-release, CI | done | - | AI | v0.1.0 |
| 2 | Design round 2, reference simulation, executable plan | done | 1 | AI | v0.1.1, v0.1.2 |
| 3 | Answer open design questions | done | - | Human | Settled by the 2026-12-31 brief; what is left is in GDD section 7 |
| 4-7 | Project skeleton, plate, goo, first playable | done | 1 | AI | v0.2.0 |
| 9-10 | Difficulty ramp, scripted players, difficulty report | done | 6 | AI | v0.2.0: `scripts/balance.sh` |
| 11 | Live tuning panel | rejected | - | AI | The balance report does the job |
| 13-18 | Run states, scoring, HUD, save, pickups, powerups | done | 7 | AI | v0.2.0 |
| 19-20 | Prestige awards and shop | done | 16 | AI | v0.2.0 as Royal Jelly perks and the kitchen |
| 21 | Mid-run events | done | 18 | AI | v0.2.0 as goals and hazards |
| 23-25 | Slime look, art, particles, audio | done | 7 | AI | v0.2.0 |
| 26 | Menus, settings, first-run hint | done | 15 | AI | v0.2.0; translatable strings moved to item 54 |
| 27 | Keyboard and gamepad | done | 13 | AI | v0.2.0 for play; gamepad in menus moved to item 55 |
| 51-52 | Challenges | done | 19 | AI | v0.2.0 as 12 challenges with permanent prizes |
| 12 | **Fun gate**: user plays v0.2.0 | open | - | Human | Next. Replaces the separate gates 22 and 28 where possible |
| 53 | Balance and feel changes from the user's play | open | 12 | AI | Run `scripts/balance.sh` before and after |
| 29 | Release builds: export presets and CI build on tag | open | 12 | AI | Export templates are not installed on the PC yet; a standalone .exe needs them |
| 8 | Browser build deployed to GitHub Pages on every merge | open | 29 | AI | Human step first, see section 2. Check the speed of the physics in a browser |
| 22 | **Content gate**: costs and goals re-tuned after real play | open | 53 | Human |  |
| 28 | **Presentation gate**: user reviews look, sound, menus | open | 53 | Human |  |
| 54 | Translatable strings | open | 28 | AI | All text through `tr()`; English only for now |
| 55 | Gamepad in menus and cards | open | 28 | AI | Needed for Steam Deck |
| 30 | itch.io release | open | 29 | AI | Human steps first, see section 2 |
| 31 | PlatformService and Steam integration | open | 29 | AI | Human steps first, see section 2 |
| 32 | Steam Deck pass | open | 31, 55 | AI |  |
| 33 | Steam store page, images, trailer, build upload | open | 31 | Human | AI prepares text, screenshots, upload script |
| 34 | **Release gate** | open | 30, 32, 33 | Human |  |
| 56 | Decide whether to keep `tools/reference_sim.py` | open | 12 | Human | The game's own simulation has replaced it; its check still runs in CI |

## 4. Item specs

Only for items that are still open. "Reference" for all numbers is `src/game/catalog.gd`.

### 12. Fun gate (Human)
- The user plays from an empty save. Ask: when did it get boring or unfair, was the plate easy to control, did chests come too often, how long until the first ascend?

### 8. Browser build on GitHub Pages
- **Build**: web export preset (threads off) and a workflow that deploys it on every push to `main`.
- **Accept**: the game loads and plays at the Pages URL at 60 fps on a normal laptop; the URL is in `README.md`; presets contain no credentials.
- **Bump**: minor.

### 28. Presentation gate (Human)
- **Prepare**: a list of what changed since the fun gate; ask about readability, charm of the goo, audio mix, menu clarity.

### 29. Release builds
- **Build**: export presets for Web, Windows, Linux and macOS (check that no preset contains credentials); a workflow that builds all targets when a version tag is created and attaches them as workflow artifacts; in-game version label; debug tools excluded.
- **Accept**: all targets build in CI from a clean checkout; the web build still deploys to Pages; build outputs are not committed.
- **Bump**: minor.

### 30. itch.io release
- **Human first**: itch.io page and `BUTLER_API_KEY` secret (section 2).
- **Build**: workflow step that pushes each build to its butler channel (`html5`, `windows`, `linux`, `mac`) with the version from `VERSION`; page text and screenshots prepared in `store/itch/`.
- **Accept**: the key is read only from the secret and never printed; the user confirms the page plays in the browser.
- **Bump**: minor.

### 31. PlatformService and Steam integration
- **Human first**: Steamworks account, app ID, achievements and the two leaderboards created in Steamworks (section 2).
- **Build**: `src/platform/platform_service.gd` (interface), `null_platform.gd` (web and itch), `steam_platform.gd` using the current GodotSteam release for the pinned Godot version: achievements (proposal in GDD section 8), a best-level leaderboard, cloud save for the save file. Steam code is only loaded in Steam builds.
- **Accept**: the web export contains no Steam library; with Steam absent or offline the game runs normally; the app ID is not committed (`steam_appid.txt` stays ignored).
- **Tests**: GUT tests against a fake `PlatformService` for every call site.
- **Bump**: minor.

### 32. Steam Deck pass
- **Build**: check and fix 1280x800 layout, minimum text size, controller glyphs, default controller configuration, suspend/resume. Look up Valve's current Deck compatibility criteria and list each one with pass/fail in the PR.
- **Accept**: every criterion you can test is listed with its result; those needing hardware are listed for the user.
- **Bump**: minor or patch depending on the changes.

### 33. Steam store page and build upload (Human, AI prepares)
- **Prepare**: store description, feature list and tags in `store/steam/`; screenshots captured from the game at required sizes (look up the current list of required images and sizes); a SteamPipe upload script that reads credentials from the environment. The user does the uploads, images approval and submissions. Check Valve's current lead times for page and build review and tell the user.

### 34. Release gate (Human)
- **Prepare**: a release checklist in the PR: all gates passed, all store builds from the same tag, CHANGELOG reads well as patch notes, credits complete, save data survives an update from the previous version. Ask whether this release is 1.0.0.

## 5. Ideas (unscheduled) and rejected

| # | Item | State | Notes |
|---|------|-------|-------|
| 35 | Daily challenge with a fixed seed | open | Cheap because the sim is seeded |
| 36 | Replay or ghost of the best run | open | Record `SimInput` per tick; exact playback is only guaranteed on the same platform |
| 37 | Hazards | done | v0.2.0: chili, fly, bomb, meatball |
| 38 | Challenge kits: harder plates with a score multiplier | rejected | Superseded: built as challenge modifiers in item 51 |
| 39 | Cosmetics | done | v0.2.0 as hats earned by level |
| 40 | Mobile store release | open | Touch already works in the web build |
| 41 | Steam demo / festival build | open | The web build already serves as a demo on itch.io |
| 42 | Small always-on-top "desk toy" window mode | open | |
| 43 | Cosmetic drips from goo overhanging the rim | open | Visual only; could fold into item 24 |
| 44 | Save export/import as a text code | open | Helps browser players whose storage gets cleared |
| 45 | Pick one of three bonuses | done | v0.2.0, inside the run: chest cards |
| 46 | 3D plate with two-axis tilt | rejected | Much larger scope; side-on reads better. |
| 47 | Goo built from engine rigid bodies and joints | rejected | Jittery, hard to tune, not deterministic |
| 48 | Goo loses mass through drips, mass acts as health | rejected | Brief says falling off is the loss; a gradual loss blurs it |
| 49 | Online leaderboard shared by itch.io and Steam | rejected | Needs a server and cheat protection; Steam leaderboards cover Steam |
| 50 | Goo that splits into several blobs | rejected | Large simulation cost for unclear gain; revisit only after release |
| 57 | Endless mode after the finale with its own record | open | Runs already continue past level 30, but get steep fast |
