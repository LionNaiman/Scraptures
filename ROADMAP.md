# Scraptures Roadmap

Last updated: 2026-12-28. Replaces the schedule in `docs/Scraptures_8_Week_Demo_Plan.md` (target was 2026-09-28).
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
| 1 | **Fixed in 2.6a and 2.6d.** No meaningful build choice: every module costs 1 and the starter has capacity 3, so all three modules fit | `resources/modules/*.tres`, `starter_scrapture.tres` |
| 2 | **Fixed in 2.6a and 2.6b.** Two of the three modules are weak: Brace has the same effect as the free Guard; Battery gives no stat and Arc Pulse (5) is weaker than Engine Ram (6) | `battle.gd`, `resources/moves/*.tres` |
| 3 | **Fixed in 2.5.** Enemies stop fighting: at half health or below they guard every turn and never attack again | `choose_enemy_action()` in `battle.gd` |
| 4 | **Fixed in 2.5.** Health only recovers after a defeat, so a win can leave the player too weak to continue | `main.gd` |
| 5 | **Fixed in 2.7.** Fast Wild is invisible in battle: it has no `battle_sprite_frames` | `fast_wild_scrapture.tres` |
| 6 | **Fixed in 3.1.** The active map is flat grass with no paths, objects, collisions or boundaries; the player can walk off it | `WorldMap.tscn` |
| 7 | **Fixed in 3.1.** The camera limits (768x512) are smaller than the view (960x540), so empty space shows | `player.tscn` |
| 8 | **Fixed in 2.8.** The final encounter is a normal Slow Wild and nothing happens after it: no ending, no restart | `main.tscn`, `main.gd` |
| 9 | **Pause and quit fixed in 2.9.** No introduction, objective text, title screen, pause or quit | `main.tscn` |
| 10 | Placeholder presentation: pink pickup squares, grey battle background and health bars, 8 px battle text, names such as "fast wild" | Screenshots |
| 11 | No audio | No audio files in the repository |
| 12 | Cannot export yet: no `export_presets.cfg`, no export templates installed | Project root, Godot data folder |

## Milestones

Each step is one branch and one reviewable change. A milestone is done only when its "Done when" line is true.

### 2. Finish the core loop

