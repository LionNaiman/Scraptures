class_name ModulePickup
extends Area2D


signal collected(module: ModuleDefinition)

@export var module_definition: ModuleDefinition

var float_time: float = randf() * TAU

@onready var visual: Sprite2D = $Visual
@onready var glow: Sprite2D = $Glow


func _ready() -> void:
	if module_definition != null:
		visual.texture = module_definition.icon


func _process(delta: float) -> void:
	float_time += delta * 2.6
	visual.position.y = -5.0 + sin(float_time) * 2.5
	glow.modulate.a = 0.55 + 0.25 * sin(float_time)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	if module_definition == null:
		push_warning("Module pickup has no ModuleDefinition assigned.")
		return

	Burst.spawn(get_parent(), position, Color(1.0, 0.85, 0.45))
	collected.emit(module_definition)
	queue_free()
