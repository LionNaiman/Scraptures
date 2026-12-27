# Scraptures Roadmap

Last updated: 2026-12-27. Replaces the schedule in `docs/Scraptures_8_Week_Demo_Plan.md` (target was 2026-09-28).
The vision, scope limits and coding standards in `AGENTS.md` still apply.

## Targets

| Release | Target | Status |
| --- | --- | --- |
| Friends build (Windows zip) | End of February 2027 | Confirmed 2026-12-27 |
| Steam page public ("Coming Soon") | Before April 25, 2027 | Confirmed 2026-12-27 |
| Public Steam demo | Steam Next Fest, June 14-21, 2027 | Confirmed 2026-12-27 |

## Where the game stands

Checked on branch `milestone/2.4-battle-feedback`, including its uncommitted changes, with Godot 4.7.1.
All 7 scripts in `tests/` pass. The main scene was also run and screenshotted.
No full manual playthrough has been done.

### Working

- Grid movement and animated player
- Module pickups, inventory, equip/unequip, Attachment Capacity check
- Battles: turn order by speed, guard, module moves, capture, victory, defeat and recovery
- Captured Scraptures join the party and can be selected for battle
- Battle and party UI stay in sync with health and equipment

### Broken or missing

| # | Problem | Evidence |
| --- | --- | --- |
| 1 | No meaningful build choice: every module costs 1 and the starter has capacity 3, so all three modules fit | `resources/modules/*.tres`, `starter_scrapture.tres` |
| 2 | Two of the three modules are weak: Brace has the same effect as the free Guard; Battery gives no stat and Arc Pulse (5) is weaker than Engine Ram (6) | `battle.gd`, `resources/moves/*.tres` |
| 3 | **Fixed in 2.5.** Enemies stop fighting: at half health or below they guard every turn and never attack again | `choose_enemy_action()` in `battle.gd` |
| 4 | **Fixed in 2.5.** Health only recovers after a defeat, so a win can leave the player too weak to continue | `main.gd` |
| 5 | Fast Wild is invisible in battle: it has no `battle_sprite_frames` | `fast_wild_scrapture.tres` |
| 6 | The active map is flat grass with no paths, objects, collisions or boundaries; the player can walk off it | `WorldMap.tscn` |
| 7 | The camera limits (768x512) are smaller than the view (960x540), so empty space shows | `player.tscn` |
| 8 | The final encounter is a normal Slow Wild and nothing happens after it: no ending, no restart | `main.tscn`, `main.gd` |
| 9 | No introduction, objective text, title screen, pause or quit | `main.tscn` |
| 10 | Placeholder presentation: pink pickup squares, grey battle background and health bars, 8 px battle text, names such as "fast wild" | Screenshots |
| 11 | No audio | No audio files in the repository |
| 12 | Cannot export yet: no `export_presets.cfg`, no export templates installed | Project root, Godot data folder |

## Milestones

Each step is one branch and one reviewable change. A milestone is done only when its "Done when" line is true.

### 2. Finish the core loop

- [x] 2.4 Battle feedback
- [x] 2.5 Enemy patterns with announced heavy hits, and a repair station (problems 3 and 4). Tests pass; needs a manual playtest
- [ ] 2.6 Make modules a real choice (problems 1 and 2): costs, stats, a distinct effect for Brace. Also rebalance Guard: attacking through a heavy hit currently beats guarding it
- [ ] 2.7 Make Fast Wild visible in battle (problem 5)
- [ ] 2.8 Final encounter: a distinct boss definition, a win state, an ending screen, restart

**Done when:** the player can go from start to ending and restart, no single loadout is best in every fight, and a new test covers the full route.

### 3. Build the route

- [ ] 3.1 Technical base: map boundaries, collisions, camera limits (problems 6 and 7)
- [ ] 3.2 Greybox the route using existing PixelLab tiles; playtest pacing before decorating
- [ ] 3.3 Place pickups, encounters and the gate to the final area
- [ ] 3.4 Introduction, current objective and control hints (problem 9)
- [ ] 3.5 Decorate, set Y-sorting, check for places to get stuck or skip ahead

