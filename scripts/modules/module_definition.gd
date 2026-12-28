class_name ModuleDefinition
extends Resource #this is the resource that will be used to define the module


@export var display_name: String = "" #this is the name that will be displayed in the game
@export var capacity_cost: int = 1
@export var speed_bonus: int = 0
@export var max_health_bonus: int = 0
@export var power: int = 0 # added to maximum Energy; negative modules drain it
@export var granted_move: MoveDefinition
