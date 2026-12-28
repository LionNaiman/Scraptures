class_name Story
extends Node
# Plays the story scenes in order and keeps the current objective. The texts are in dialogue.gd.

signal ticked # Every frame while the game is not paused.

const GEAR: Texture2D = preload("res://art/world/details/gear.png")
const DOOR: Texture2D = preload("res://art/story/car_door.png")
const CORE: ModuleDefinition = preload("res://resources/modules/core.tres")
const TILE: float = 32.0
const BAR_HEIGHT: float = 44.0
const WALK_SPEED: float = 75.0
const RUN_SPEED: float = 170.0
# Bolter comes when one of these happens, so the player can look around but never gets stuck.
const LOOK_TIME: float = 1.2 # Seconds in front of something too heavy.
const FREE_DISTANCE: float = 7.0 * TILE
const FREE_TIME: float = 25.0

## Starts after the arm is built. Handy while testing; must be off in the real game.
@export var skip_intro: bool = false

var is_scene_playing: bool = false
var is_bolter_here: bool = false
var has_equipped_module: bool = false

@onready var main: Node = get_parent()
@onready var companion: Companion = main.get_node("WorldSort/Companion")
@onready var gate: Gate = main.get_node("Gate")
@onready var dialogue_box: DialogueBox = $DialogueBox
@onready var arm_screen: ArmScreen = $ArmScreen
@onready var curtain: ColorRect = $Screen/Curtain
@onready var top_bar: ColorRect = $Screen/TopBar
@onready var bottom_bar: ColorRect = $Screen/BottomBar


func _process(_delta: float) -> void:
	ticked.emit()


# Called by Main once the world is ready.
func begin() -> void:
	if skip_intro:
		_build_arm()
		_let_bolter_join()
		return
	main.has_arm = false
	await _play_fall()
	await _look_around()
	await _play_arm_scene()


func _play_fall() -> void:
	_start_scene()
	curtain.show()
	await _wait(1.0)
	await dialogue_box.say(Dialogue.FALL_BEFORE)
	# Metal tears: two white flashes on the black screen.
	var flash := create_tween()
	for i in 2:
		flash.tween_property(curtain, "color", Color(1.0, 0.92, 0.85), 0.05)
		flash.tween_property(curtain, "color", Color.BLACK, 0.3)
	flash.tween_interval(0.9)
	await flash.finished
	await dialogue_box.say(Dialogue.FALL_AFTER)
	await _wait(0.8)
	var fade := create_tween()
	fade.tween_property(curtain, "modulate:a", 0.0, 2.2)
	await fade.finished
	curtain.hide()
	await dialogue_box.say(Dialogue.WAKE_UP)
	_end_scene()
	main.show_objective("Look for something useful")


# The player walks around alone for a moment and finds out what one hand cannot do.
func _look_around() -> void:
	var player: Player = main.player
	var interactor: Interactor = player.get_node("Interactor")
	var start := player.position
	var time := 0.0
	var looking := 0.0
	while true:
		await ticked
		var delta := get_process_delta_time()
		time += delta
		var is_refused := interactor.target != null and interactor.target.get_refusal() != ""
		looking = looking + delta if is_refused else 0.0
		var is_done: bool = (
			looking >= LOOK_TIME or time >= FREE_TIME or main.repair_parts > 0
			or player.position.distance_to(start) >= FREE_DISTANCE
		)
		if is_done and not player.is_moving:
			break


