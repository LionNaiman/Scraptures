class_name ScraptureDefinition # egisters a globally recognized Godot type. Other scripts will later be able to write: var definition: ScraptureDefinition
extends Resource # A Resource is a data container that can be saved to a file and loaded from a file.


enum EnemyAction {
	ATTACK,
	HEAVY_ATTACK,
	GUARD
}

@export var display_name: String = ""
@export var base_max_health: int = 10
@export var base_speed: int = 5
@export var base_energy: int = 4
@export var attachment_capacity: int = 3
@export var carry_limit: int = 3 # each point of module weight above this costs 1 Speed
@export var is_boss: bool = false # beating a boss ends the game
@export var overworld_frames: SpriteFrames # idle_down, idle_left, idle_right, idle_up, and the same four for walk_
@export var battle_sprite_frames: SpriteFrames
@export var battle_sprite_scale: float = 2.0
@export var portrait: Texture2D # large front view for the inventory
# Where each module sits on the body, in pixels from the middle of the portrait.
@export var module_places: Dictionary[ModuleDefinition, Vector2] = {}

# Module the player gets for salvaging this Scrapture. Empty means no reward choice after a win.
@export var salvage_module: ModuleDefinition

# Actions a wild Scrapture repeats in order. Empty means it always attacks.
@export var enemy_pattern: Array[EnemyAction] = []