- [x] 2.4 Battle feedback
- [x] 2.5 Enemy patterns with announced heavy hits, and a repair station (problems 3 and 4). Tests pass; needs a manual playtest
- [x] 2.6 Make modules a real choice (problems 1 and 2). Also rebalance Guard: attacking through a heavy hit currently beats guarding it
  - [x] 2.6a Capacity costs, a stronger block for Brace, no duplicate modules on one Scrapture, and a slower Fast Wild. Tests pass; needs a manual playtest
  - [x] 2.6b Battle Energy and module Power ([details](#26b-battle-energy-and-module-power)). Tests pass; needs a manual playtest
  - [x] 2.6c Capture or Salvage after victory ([details](#26c-capture-or-salvage-after-victory)). Tests pass; needs a manual playtest
  - [x] 2.6d Module Weight ([details](#26d-module-weight)). Tests pass; needs a manual playtest
- [x] 2.7 Make Fast Wild visible in battle (problem 5), with its new front view. The back view is still missing, so a captured one is mirrored
- [x] 2.8 Final encounter: a boss (Armored Giant), a win state, a plain ending screen, restart. The text, name and art are placeholders until the story is decided
- [x] 2.9 A gate that opens after a set number of won battles (2 for now, one inspector setting), and a pause menu on Esc: resume, restart, fullscreen, quit. The gate condition is a placeholder until the objectives are decided

**Done when:** the player can go from start to ending and restart, no single loadout is best in every fight, and a new test covers the full route.

### 3. Build the route

- [x] 3.1 Technical base (problems 6 and 7): the PixelLab map is active, with map edges, water, ruins, car, building and trees solid. The camera is zoomed 2x and stops at the map edges. `WorldMap.tscn` is no longer used
- [ ] 3.2 Greybox the route using existing PixelLab tiles (done, tests pass); playtest pacing before decorating
- [x] 3.3 Place pickups, encounters, the repair station and the gate to the final area. A line of trees closes the rest of the way. Positions can change once the story and objectives are decided together. `tests/map_route.gd` plays the full route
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

### 3b. Game feel (decided 2026-12-28)

Smooth, breathing pixel art with a warm golden hour mood. Movement stays on the grid. Rules do not change.

- [x] 3b.1 Continuous walking with no stop between tiles, newest direction key wins, Shift to run, gliding camera, dust and shadow
- [x] 3b.2 Living world: wind, water, golden hour light, particles, breathing Scraptures, animated pickups, station and gate. Tests pass; needs a manual playtest
- [ ] Playtest and tune 3b.1 and 3b.2 with the developer before continuing
- [ ] 3b.3 Transitions into and out of battles and menus
- [ ] 3b.4 Battles played step by step: lunges, hits, effects, sliding bars, readable text, a background. This covers 4.2

**Done when:** the developer has played it and likes how it moves.

### 4. Polish, then lock scope

- [ ] 4.1 One UI theme: readable text, colored health bars, rebuilt battle and loadout layouts
- [ ] 4.2 Battle background, hit reactions, short turn pauses, battle transition
- [ ] 4.3 Module icons and pickup art; final names for all Scraptures
- [ ] 4.4 Music and sound effects, with sources and licenses recorded in `CREDITS.md`
- [ ] 4.5 Title screen and volume (pause menu, fullscreen and quit are done in 2.9)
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

### After the demo

Target **decided 2026-12-28** for both. Details are under [Feature designs](#feature-designs).

- [ ] Module durability and repair
- [ ] Scrapture fusion

## Feature designs

Added 2026-12-28 from the developer's design brief and checked against the code. 2.6b, 2.6c and 2.6d are implemented; the rest is not.

- **Decided:** confirmed by the developer.
- **Proposed:** still needs the developer's approval. The demo and after-demo targets were decided on 2026-12-28; the build order is still Proposed.

### 2.6b Battle Energy and module Power

**Goal:** attacks spend a resource, so module choices affect every turn.

**Decided**

- Every attack costs Energy.
- Each module has a signed Power value. Positive Power raises the Scrapture's maximum Energy (Battery); negative Power lowers it (for example, a Saw).
- Guard and Brace are free and restore 2 Energy.
- The Saw is not in the demo for now (2026-12-28). Its values below are kept for later.

Approved and built 2026-12-28:

- `max_energy = max(1, base_energy + sum of equipped module Power)`
- Energy starts full in every battle. Health still persists between battles.
- Restored Energy cannot exceed the maximum.
- Moves the player cannot afford are disabled in the battle UI.
- Enemies ignore Energy in the demo.
- Use "Energy" in code and UI, to avoid confusion with Attachment Capacity.

Starting values, with every Scrapture's `base_energy` 4:

| Module | Power |
| --- | --- |
| Engine | -1 |
| Battery | +3 |
| Armor Plate | 0 |
| Saw (later) | -2 |

| Move | Energy cost | Damage |
| --- | --- | --- |
| Basic Attack | 1 | 4 |
| Arc Pulse | 2 | 6 |
| Engine Ram | 3 | 8 |
| Saw attack (later) | 4 | 9 |
| Guard / Brace | 0 | None; restores 2 Energy |

**Notes**

- Engine Ram went from 6 to 8 damage and Arc Pulse from 5 to 6. In a simulation of perfect play with the first values, the Engine alone was no better than no modules against Slow Wild.
- A Starter with only the Saw would have 2 maximum Energy, so it could never use the 4-cost Saw attack. Fix this before adding the Saw.
- Brace blocks 75% and Guard 50%, and both restore 2 Energy. Brace is always the better one; that is the reward for equipping Armor Plate.

**Acceptance criteria**

- [x] Equipping and unequipping modules updates maximum Energy correctly
- [x] Attacks spend the right amount, and unaffordable attacks cannot be used by button or by keyboard
- [x] Guard and Brace restore Energy up to the maximum
- [x] A player at 0 Energy can always recover, so there is no dead end
- [x] The battle UI shows current and maximum Energy and each move's cost

**Evidence:** `tests/battle_energy.gd`.

### 2.6c Capture or Salvage after victory

**Goal:** a meaningful choice after each win.

**Decided and built 2026-12-28**

- After beating a wild Scrapture, the player chooses to capture it or salvage it. This replaced mid-battle capture.
- **Capture:** it joins the party with a quarter of its Health.
- **Salvage:** the player gets the module named on the button. Fast Wild gives an Engine, Slow Wild an Armor Plate.
- One Scrapture cannot equip two of the same module, so spare copies go on other Scraptures.
- A Scrapture without a `salvage_module` gives no choice. Leave it empty for the boss in 2.8.

**Acceptance criteria**

- [x] Victory against a wild Scrapture presents both options, and exactly one can be chosen
- [x] Capture adds one Scrapture to the party, able to fight
- [x] Salvage adds the shown reward to the inventory
- [x] Rewards cannot be duplicated, and control returns to exploration afterward
- [x] The final encounter does not offer the choice

**Evidence:** `tests/victory_choice.gd`.

### 2.6d Module Weight

**Goal:** make heavy builds a tradeoff.

**Built 2026-12-28**

- Every point of Weight above a Scrapture's `carry_limit` reduces Speed by 1. Weight never blocks equipping.
- Weight: Engine 2, Battery 1, Armor Plate 3. Carry limit: Starter 3, Fast Wild 2, Slow Wild 5.

| Starter pair | Weight | Speed | First against Fast Wild (6) |
| --- | --- | --- | --- |
| Engine + Battery | 3 | 7 | Starter |
| Engine + Armor Plate | 5 | 5 | Fast Wild |
| Battery + Armor Plate | 4 | 4 | Fast Wild |

**Acceptance criteria**

- [x] Final Speed includes the Weight penalty and determines turn order
- [x] The loadout screen shows Weight, the carry limit and the resulting Speed
- [x] In at least one demo fight, Weight changes who acts first

**Evidence:** `tests/module_weight.gd`.

### Module durability and repair (after the demo)

**Decided**

- Modules have their own health and can break after several battles.
- Broken modules can be repaired, not lost forever (2026-12-28).

**Proposed**

- Modules wear down with each battle. At 0 durability a module is **Broken**: no stat bonuses and no granted move.
- Repairs cost Scrap. A Broken module can also be dismantled for Scrap.
- Salvaging Scraptures becomes a source of Scrap.

**Depends on:** separate runtime state for each owned module. The code confirms this is missing: the inventory and `equipped_modules` hold shared `ModuleDefinition` resources, so two Batteries would share the same wear. Scrap is also new; the current `scrap_count` only counts module pickups.

**Why later:** a 15-20 minute demo has too few battles for wear to matter.

### Scrapture fusion (after the demo)

**Decided**

- The player can fuse two Scraptures into a stronger one. Both originals are lost.
- The result is a completely new Scrapture, not an upgraded version of one of them (2026-12-28).

**Proposed**

- A short list of fixed recipes: only chosen pairs can fuse, and each has its own result.
- Equipped modules return to the inventory.
- A clear confirmation is shown, because fusion cannot be undone.

**Depends on:** a definition and full art set for every result, and a recipe format.

**Why later:** the demo has only a Starter and two wild species. Every result needs its own art, so the recipe list must stay small.

## Design decisions

| Decision | Recommendation (open unless marked decided) |
| --- | --- |
| Module costs | **Decided 2026-12-28:** every module costs 1 and the Starter's capacity is 2, so it carries two of the three. Replaces the 2026-12-27 costs |
| Guard and Brace | **Decided 2026-12-28:** Guard blocks 50% of the damage, Brace 75% |
| Fast Wild Speed | **Decided 2026-12-28:** 6 instead of 8, so modules can change who acts first |
| Module identity | Engine: act first and hit hard. Battery: ignores guard. Armor Plate: Brace blocks more than Guard (done in 2.6a) |
| Enemy behavior | **Decided 2026-12-27:** each species gets a readable pattern: Fast Wild attacks often, Slow Wild alternates guard and heavy hits |
| Healing | **Decided 2026-12-27:** a repair station on the route, which also teaches loadout changes |
| Boss | **Decided 2026-12-28:** a giant armored turtle. 28 Health, Speed 3, repeats attack, guard, announced heavy hit. In simulation every module pair wins by blocking heavy hits, and a Starter without modules cannot win. Careless attacking loses with Engine + Battery; Armor Plate pairs survive it |
| Story and objectives | **Decided 2026-12-28:** the developer and the AI work these out together before introduction and objective text (3.4) are built |
| Save system | None for the friends build; reconsider for Steam |

## Out of scope for the demo

Multiplayer, breeding, procedural maps, type charts, leveling, shops, more than one area, more than three regular species plus the boss. Also after the demo: module durability, Scrapture fusion and the Saw.

## Working with AI

1. **Before a big change:** the AI explains what changes, why, and the alternatives. The developer decides.
2. **During:** one small branch per step, with tests for rule changes.
3. **After:** a short explanation of how it works and which files matter; the developer plays the result.
4. **Before merging:** the developer can explain the change in their own words. If not, ask for a walkthrough first.

A big change is anything that affects game rules, scene structure, data formats, saved state or scope.
