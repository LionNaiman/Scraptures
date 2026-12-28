class_name Gate
extends StaticBody2D
# Blocks the way until enough battles are won. The condition is a placeholder until the objectives are decided.

@export var required_wins: int = 2

var is_open: bool = false

@onready var label: Label = $Label
@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	update_progress(0)


func update_progress(battles_won: int) -> void:
	if is_open:
		return
	var remaining := required_wins - battles_won
	if remaining <= 0:
		is_open = true
		hide()
		collision_shape.set_deferred("disabled", true)
		return
	label.text = "Win %d more %s" % [remaining, "battle" if remaining == 1 else "battles"]
