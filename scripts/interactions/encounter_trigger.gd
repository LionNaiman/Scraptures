class_name EncounterTrigger
extends Area2D

signal encounter_triggered(encounter: EncounterTrigger)

@export var scrapture_definition: ScraptureDefinition

@export var wander_enabled: bool = true
@export var wander_radius_tiles: int = 1

const GRID_SIZE: float = 32.0
const WANDER_MOVE_DURATION: float = 0.35
const HOP_HEIGHT: float = 7.0
const BREATH_SPEED: float = 2.4
const BREATH_AMOUNT: float = 0.045
const NOTICE_DISTANCE: float = 88.0
const FORGET_DISTANCE: float = 130.0
const FEET_Y: float = 13.0
const NOTICE_GAP: float = 26.0

var spawn_position: Vector2
var is_moving: bool = false
var has_noticed: bool = false
var hop_height: float = 0.0
var breath_time: float = randf() * TAU
var facing: String = "left"

@onready var scrapture_sprite: AnimatedSprite2D = $ScraptureSprite
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var shadow: Sprite2D = $Shadow
@onready var notice_label: Label = $NoticeLabel

func _ready() -> void:
	spawn_position = position
	notice_label.hide()

	if scrapture_definition == null:
		return

	scrapture_sprite.sprite_frames = scrapture_definition.overworld_frames
	show_pose("idle")
	var image := scrapture_sprite.sprite_frames.get_frame_texture("idle_left", 0).get_image()
	if image.is_compressed():
		image.decompress()
	var drawn := image.get_used_rect()
	# Every creature stands on the same line of its tile, whatever its size.
	# Drawing it above the node keeps the feet in place while the body breathes.
	scrapture_sprite.position.y = FEET_Y
	scrapture_sprite.offset.y = image.get_height() / 2.0 - drawn.end.y
	shadow.position.y = FEET_Y - 1.0
	shadow.scale = Vector2(0.9, 0.3) * drawn.size.x / 26.0
	notice_label.position.y = FEET_Y - drawn.size.y - NOTICE_GAP


func _process(delta: float) -> void:
	if scrapture_definition == null:
		return
	breath_time += delta * BREATH_SPEED * (1.6 if has_noticed else 1.0)
	var breath := sin(breath_time) * BREATH_AMOUNT
	scrapture_sprite.scale = Vector2(1.0 - breath * 0.5, 1.0 + breath)
	scrapture_sprite.position.y = FEET_Y - hop_height
	update_notice()


# Turns to the player and stands still while they are close.
func update_notice() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var distance := global_position.distance_to(player.global_position)
	if has_noticed:
		if not is_moving:
			face(player.global_position - global_position)
		has_noticed = distance < FORGET_DISTANCE
	elif distance < NOTICE_DISTANCE:
		has_noticed = true
		show_notice()


func show_notice() -> void:
	notice_label.show()
	notice_label.scale = Vector2.ZERO
	var tween := create_tween()
	tween.tween_property(notice_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.7)
	tween.tween_callback(notice_label.hide)
	if not is_moving:
		create_tween().tween_method(set_hop, 0.0, 1.0, 0.25)


func face(direction: Vector2) -> void:
	if direction.is_zero_approx():
		return
	if absf(direction.x) >= absf(direction.y):
		facing = "right" if direction.x > 0.0 else "left"
	else:
		facing = "down" if direction.y > 0.0 else "up"
	show_pose("walk" if is_moving else "idle")


# Falls back to standing when a creature has no walk art yet.
func show_pose(pose: String) -> void:
	var animation := pose + "_" + facing
	if not scrapture_sprite.sprite_frames.has_animation(animation):
		animation = "idle_" + facing
	if scrapture_sprite.animation != animation or not scrapture_sprite.is_playing():
		scrapture_sprite.play(animation)


func set_hop(progress: float) -> void:
	hop_height = sin(progress * PI) * HOP_HEIGHT


func is_position_blocked_by_map(
	target_position: Vector2
) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()

	query.shape = collision_shape.shape
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.collision_mask = 1

	var target_transform := collision_shape.global_transform
	target_transform.origin += target_position - global_position

	query.transform = target_transform

	var space_state := get_world_2d().direct_space_state
	var results := space_state.intersect_shape(query)

	return not results.is_empty()



func _on_body_entered(body: Node2D) -> void:
	if is_queued_for_deletion() or not body.is_in_group("player"):
		return

	if scrapture_definition == null:
		push_warning(
			"EncounterTrigger has no ScraptureDefinition assigned."
		)
		return

	encounter_triggered.emit(self)


func _on_wander_timer_timeout() -> void:
	if not wander_enabled:
		return

	if is_moving or has_noticed:
		return

	var directions: Array[Vector2] = [
		Vector2.UP,
		Vector2.DOWN,
		Vector2.LEFT,
		Vector2.RIGHT,
		Vector2.ZERO
	]

	var direction: Vector2 = directions.pick_random()

	if direction == Vector2.ZERO:
		return

	var target_position: Vector2 = (
		position + direction * GRID_SIZE
	)

	var max_distance: float = (
		wander_radius_tiles * GRID_SIZE
	)

	if abs(target_position.x - spawn_position.x) > max_distance:
		return

	if abs(target_position.y - spawn_position.y) > max_distance:
		return

	if is_position_blocked_by_map(target_position):
		return

	is_moving = true
	face(direction)

	var tween: Tween = create_tween().set_parallel()
	tween.tween_method(set_hop, 0.0, 1.0, WANDER_MOVE_DURATION)

	tween.tween_property(
		self,
		"position",
		target_position,
		WANDER_MOVE_DURATION
	)

	await tween.finished

	is_moving = false
	show_pose("idle")
