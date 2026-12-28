@tool
class_name Prop
extends StaticBody2D
# A solid piece of scenery. Its origin is where it touches the ground, which also decides what is drawn in front.

@export var flipped: bool = false:
	set(value):
		flipped = value
		if is_node_ready():
			_apply_flip()

var light_x: float = 0.0


func _ready() -> void:
	if has_node("Light"):
		light_x = $Light.position.x
	_apply_flip()


func _apply_flip() -> void:
	$Visual.flip_h = flipped
	if has_node("Light"):
		$Light.position.x = -light_x if flipped else light_x
