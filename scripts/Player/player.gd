class_name Player
extends CharacterBody2D

## The state of Zetz's left arm. All looks have the same animations.
enum Look { PROSTHESIS, NO_HAND, JUNK_ARM }

const LOOK_FRAMES: Dictionary[Look, SpriteFrames] = {
	Look.PROSTHESIS: preload("res://art/player/prosthesis/prosthesis_frames.tres"),
	Look.NO_HAND: preload("res://art/player/no_hand/no_hand_frames.tres"),
	Look.JUNK_ARM: preload("res://art/player/junk_arm/junk_arm_frames.tres"),
}

@export var cell_size: int = 32
@export var grid_columns: int = 10
@export var grid_rows: int = 8
@export var grid_origin: Vector2 = Vector2(160, 120)
@export var blocked_cells: Array[Vector2i] = []
## Seconds to walk one tile.
@export var move_duration: float = 0.25
@export var run_multiplier: float = 1.75
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var camera: Camera2D = $Camera2D
@onready var run_dust: CPUParticles2D = $RunDust

const MOVE_ACTIONS: Dictionary[String, Vector2] = {
	"move_up": Vector2.UP,
	"move_down": Vector2.DOWN,
	"move_left": Vector2.LEFT,
	"move_right": Vector2.RIGHT,
}
const KNEEL: StringName = &"kneel_down"
# One walk cycle (two steps) covers this many tiles, so the feet do not slide.
const TILES_PER_WALK_CYCLE: float = 2.0
# After a hitch, continue from where the player was instead of leaping ahead.
const MAX_FRAME_TIME: float = 0.05

var is_moving: bool = false
var step_target: Vector2
var held_actions: Array[String] = [] # Newest last.
var movement_enabled: bool = true
var is_kneeling: bool = false
var facing_direction: Vector2 = Vector2.DOWN


func _ready() -> void:
	play_idle_animation()


# Runs every drawn frame, so movement is as smooth as the display allows.
func _process(delta: float) -> void:
	update_held_actions()
	var speed := cell_size / move_duration
	var is_running := is_moving and Input.is_action_pressed("run")
	if is_running:
		speed *= run_multiplier
	advance(speed * minf(delta, MAX_FRAME_TIME))
	run_dust.emitting = is_running and is_moving
	if is_moving:
		update_walk_speed(speed)


# Spends this frame's distance. What is left at the end of a tile goes into the next one,
# so walking several tiles is one continuous movement.
func advance(distance: float) -> void:
	while distance > 0.0:
		if not is_moving and not try_start_step():
			play_idle_animation()
			return
		var remaining := position.distance_to(step_target)
		if distance < remaining:
			position = position.move_toward(step_target, distance)
			return
		position = step_target
		is_moving = false
		distance -= remaining
	# Exactly on the tile: keep walking without an idle frame if a key is still held.
	if not is_moving and not try_start_step():
		play_idle_animation()


func try_start_step() -> bool:
	if not movement_enabled:
		return false
	var direction := get_input_direction()
	if direction == Vector2.ZERO:
		return false
	facing_direction = direction
	return try_move_one_cell(direction)


func update_held_actions() -> void:
	for action: String in MOVE_ACTIONS:
		# "Just pressed" also catches a tap that was released again before this frame.
		if not Input.is_action_pressed(action) and not Input.is_action_just_pressed(action):
			held_actions.erase(action)
		elif not held_actions.has(action):
			held_actions.append(action)


func set_movement_enabled(enabled: bool) -> void:
	movement_enabled = enabled


# The newest held key wins, so changing direction does not wait for the old key.
func get_input_direction() -> Vector2:
	return Vector2.ZERO if held_actions.is_empty() else MOVE_ACTIONS[held_actions.back()]


# Keeps the camera inside the current map.
func set_camera_limits(area: Rect2) -> void:
	camera.limit_left = roundi(area.position.x)
	camera.limit_top = roundi(area.position.y)
	camera.limit_right = roundi(area.end.x)
	camera.limit_bottom = roundi(area.end.y)
	camera.reset_smoothing()


func return_to_start(start_position: Vector2) -> void:
	is_moving = false
	global_position = start_position
	force_update_transform()
	reset_physics_interpolation()
	camera.reset_smoothing()
	play_idle_animation()


func try_move_one_cell(direction: Vector2) -> bool:
	if is_moving:
		return false

	var next_position: Vector2 = position + direction * cell_size

	if is_position_blocked_by_map(next_position):
		return false

	is_moving = true
	step_target = next_position
	play_walk_animation(direction)
	return true


