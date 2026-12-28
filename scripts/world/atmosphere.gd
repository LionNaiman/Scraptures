class_name Atmosphere
extends Node2D
# The mood of the world: light, wind, tree shadows and things floating in the air.
# These settings only change how the world looks.

@export_range(0.0, 3.0) var wind_strength: float = 1.0:
	set(value):
		wind_strength = value
		RenderingServer.global_shader_parameter_set("wind_strength", value)
@export var light_color: Color = Color(1.0, 0.87, 0.69)
@export_range(0.0, 1.0) var tree_shadow_strength: float = 0.34
## Where the top of a tree's shadow falls, for each pixel of the tree's height.
@export var shadow_direction: Vector2 = Vector2(0.62, 0.34)

const TRUNK_FOOT := Vector2(40.5, 94.0) # In the tree textures.

@onready var tree_shadows: CanvasGroup = $TreeShadows


func _ready() -> void:
	wind_strength = wind_strength
	$LightTint.color = light_color
	tree_shadows.self_modulate.a = tree_shadow_strength
	for tree: Sprite2D in get_tree().get_nodes_in_group("tree"):
		_add_shadow(tree)


# A dark copy of the tree lying on the ground. It uses the same wind, so both lean together.
func _add_shadow(tree: Sprite2D) -> void:
	var shadow := Sprite2D.new()
	shadow.texture = tree.texture
	shadow.material = tree.material
	shadow.centered = false
	shadow.offset = -TRUNK_FOOT
	shadow.modulate = Color(0.12, 0.08, 0.22)
	shadow.transform = Transform2D(Vector2.RIGHT, -shadow_direction, tree.global_position + tree.offset + TRUNK_FOOT)
	tree_shadows.add_child(shadow)
