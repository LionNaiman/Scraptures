extends SceneTree
# Records the player's position every frame to prove that walking is continuous.

const MAIN = preload("res://scenes/main.tscn")
var player: Player
var failed := false


func _initialize() -> void:
	BattlePresenter.animated = false
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


# Holds the keys until the player has moved this far, then lets the last step finish.
func hold(actions: Array[String], pixels: float) -> Array[Vector2]:
	var start := player.position
	var path: Array[Vector2] = []
	for action in actions:
		Input.action_press(action)
	var give_up := Time.get_ticks_msec() + 4000
	while player.position.distance_to(start) < pixels and Time.get_ticks_msec() < give_up:
		await process_frame
		path.append(player.position)
	for action in actions:
		Input.action_release(action)
	while player.is_moving and Time.get_ticks_msec() < give_up:
		await process_frame
	return path


func check_continuous(path: Array[Vector2], what: String) -> void:
	var moving := false
	for i in range(1, path.size()):
		if path[i] != path[i - 1]:
			moving = true
		elif moving:
			check(false, "%s stopped at %s" % [what, path[i]])
			return


func run() -> void:
	Engine.max_fps = 120
	var main = MAIN.instantiate()
	main.get_node("Story").skip_intro = true
	root.add_child(main)
	player = main.player
	for encounter: EncounterTrigger in main.find_children("*", "EncounterTrigger", true, false):
		encounter.monitoring = false
	await physics_frame
	await physics_frame
	var spawn := player.position

	var started := Time.get_ticks_msec()
	check_continuous(await hold(["move_right"], 100), "Walking")
	var walk_time := Time.get_ticks_msec() - started
	check(player.position == spawn + Vector2(128, 0), "Walk ended off the grid at %s" % player.position)
	check(absf(walk_time - 1000 * 4 * player.move_duration) < 120, "Four tiles took %d ms" % walk_time)
	await process_frame
	check(player.animated_sprite.animation == "idle_right", "Not idle after walking")

	started = Time.get_ticks_msec()
	check_continuous(await hold(["run", "move_left"], 100), "Running")
	check(player.position == spawn, "Run ended off the grid at %s" % player.position)
	check(Time.get_ticks_msec() - started < walk_time * 0.75, "Running is not faster")

	# A second key takes over while the first is still held, and the first resumes after it.
	Input.action_press("move_right")
	while not player.is_moving:
		await process_frame
	Input.action_press("move_down")
	await create_timer(0.4).timeout
	check(player.position.x == spawn.x + 32 and player.position.y > spawn.y, "Newest key did not win: %s" % player.position)
	Input.action_release("move_down")
	await create_timer(0.4).timeout
	check(player.position.x > spawn.x + 32, "The older key did not resume: %s" % player.position)
	Input.action_release("move_right")
	while player.is_moving:
		await process_frame

	# The map edge stops the player on the last free tile.
	player.return_to_start(spawn)
	Input.action_press("move_left")
	var last_free := spawn
	while not player.is_position_blocked_by_map(player.global_position + last_free - spawn + Vector2.LEFT * 32):
		last_free.x -= 32
	await create_timer((spawn.x - last_free.x) / 32 * player.move_duration + 0.4).timeout
	check(player.position == last_free and last_free != spawn and not player.is_moving, "The map edge did not stop the player: %s" % player.position)
	check(player.animated_sprite.animation == "idle_left", "Walks on the spot against a wall")
	Input.action_release("move_left")

	player.return_to_start(spawn)

	# Losing control in the middle of a step still ends on a tile.
	Input.action_press("move_right")
	while not player.is_moving:
		await process_frame
	player.set_movement_enabled(false)
	await create_timer(0.4).timeout
	Input.action_release("move_right")
	check(player.position == spawn + Vector2(32, 0) and not player.is_moving, "Stopped between tiles at %s" % player.position)
	if not failed:
		print("PASS: continuous walking, running, turning and stopping on the grid")
	quit(1 if failed else 0)