# Swaps the drawings without interrupting the current animation.
func set_look(look: Look) -> void:
	var animation_name := animated_sprite.animation
	var frame := animated_sprite.frame
	var progress := animated_sprite.frame_progress
	animated_sprite.sprite_frames = LOOK_FRAMES[look]
	animated_sprite.play(animation_name)
	animated_sprite.set_frame_and_progress(frame, progress)


func play_walk_animation(direction: Vector2) -> void:
	var animation_name: String = (
		"walk_" + get_direction_name(direction)
	)

	play_animation_if_needed(animation_name)


func update_walk_speed(speed: float) -> void:
	var animation_name := animated_sprite.animation
	var frames := animated_sprite.sprite_frames
	var cycle_time := frames.get_frame_count(animation_name) / frames.get_animation_speed(animation_name)
	animated_sprite.speed_scale = cycle_time * speed / (cell_size * TILES_PER_WALK_CYCLE)


# Zetz goes down on one knee and stays there until stand_up().
func kneel() -> void:
	is_kneeling = animated_sprite.sprite_frames.has_animation(KNEEL)


func stand_up() -> void:
	if not is_kneeling:
		return
	is_kneeling = false
	if animated_sprite.animation == KNEEL:
		animated_sprite.play(KNEEL, -1.5, true)


func play_idle_animation() -> void:
	if is_kneeling:
		if animated_sprite.animation != KNEEL:
			animated_sprite.speed_scale = 1.0
			animated_sprite.play(KNEEL)
		return
	if animated_sprite.animation == KNEEL and animated_sprite.is_playing():
		return # Still standing up.
	var animation_name: String = (
		"idle_" + get_direction_name(facing_direction)
	)

	animated_sprite.speed_scale = 1.0
	play_animation_if_needed(animation_name)


func play_animation_if_needed(animation_name: String) -> void:
	if animated_sprite.animation == animation_name and animated_sprite.is_playing():
		return
	# Turning while walking continues the stride instead of starting it again.
	var keeps_stride := (
		animation_name.begins_with("walk_")
		and animated_sprite.animation.begins_with("walk_")
	)
	var frame := animated_sprite.frame
	var progress := animated_sprite.frame_progress
	animated_sprite.play(animation_name)
	if keeps_stride:
		animated_sprite.set_frame_and_progress(frame, progress)


func get_direction_name(direction: Vector2) -> String:
	if direction == Vector2.UP:
		return "up"

	if direction == Vector2.DOWN:
		return "down"

	if direction == Vector2.LEFT:
		return "left"

	if direction == Vector2.RIGHT:
		return "right"

	return "down"


func is_position_inside_grid(
	target_position: Vector2
) -> bool:
	var half_cell: float = cell_size / 2.0

	var minimum_x: float = grid_origin.x + half_cell
	var minimum_y: float = grid_origin.y + half_cell

	var maximum_x: float = (
		grid_origin.x
		+ (grid_columns * cell_size)
		- half_cell
	)

	var maximum_y: float = (
		grid_origin.y
		+ (grid_rows * cell_size)
		- half_cell
	)

	return (
		target_position.x >= minimum_x
		and target_position.x <= maximum_x
		and target_position.y >= minimum_y
		and target_position.y <= maximum_y
	)


func world_position_to_grid_cell(
	world_position: Vector2
) -> Vector2i:
	var local_position: Vector2 = (
		world_position - grid_origin
	)

	return Vector2i(
		int(local_position.x / cell_size),
		int(local_position.y / cell_size)
	)


func is_position_blocked(
	target_position: Vector2
) -> bool:
	var target_cell: Vector2i = (
		world_position_to_grid_cell(target_position)
	)

	return blocked_cells.has(target_cell)


func is_position_blocked_by_map(target_position: Vector2) -> bool:
	return get_solid_at(target_position) != null


# The solid object on the tile in front of the player, if there is one.
func get_faced_body() -> CollisionObject2D:
	return get_solid_at(position + facing_direction * cell_size)


func get_solid_at(target_position: Vector2) -> CollisionObject2D:
	var query := PhysicsPointQueryParameters2D.new()

	query.position = (
		collision_shape.global_position
		+ (target_position - position)
	)

	query.collision_mask = 1
	query.collide_with_areas = true
	query.collide_with_bodies = true

	var space_state := get_world_2d().direct_space_state
	var results := space_state.intersect_point(query, 1)

	return null if results.is_empty() else results[0].collider as CollisionObject2D
