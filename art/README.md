# Scraptures Art

All new visuals go here. The old art in `animations/`, `sprites/`, `tiles/` and `pixellab/` stays until nothing uses it.

| Folder | Contents | Canvas size |
| --- | --- | --- |
| `style_test/` | The first three images, used to agree on the style | See below |
| `player/<look>/` | Zetz as `prosthesis`, `no_hand` and `junk_arm`: `idle` and `walk`, one folder per direction. His left hand is the missing one, so left and right are never mirrored | 56x56, about 38 tall |
| `scraptures/<name>/battle/back/` | Battle animations seen from behind, facing up and right: your own Scrapture | 128x128 |
| `scraptures/<name>/battle/front/` | Battle animations seen from the front, facing down and left: the enemy | 128x128 |
| `scraptures/<name>/overworld/` | Map sprite and its animations, one folder per direction | 48x48 to 84x84, by size |
| `modules/` | Engine, Battery and Armor Plate; used as pickups and menu icons | 32x32 |
| `world/tiles/` | Ground, paths, water, cliffs | 32x32 per tile |
| `world/props/` | Scrap heaps, wrecks, trees, fences. Each has a scene in `scenes/world/props/` to drag onto a map | Cut to the drawing, up to 240 |
| `world/details/` | Small flat things on the ground, not solid | Up to 32x32 |
| `world/interactables/` | Repair station, gate, signs | Multiples of 32 |
| `battle/backgrounds/` | Battle backgrounds | 480x270 |
| `battle/effects/` | Hit sparks, electric arc, guard shield | 32x32 or 64x64 |
| `ui/` | Icons, panels, title screen art | Icons 32x32 |
| `store/` | Steam capsules and screenshots; Godot ignores this folder | Set by Steam |

The sizes are proposed until the style test is approved.

## Animations

- An animation is a folder of numbered frames: `battle/back/idle/frame_000.png`, `frame_001.png`, and so on.
- Every frame keeps the character in the same place, measured from the middle of the canvas. Clips that need more room can have a bigger canvas.
- The Godot `SpriteFrames` file (`.tres`) that plays the frames sits next to them, for example `scraptures/starter/battle/starter_battle_frames.tres`.
- Every Scrapture the player can own needs both `back` and `front`, as two animations named `back_idle` and `front_idle` in one `SpriteFrames` file. Until both exist, the game mirrors the one it has. The boss only needs `front`.
- On the map a Scrapture needs `idle_` and `walk_` for `down`, `left`, `right` and `up`.
- `idle` comes first for every Scrapture. `attack` and `hit` play once. The lunge, flash and sparks are added in Godot, so keep them out of the art.

## Naming

Lowercase English with underscores, no spaces: `battle_background.png`, not `Battle Background.png`.
Do not resize images by hand. The game shows all art at exactly 2x.
