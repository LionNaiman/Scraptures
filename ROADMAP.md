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
- [ ] 2.6 Make modules a real choice (problems 1 and 2). Also rebalance Guard: attacking through a heavy hit currently beats guarding it
  - [ ] 2.6a New capacity costs (reopened, see open question 1), module stats, a distinct effect for Brace, and no duplicate modules on one Scrapture
  - [ ] 2.6b Battle Energy and module Power ([details](#26b-battle-energy-and-module-power))
  - [ ] 2.6c Capture or Salvage after victory ([details](#26c-capture-or-salvage-after-victory))
  - [ ] 2.6d Module Weight ([details](#26d-module-weight))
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

### After the demo

Target **decided 2026-12-28** for both. Details are under [Feature designs](#feature-designs).

- [ ] Module durability and repair
- [ ] Scrapture fusion

## Feature designs

Added 2026-12-28 from the developer's design brief and checked against the code. Nothing here is implemented yet.

- **Decided:** confirmed by the developer.
- **Proposed:** still needs the developer's approval. The demo and after-demo targets were decided on 2026-12-28; the build order is still Proposed.

### 2.6b Battle Energy and module Power

**Goal:** attacks spend a resource, so module choices affect every turn.

**Decided**

- Every attack costs Energy.
- Each module has a signed Power value. Positive Power raises the Scrapture's maximum Energy (Battery); negative Power lowers it (for example, a Saw).
- Guard and Brace are free and restore 2 Energy.
- The Saw is not in the demo for now (2026-12-28). Its values below are kept for later.

**Proposed**

- `max_energy = max(1, base_energy + sum of equipped module Power)`
- Energy starts full in every battle. Health still persists between battles.
- Restored Energy cannot exceed the maximum.
- Moves the player cannot afford are disabled in the battle UI.
- Enemies ignore Energy in the demo.
- Use "Energy" in code and UI, to avoid confusion with Attachment Capacity.

Proposed starting values, with Starter `base_energy` 4:

| Module | Power |
| --- | --- |
| Engine | -1 |
| Battery | +3 |
| Armor Plate | 0 |
| Saw (later) | -2 |

| Move | Energy cost | Damage |
| --- | --- | --- |
| Basic Attack | 1 | 4 |
| Arc Pulse | 2 | 5 |
| Engine Ram | 3 | 6 |
| Saw attack (later) | 4 | 9 |
| Guard / Brace | 0 | None; restores 2 Energy |

**Code check**

- Enemies now also use Heavy Attack (6 damage, added in 2.5). Ignoring Energy still works for them.
- With these values, a Starter with only the Saw has 2 maximum Energy, so it can never use the 4-cost Saw attack. It would need the Battery too (maximum 5). Fix this before adding the Saw.
- Basic Attack gives the most damage per Energy (4, against 2.5 for Arc Pulse and 2 for Engine Ram). Check in testing that module moves are still worth using.
- Captured Scraptures can fight, so Fast Wild and Slow Wild also need a `base_energy`.
- Guard and Brace would still be identical. Brace gets its distinct effect in 2.6a.

**Acceptance criteria**

- [ ] Equipping and unequipping modules updates maximum Energy correctly
- [ ] Attacks spend the right amount, and unaffordable attacks cannot be used by button or by keyboard
- [ ] Guard and Brace restore Energy up to the maximum
- [ ] A player at 0 Energy can always recover, so there is no dead end
- [ ] The battle UI shows current and maximum Energy and each move's cost

**Depends on:** 2.6a.

**Affected files:** `scrapture_definition.gd`, `scrapture_runtime.gd`, `module_definition.gd`, `move_definition.gd`, `battle.gd`, `Battle.tscn`, `loadout_panel.gd`, the `.tres` files for modules, moves and Scraptures, a new Energy test, and existing battle tests that repeat attacks.

### 2.6c Capture or Salvage after victory

**Goal:** a meaningful choice after each win.

**Decided**

- After a battle, the player chooses to capture the Scrapture or dismantle it for parts.
- This replaces the current mid-battle capture, which works at or below 30% enemy Health (2026-12-28).
- One Scrapture cannot equip two of the same module (2026-12-28).

**Proposed**

- The choice appears only after a victory against a wild Scrapture.
- **Capture:** it joins the party with low Health.
- **Salvage:** the player receives a module it carried. The reward is shown before choosing.

**Code check**

- Wild Scraptures carry no modules today, so each species needs a defined salvage reward.
- A beaten enemy has 0 Health, and a Scrapture with 0 Health cannot be selected to fight. Capture must set its Health to at least 1.
- Salvage can give duplicate modules, and nothing in the code stops equipping two of the same kind yet. 2.6a adds that rule; spare copies can go on other Scraptures.
- Replacing mid-battle capture removes the Capture button and its key, and changes most battle tests.

**Acceptance criteria**

- [ ] Victory against a wild Scrapture presents both options, and exactly one can be chosen
- [ ] Capture adds one Scrapture to the party, able to fight
- [ ] Salvage adds the shown reward to the inventory
- [ ] Rewards cannot be duplicated, and control returns to exploration afterward
- [ ] The final encounter does not offer the choice

**Depends on:** 2.6a, and a salvage reward for each species. Finish before 2.8, because both change what happens after a victory.

**Affected files:** `battle.gd`, `Battle.tscn`, `main.gd`, `scrapture_definition.gd`, wild Scrapture `.tres` files, `project.godot` (capture key), and the tests that use capture.

### 2.6d Module Weight

**Goal:** make heavy builds a tradeoff.

**Decided**

- Modules have a Weight stat, and it is part of the demo (2026-12-28).

**Proposed**

- Each Scrapture has a `carry_limit`. Every point of Weight above it reduces Speed by 1.
- Attachment Capacity remains the hard limit. Weight never blocks equipping.
- Starting values: Starter `carry_limit` 3, Engine 2, Battery 1, Armor Plate 3.

**Code check**

- The capacity costs are reopened so that they work together with Weight (open question 1).
- With the proposed values, Engine + Armor Plate weighs 5, so the penalty (-2) cancels the Engine's whole Speed bonus (+2).
- Speed only decides who acts first. The Starter's Speed would range from 4 to 7, always between Slow Wild (3) and Fast Wild (8), so Weight would not change any current Starter fight. Lowering Fast Wild to 6 would fix this: with the Engine alone or Engine + Battery (7) the Starter acts first, but with Engine + Armor Plate (5) it acts second.
- Fast Wild and Slow Wild also need a `carry_limit`.

**Acceptance criteria**

- [ ] Final Speed includes the Weight penalty and determines turn order
- [ ] The loadout screen shows Weight, the carry limit and the resulting Speed
- [ ] In at least one demo fight, Weight changes who acts first

**Depends on:** 2.6a. Tune it together with the boss in 2.8.

**Affected files:** `module_definition.gd`, `scrapture_definition.gd`, `scrapture_runtime.gd`, `loadout_panel.gd`, module and Scrapture `.tres` files, `stat_ui_sync.gd`, and a new Weight test.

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

### Open questions

1. What are the new capacity costs? **Proposed:** every module costs 1 and the Starter's capacity drops from 3 to 2, so the player picks two of three and Weight separates the pairs.
2. Should Fast Wild's Speed drop from 8 to 6, so Weight can change who acts first? **Proposed:** yes.

## Design decisions

| Decision | Recommendation (open unless marked decided) |
| --- | --- |
| Module costs | **Reopened 2026-12-28.** Previously decided 2026-12-27: Engine 2, Battery 2, Armor Plate 1, starter capacity 3. See open question 1 |
| Module identity | Engine: act first and hit hard. Battery: ignores guard. Armor Plate: Brace blocks more than Guard |
| Enemy behavior | **Decided 2026-12-27:** each species gets a readable pattern: Fast Wild attacks often, Slow Wild alternates guard and heavy hits |
| Healing | **Decided 2026-12-27:** a repair station on the route, which also teaches loadout changes |
| Boss | A larger, modified Scrapture with its own equipped modules, showing the main idea of the game |
| Save system | None for the friends build; reconsider for Steam |

## Out of scope for the demo

Multiplayer, breeding, procedural maps, type charts, leveling, shops, more than one area, more than three regular species plus the boss. Also after the demo: module durability, Scrapture fusion and the Saw.

## Working with AI

1. **Before a big change:** the AI explains what changes, why, and the alternatives. The developer decides.
2. **During:** one small branch per step, with tests for rule changes.
3. **After:** a short explanation of how it works and which files matter; the developer plays the result.
4. **Before merging:** the developer can explain the change in their own words. If not, ask for a walkthrough first.

A big change is anything that affects game rules, scene structure, data formats, saved state or scope.
