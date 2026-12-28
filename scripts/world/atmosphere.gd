class_name Atmosphere
extends Node2D
# The mood of the world: light, wind, shadows and things floating in the air.
# These settings only change how the world looks.

@export_range(0.0, 3.0) var wind_strength: float = 1.0:
	set(value):
		wind_strength = value
		RenderingServer.global_shader_parameter_set("wind_strength", value)
@export var light_color: Color = Color(1.0, 0.87, 0.69)
@export_range(0.0, 1.0) var shadow_strength: float = 0.34
## Where the top of a shadow falls, for each pixel of its owner's height.
@export var shadow_direction: Vector2 = Vector2(0.62, 0.34)

@onready var tree_shadows: Node2D = $TreeShadows
@onready var shadow_canvas: SubViewport = $ShadowCanvas


func _ready() -> void:
	wind_strength = wind_strength
	$LightTint.color = light_color


# Stretches the light and the floating particles over the whole map, and gives everything standing there a shadow.
func cover(area: Rect2) -> void:
	$Sunlight.position = area.position
	$Sunlight.size = area.size
	for particles: CPUParticles2D in [$Pollen, $Leaves]:
		var old_extents := particles.emission_rect_extents
		particles.position = area.get_center()
		particles.emission_rect_extents = area.size / 2.0
		particles.amount = roundi(particles.amount * area.get_area() / (4.0 * old_extents.x * old_extents.y))

	# Most things never move. Their shadows are drawn once into one picture, which is far cheaper every frame.
	shadow_canvas.size = Vector2i(area.size)
	shadow_canvas.canvas_transform = Transform2D(0.0, -area.position)
	$GroundShadows.position = area.position
	$GroundShadows.texture = shadow_canvas.get_texture()
	$GroundShadows.modulate.a = shadow_strength
	for sprite: Sprite2D in get_tree().get_nodes_in_group("casts_shadow"):
		var shadow := _create_shadow(sprite)
		if sprite.material == null:
			shadow_canvas.add_child(shadow)
		else:
			# Moves in the wind, together with its owner.
			shadow.modulate.a = shadow_strength
			tree_shadows.add_child(shadow)
	shadow_canvas.render_target_update_mode = SubViewport.UPDATE_ONCE


# A dark copy lying on the ground. The sprite's own position is where it touches the ground.
func _create_shadow(sprite: Sprite2D) -> Sprite2D:
	var shadow := Sprite2D.new()
	shadow.texture = sprite.texture
	shadow.material = sprite.material
	shadow.flip_h = sprite.flip_h
	shadow.offset = sprite.offset
	shadow.modulate = Color(0.12, 0.08, 0.22)
	shadow.transform = Transform2D(Vector2.RIGHT, -shadow_direction, sprite.global_position)
	return shadow
