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

var spawn_position: Vector2
var is_moving: bool = false
var has_noticed: bool = false
var hop_height: float = 0.0
var breath_time: float = randf() * TAU
var feet_offset: float = 0.0

@onready var scrapture_sprite: Sprite2D = $ScraptureSprite
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var shadow: Sprite2D = $Shadow
@onready var notice_label: Label = $NoticeLabel

func _ready() -> void:
	spawn_position = position
	notice_label.hide()

	if scrapture_definition == null:
		return

	scrapture_sprite.texture = (
		scrapture_definition.overworld_texture
	)
	scrapture_sprite.scale = Vector2.ONE * scrapture_definition.overworld_scale
	scrapture_sprite.modulate = scrapture_definition.sprite_tint
	var image := scrapture_sprite.texture.get_image()
	if image.is_compressed():
		image.decompress()
	# The feet are at the lowest drawn pixel. They stay in place while the body breathes.
	feet_offset = image.get_used_rect().end.y - image.get_height() / 2.0
	shadow.position.y = feet_offset * scrapture_definition.overworld_scale
	shadow.scale = Vector2(0.9, 0.3) * image.get_used_rect().size.x / 24.0 * scrapture_definition.overworld_scale
	notice_label.position.y = -38.0 - 14.0 * (scrapture_definition.overworld_scale - 1.0)


func _process(delta: float) -> void:
	if scrapture_definition == null:
		return
	breath_time += delta * BREATH_SPEED * (1.6 if has_noticed else 1.0)
	var breath := sin(breath_time) * BREATH_AMOUNT
	var size := scrapture_definition.overworld_scale
	scrapture_sprite.scale = Vector2(1.0 - breath * 0.5, 1.0 + breath) * size
	scrapture_sprite.position.y = -feet_offset * breath * size - hop_height
	update_notice()


# Turns to the player and stands still while they are close.
func update_notice() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var distance := global_position.distance_to(player.global_position)
	if has_noticed:
		if not is_moving:
			face(player.global_position.x - global_position.x)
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


# The overworld art faces left.
func face(direction_x: float) -> void:
	if not is_zero_approx(direction_x):
		scrapture_sprite.flip_h = direction_x > 0.0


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
	face(direction.x)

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