func _play_arm_scene() -> void:
	_start_scene()
	var player: Player = main.player
	await _wait(0.6)
	var path := _find_way_in()
	var way_out := path.duplicate()
	way_out.reverse()
	companion.appear_at(path[0])
	companion.carry(GEAR)
	# It stops at a distance first, unsure.
	var pause_at := maxi(path.size() - 1, 1)
	await companion.walk(path.slice(0, pause_at), WALK_SPEED)
	_face_each_other()
	await _wait(0.5)
	await dialogue_box.say(Dialogue.BOLTER_APPEARS)
	await companion.walk(path.slice(pause_at), WALK_SPEED * 0.6)
	_face_each_other()
	await dialogue_box.say(Dialogue.BOLTER_GIVES_GEAR)
	await _offer("Rusty Gear", GEAR, false)
	await dialogue_box.say(Dialogue.AFTER_GEAR)

	await _fetch(way_out, path, DOOR, WALK_SPEED)
	await dialogue_box.say(Dialogue.BOLTER_GIVES_DOOR)
	await _offer("Car Door", DOOR, false)
	await dialogue_box.say(Dialogue.AFTER_DOOR)

	await _fetch(way_out, path, CORE.icon, WALK_SPEED)
	await dialogue_box.say(Dialogue.BOLTER_GIVES_CORE)
	await _offer(CORE.display_name, CORE.icon, true)
	_build_arm()
	Burst.spawn(player.get_parent(), player.position, Color(0.45, 0.95, 1.0))
	await dialogue_box.say(Dialogue.AFTER_CORE)
	_let_bolter_join()
	_end_scene()


func _fetch(way_out: Array[Vector2], way_back: Array[Vector2], item: Texture2D, speed_back: float) -> void:
	await companion.walk(way_out, RUN_SPEED)
	companion.carry(item)
	await _wait(0.7)
	await companion.walk(way_back, speed_back * 1.4)
	_face_each_other()


func _offer(part_name: String, texture: Texture2D, fits: bool) -> void:
	companion.carry(null)
	await arm_screen.attach(part_name, texture, fits)


func _build_arm() -> void:
	main.build_arm(CORE)


func _let_bolter_join() -> void:
	is_bolter_here = true
	main.receive_starter()
	companion.start_following(main.player)
	update_objective()


# The next useful step, worked out from what the player has already done.
func update_objective() -> void:
	if not is_bolter_here:
		return
	if not main.starter_scrapture.equipped_modules.is_empty():
		has_equipped_module = true
	var remaining: int = gate.required_wins - main.battles_won
	if gate.is_open:
		main.show_objective("Leave through the gate in the north-east")
	elif main.module_inventory.get_count() == 0 and not has_equipped_module:
		main.show_objective("Use the new arm: open the trunk of the car wreck")
	elif not has_equipped_module:
		main.show_objective("Press I and attach a module to Bolter")
	else:
		main.show_objective("Win %d more %s to open the gate" % [remaining, "battle" if remaining == 1 else "battles"])


# The shortest way to the player from just outside the picture.
func _find_way_in() -> Array[Vector2]:
	var player: Player = main.player
	var view := player.get_canvas_transform().affine_inverse() * player.get_viewport_rect()
	view = view.grow(TILE)
	var came_from: Dictionary[Vector2, Vector2] = {player.position: player.position}
	var queue: Array[Vector2] = [player.position]
	var cell := player.position
	while not queue.is_empty():
		cell = queue.pop_front()
		if not view.has_point(cell):
			break
		for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var next := cell + direction * TILE
			if not came_from.has(next) and not player.is_position_blocked_by_map(next):
				came_from[next] = cell
				queue.append(next)
	var path: Array[Vector2] = []
	while cell != player.position:
		path.append(cell)
		cell = came_from[cell]
	return path


func _face_each_other() -> void:
	var player: Player = main.player
	var direction := companion.position - player.position
	companion.face(-direction)
	player.facing_direction = Vector2(signf(direction.x), 0) if absf(direction.x) >= absf(direction.y) else Vector2(0, signf(direction.y))
	player.play_idle_animation()


func _start_scene() -> void:
	is_scene_playing = true
	main.player.set_movement_enabled(false)
	main.inventory_screen.hide()
	main.goal_label.hide()
	_move_bars(0.0)


func _end_scene() -> void:
	is_scene_playing = false
	main.player.set_movement_enabled(true)
	main.goal_label.show()
	_move_bars(-BAR_HEIGHT)


func _move_bars(offset: float) -> void:
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(top_bar, "position:y", offset, 0.5)
	tween.tween_property(bottom_bar, "position:y", 540.0 - BAR_HEIGHT - offset, 0.5)


# Belongs to this node, so pausing stops it and restarting the game ends it.
func _wait(seconds: float) -> void:
	var tween := create_tween()
	tween.tween_interval(seconds)
	await tween.finished