Proposed route:

1. **Camp:** meet the starter, learn movement
2. **Scrap field:** find the Engine, learn to equip
3. **Fast Wild meadow:** first battle and capture
4. **Fork:** Battery on one side, Armor Plate on the other; Slow Wild nearby
5. **Repair station:** heal and change the loadout
6. **Gate and boss:** a fight that rewards a considered loadout

**Done when:** a new player finishes the route without help in roughly 15-20 minutes.

### 4. Polish, then lock scope

- [ ] 4.1 One UI theme: readable text, colored health bars, rebuilt battle and loadout layouts
- [ ] 4.2 Battle background, hit reactions, short turn pauses, battle transition
- [ ] 4.3 Module icons and pickup art; final names for all Scraptures
- [ ] 4.4 Music and sound effects, with sources and licenses recorded in `CREDITS.md`
- [ ] 4.5 Title screen, pause menu, volume, windowed/fullscreen, quit
- [ ] 4.6 Remove debug prints and unused prototype files

**Done when:** no placeholder is visible anywhere on the route. After this, only fixes go in.

### 5. Friends build

- [ ] 5.1 Install export templates, add a Windows preset, exclude `addons/ai_autonomous_agent`, tests and docs
- [ ] 5.2 Do a trial export early, right after milestone 2, to find export problems while they are cheap
- [ ] 5.3 Full playthroughs of the exported build, including on a second PC
- [ ] 5.4 Send to 3-5 friends with short instructions and a feedback form
- [ ] 5.5 Fix in this order: crashes and dead ends, confusion, balance, polish

Ask friends: Where were you stuck? Did you change modules, and why? Which fight was best? How long did it take? Would you play more?

**Done when:** at least 3 people finish without help and no known crash or dead end remains.

### 6. Steam demo

- [ ] 6.1 Decide whether to continue, based on friends' feedback
- [ ] 6.2 Steamworks account and app fee (US$100)
- [ ] 6.3 Confirm rights to all art and audio, including PixelLab terms; complete the AI-content disclosure
- [ ] 6.4 Capsule art, screenshots, trailer, description
- [ ] 6.5 Base game "Coming Soon" page, then the demo build and its review
- [ ] 6.6 Register for Next Fest by April 25, 2027; demo live before June 14, 2027

Steam constraints (confirm in Steamworks before committing to dates):

- A demo released before its game needs the base game's page prepared as "Coming Soon"
- That page must be public at least two weeks before a release; store review typically takes 3-5 business days
- Valve's pages disagree on the wait after paying the fee: 21 or 30 days. Plan for 30
- AI-made art, audio and text that players see or hear must be disclosed. Coding tools are reportedly not the focus; this came from secondary sources

**Done when:** the developer approves the release. Paying, submitting and publishing always need explicit approval.

## Design decisions

| Decision | Recommendation (open unless marked decided) |
| --- | --- |
| Module costs | **Decided 2026-12-27:** Engine 2, Battery 2, Armor Plate 1, starter capacity 3, so Engine and Battery cannot be combined |
| Module identity | Engine: act first and hit hard. Battery: ignores guard. Armor Plate: Brace blocks more than Guard |
| Enemy behavior | **Decided 2026-12-27:** each species gets a readable pattern: Fast Wild attacks often, Slow Wild alternates guard and heavy hits |
| Healing | **Decided 2026-12-27:** a repair station on the route, which also teaches loadout changes |
| Boss | A larger, modified Scrapture with its own equipped modules, showing the main idea of the game |
| Save system | None for the friends build; reconsider for Steam |

## Out of scope for the demo

Multiplayer, breeding, procedural maps, type charts, leveling, shops, more than one area, more than three regular species plus the boss.

## Working with AI

1. **Before a big change:** the AI explains what changes, why, and the alternatives. The developer decides.
2. **During:** one small branch per step, with tests for rule changes.
3. **After:** a short explanation of how it works and which files matter; the developer plays the result.
4. **Before merging:** the developer can explain the change in their own words. If not, ask for a walkthrough first.

A big change is anything that affects game rules, scene structure, data formats, saved state or scope.
