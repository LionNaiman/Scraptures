class_name ModuleDefinition
extends Resource #this is the resource that will be used to define the module


@export var display_name: String = "" #this is the name that will be displayed in the game
@export var icon: Texture2D
@export var attached_texture: Texture2D # how it looks on a body and lying on the map
@export var capacity_cost: int = 1
@export var speed_bonus: int = 0
@export var max_health_bonus: int = 0
@export var weight: int = 0 # slows a Scrapture down when the total passes its carry_limit
@export var power: int = 0 # added to maximum Energy; negative modules drain it
@export var granted_move: MoveDefinition


func get_attached_texture() -> Texture2D:
	return attached_texture if attached_texture != null else icon
