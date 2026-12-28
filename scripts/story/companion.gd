class_name Companion
extends Node2D
# Bolter on the map. Walks along given points in story scenes, and later follows in Zetz's footsteps.

signal arrived

const FOLLOW_DISTANCE: float = 26.0
const TELEPORT_DISTANCE: float = 48.0 # No walking player moves this far in one frame.
const WALK_CYCLE_DISTANCE: float = 36.0 # One walk animation covers this many pixels.
const CARRY_GAP: float = -2.0

var player: Player # Set while following.
var trail: Array[Vector2] = [] # Where the player walked, oldest first.
var route: Array[Vector2] = []
var route_speed: float = 0.0
var facing: String = "down"
var drawn_height: float = 0.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var carried: Sprite2D = $Carried


func _ready() -> void:
	drawn_height = CreatureSprite.stand_on_tile(sprite, $Shadow).y
	carry(null)
	hide()


func _process(delta: float) -> void:
	var before := position
	if player != null:
		_follow()
	elif not route.is_empty():
		_advance_route(route_speed * minf(delta, Player.MAX_FRAME_TIME))
	_animate(position - before, delta)


func appear_at(at: Vector2) -> void:
	position = at
	show()


# Returns after walking along all points.
func walk(points: Array[Vector2], speed: float) -> void:
	route = points.duplicate()
	route_speed = speed
	if not route.is_empty():
		await arrived


func face(direction: Vector2) -> void:
	facing = CreatureSprite.get_direction_name(direction)
	sprite.play("idle_" + facing)


# Shows something in its mouth, or nothing.
func carry(texture: Texture2D) -> void:
	carried.texture = texture
	carried.visible = texture != null
	if texture != null:
		carried.position.y = CreatureSprite.FEET_Y - drawn_height - CARRY_GAP - texture.get_height() / 2.0


func start_following(target: Player) -> void:
	player = target
	show()
	if position.distance_to(player.position) > FOLLOW_DISTANCE + 1.0:
		_appear_beside_player()
	else:
		trail = [position, player.position]


func _follow() -> void:
	if player.position.distance_to(trail.back()) > TELEPORT_DISTANCE:
		_appear_beside_player()
		return
	if player.position != trail.back():
		trail.append(player.position)
	# Go back along the player's path until the distance is reached.
	var left := FOLLOW_DISTANCE
	for i in range(trail.size() - 1, 0, -1):
		var step := trail[i].distance_to(trail[i - 1])
		if step >= left:
			position = trail[i].move_toward(trail[i - 1], left)
			trail = trail.slice(i - 1)
			return
		left -= step


# At the start, and after a lost battle moved the player.
func _appear_beside_player() -> void:
	position = player.position
	for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var spot := player.position + direction * FOLLOW_DISTANCE
		if not player.is_position_blocked_by_map(spot):
			position = spot
			break
	trail = [position, player.position]
	face(player.position - position)


func _advance_route(distance: float) -> void:
	while distance > 0.0 and not route.is_empty():
		var left := position.distance_to(route[0])
		if distance < left:
			position = position.move_toward(route[0], distance)
			return
		position = route.pop_front()
		distance -= left
	if route.is_empty():
		arrived.emit()


func _animate(movement: Vector2, delta: float) -> void:
	if movement.is_zero_approx() or movement.length() > TELEPORT_DISTANCE or delta <= 0.0:
		sprite.speed_scale = 1.0
		if route.is_empty():
			sprite.play("idle_" + facing)
		return
	facing = CreatureSprite.get_direction_name(movement)
	var clip := "walk_" + facing
	var cycle_time := sprite.sprite_frames.get_frame_count(clip) / sprite.sprite_frames.get_animation_speed(clip)
	sprite.speed_scale = cycle_time * movement.length() / delta / WALK_CYCLE_DISTANCE
	if sprite.animation != clip:
		sprite.play(clip)
