extends SceneTree
# Checks what the player can reach on the map, then plays from start to restart with real key presses.

const MAIN = preload("res://scenes/main.tscn")
const DIRECTIONS := {
	"move_up": Vector2.UP, "move_down": Vector2.DOWN,
	"move_left": Vector2.LEFT, "move_right": Vector2.RIGHT,
}
const GROUND := Rect2(0, 0, 1536, 1024)
const EXIT_YARD := Rect2(1040, 0, 496, 336) # Behind the gate.
const CELL := 32.0
var main: Node
var player: Player
var battle: Battle
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func press(code: int) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		root.push_input(event, true)


# Every cell the player can walk to, mapped to the move that got there.
func explore(avoid: Array[Vector2] = []) -> Dictionary:
	var came_from := {player.global_position: ""}
	var queue: Array[Vector2] = [player.global_position]
	while not queue.is_empty():
		var cell: Vector2 = queue.pop_front()
		for action: String in DIRECTIONS:
			var next: Vector2 = cell + DIRECTIONS[action] * CELL
			if came_from.has(next) or player.is_position_blocked_by_map(next):
				continue
			if avoid.any(func(spot: Vector2) -> bool: return spot.distance_to(next) < CELL):
				continue
			came_from[next] = action
			queue.append(next)
			if came_from.size() > 2000:
				check(false, "The player can walk off the map")
				return came_from
	return came_from


# True if walking the grid can touch the area.
func reaches(cells: Dictionary, area: Node2D) -> bool:
	return cells.keys().any(func(cell: Vector2) -> bool: return cell.distance_to(area.global_position) <= CELL / 2)


func walk_to(area: Node2D) -> void:
	var goal := area.global_position
	await walk_where(func(cell: Vector2) -> bool: return cell.distance_to(goal) <= CELL / 2, area)


# The direction from which a cell faces the spot, or zero.
func get_facing(cell: Vector2, spot: Interactable) -> Vector2:
	for direction: Vector2 in DIRECTIONS.values():
		if player.get_solid_at(cell + direction * CELL) == spot.body:
			return direction
	return Vector2.ZERO


# Walks up to the spot, turns to it and holds the key, like a player.
func search(spot: Interactable) -> void:
	var done := [false]
	spot.completed.connect(func(_spot: Interactable) -> void: done[0] = true, CONNECT_ONE_SHOT)
	await walk_where(func(cell: Vector2) -> bool: return get_facing(cell, spot) != Vector2.ZERO, spot)
	var action: String = DIRECTIONS.find_key(get_facing(player.global_position, spot))
	Input.action_press(action)
	await process_frame
	await process_frame
	Input.action_release(action)
	Input.action_press("interact")
	Engine.time_scale = 4.0
	for frame in 600:
		if done[0]:
			break
		await process_frame
	Engine.time_scale = 1.0
	Input.action_release("interact")
	check(done[0], "%s was not used" % spot.name)
	await process_frame


func walk_where(is_goal: Callable, area: Node2D) -> void:
	var avoid: Array[Vector2] = []
	for encounter: EncounterTrigger in main.find_children("*", "EncounterTrigger", true, false):
		if encounter != area:
			avoid.append(encounter.global_position)
	var cells := explore(avoid)
	var cell := Vector2.INF
	for candidate: Vector2 in cells:
		if is_goal.call(candidate):
			cell = candidate
			break
	if cell == Vector2.INF:
		check(false, "No way to %s" % area.name)
		return
	var steps: Array[String] = []
	while cells[cell] != "":
		steps.push_front(cells[cell])
		cell -= DIRECTIONS[cells[cell]] * CELL
	for action in steps:
		Input.action_press(action)
		while not player.is_moving:
			await process_frame
		Input.action_release(action)
		while player.is_moving:
			await process_frame
	for tick in 4:
		await physics_frame


# Lets the battle animation finish, sped up the way a player would.
func watch() -> void:
	while battle.is_presenting():
		battle.presenter.hurry()
		await process_frame


# Attacks with the strongest affordable move and blocks announced heavy hits, using the number keys.
func fight() -> void:
	Engine.time_scale = 4.0 # The animations still play in full, only sooner.
	await watch()
	check(battle.is_active(), "Contact did not start a battle")
	for turn in 40:
		if battle.current_state != Battle.BattleState.WAITING_FOR_PLAYER_ACTION:
			break
		var me := battle.player_scrapture
		var heavy := battle.choose_enemy_action() == ScraptureDefinition.EnemyAction.HEAVY_ATTACK
		var key := KEY_1
		var damage := Battle.BASIC_ATTACK_DAMAGE
		if heavy or me.current_energy < 1:
			key = KEY_2
		var moves := me.get_granted_moves()
		for i in moves.size():
			var is_guard := moves[i].move_kind == MoveDefinition.MoveKind.GUARD
			if key == KEY_2 and is_guard:
				key = KEY_3 + i
				break
			if key != KEY_2 and not is_guard and moves[i].energy_cost <= me.current_energy and moves[i].damage > damage:
				key = KEY_3 + i
				damage = moves[i].damage
		press(key)
		await watch()
	Engine.time_scale = 1.0


# Plays the opening: reads the dialogue, walks to the car wreck, and attaches the three parts.
func play_opening() -> void:
	var story: Story = main.story
	check(not story.skip_intro, "The real game skips the opening")
	check(main.scrapture_party.is_empty() and not main.has_arm, "The game does not start empty-handed")
	Engine.time_scale = 6.0
	var trunk: SalvageSpot = main.get_node("WorldSort/WorldMap/Salvage/CarTrunk")
	var saw_refusal := false
	var attached := [0]
	story.arm_screen.closed.connect(func() -> void: attached[0] += 1)
	for frame in 6000:
		if story.is_bolter_here and not story.is_scene_playing:
			break
		if story.dialogue_box.visible:
			press(KEY_E)
		if story.arm_screen.is_waiting and not story.arm_screen.needs_release:
			Input.action_press("interact")
		else:
			Input.action_release("interact")
		if player.movement_enabled and not saw_refusal:
			press(KEY_I)
			check(not main.inventory_screen.visible, "The loadout opened without a Scrapture")
			player.move_duration = 0.25
			Input.action_press("move_right")
			for step in 600:
				if player.position.x >= trunk.global_position.x - 80.0 or not player.movement_enabled:
					break
				await process_frame
			Input.action_release("move_right")
			while player.is_moving:
				await process_frame
			saw_refusal = true
		await process_frame
	Input.action_release("interact")
	Engine.time_scale = 1.0
	check(attached[0] == 3, "Parts attached: %d" % attached[0])
	check(story.is_bolter_here and main.has_arm and main.arm.equipped_modules.size() == 1, "The opening did not finish")
	check(player.animated_sprite.sprite_frames == Player.LOOK_FRAMES[Player.Look.JUNK_ARM], "Zetz does not wear the arm")
	check(main.scrapture_party.size() == 1 and player.movement_enabled, "Bolter did not join")
	check(main.goal_label.visible and main.goal_label.text.contains("trunk"), "Objective: " + main.goal_label.text)


func run() -> void:
	change_scene_to_packed(MAIN)
	await process_frame
	await process_frame
	main = current_scene
	player = main.player
	battle = main.battle
	var encounters := main.find_children("*", "EncounterTrigger", true, false)
	for encounter: EncounterTrigger in encounters:
		encounter.wander_enabled = false
	for encounter: EncounterTrigger in encounters:
		while encounter.is_moving: # A hop may have started before wandering was turned off.
			await process_frame
	await physics_frame
	await physics_frame
	await play_opening()

	# What can be reached while the gate is closed, and after it opens.
	var fox: EncounterTrigger = main.get_node("EncounterTrigger")
	var turtle: EncounterTrigger = main.get_node("WorldSort/SlowWildEncounter")
	var boss: EncounterTrigger = main.get_node("FinalEncounter")
	var station: RepairStation = main.get_node("RepairStation")
	var gate: Gate = main.get_node("Gate")
	var closed := explore()
	for area: Node2D in [fox, turtle]:
		check(reaches(closed, area), "%s cannot be reached" % area.name)
	var spots := {}
	for spot: SalvageSpot in main.get_salvage_spots():
		spots[spot.name] = spot
		check(closed.keys().any(func(cell: Vector2) -> bool: return get_facing(cell, spot) != Vector2.ZERO), "%s cannot be searched" % spot.name)
	check(spots.size() == 7, "Salvage spots: %d" % spots.size())
	check(closed.keys().any(func(cell: Vector2) -> bool: return get_facing(cell, station) != Vector2.ZERO), "The repair station cannot be used")
	check(not reaches(closed, boss), "The boss can be reached while the gate is closed")
	check(closed.keys().all(func(cell: Vector2) -> bool: return GROUND.has_point(cell)), "The player can leave the ground")
	check(closed.keys().all(func(cell: Vector2) -> bool: return not EXIT_YARD.has_point(cell)), "There is a way around the gate")
	# Everything standing in the yard is solid, and nobody can hide behind it.
	var objects := main.get_node("WorldSort/WorldMap/Objects")
	check(objects.get_child_count() > 150, "Props: %d" % objects.get_child_count())
	for prop: Prop in objects.get_children():
		check(player.is_position_blocked_by_map(prop.global_position + Vector2(0, -16)), "%s is not solid" % prop.name)
		var picture: Sprite2D = prop.get_node("Visual")
		var half_width := picture.texture.get_width() / 2.0 - 4.0
		var top := prop.global_position.y + 4.0 - picture.texture.get_height()
		for cell: Vector2 in closed:
			var feet := cell.y + 12.0
			if cell.y < prop.global_position.y and absf(cell.x - prop.global_position.x) < half_width:
				check(top > feet - 30.0, "%s hides the player at %s" % [prop.name, cell])
	gate.collision_shape.disabled = true
	await physics_frame
	await physics_frame
	check(reaches(explore(), boss), "The boss cannot be reached through the open gate")
	gate.collision_shape.disabled = false
	await physics_frame
	await physics_frame

	# The camera belongs to the player and never shows past the ground.
	var camera: Camera2D = player.get_node("Camera2D")
	check(root.get_camera_2d() == camera, "Another camera took over")
	check(Rect2(camera.limit_left, camera.limit_top, camera.limit_right - camera.limit_left, camera.limit_bottom - camera.limit_top) == GROUND, "Camera limits do not match the ground")

	# Play the whole route. Faster steps keep the test short, but one slow frame must never cover a whole tile.
	player.move_duration = 0.06
	await search(spots.CarTrunk)
	await search(spots.PartPile)
	check(main.module_inventory.get_count() == 1, "Engine not collected")
	main.inventory_screen.equip_requested.emit(main.module_inventory.modules[0])
	await walk_to(fox)
	await fight()
	battle.capture_button.pressed.emit()
	await watch()
	battle.continue_button.pressed.emit()
	check(main.scrapture_party.size() == 2, "Fast Wild not captured")
	await search(spots.Bus)
	main.inventory_screen.equip_requested.emit(main.module_inventory.modules[0])
	check(main.starter_scrapture.equipped_modules.size() == 2, "Engine and Armor Plate not equipped")
	await walk_to(turtle)
	await fight()
	battle.salvage_button.pressed.emit()
	await watch()
	battle.continue_button.pressed.emit()
	check(gate.is_open, "Two wins did not open the gate")
	for spot_name: String in ["Fridge", "ScrapHeap", "TarpCrates", "WashingMachine"]:
		await search(spots[spot_name])
	check(main.repair_parts == 4, "Repair parts found: %d" % main.repair_parts)
	await search(station)
	check(main.repair_parts == 3, "The station did not cost a part")
	for member: ScraptureRuntime in main.scrapture_party:
		check(member.current_health == member.get_final_max_health(), "Station did not heal the party")
	var companion: Companion = main.story.companion
	check(companion.visible and companion.position.distance_to(player.position) <= 33.0, "Bolter did not follow")
	check(main.goal_label.text.contains("gate"), "Objective: " + main.goal_label.text)
	await walk_to(boss)
	await fight()
	battle.continue_button.pressed.emit()
	check(main.boss_defeated and main.end_screen.visible, "No ending after the boss")
	main.end_screen.play_again_button.pressed.emit()
	await process_frame
	await process_frame
	check(current_scene != main and current_scene.battles_won == 0 and current_scene.repair_parts == 0 and current_scene.get_salvage_spots().all(func(spot: SalvageSpot) -> bool: return not spot.is_searched), "Restart is not a fresh game")
	if not failed:
		print("PASS: map reachability and the full route from start to restart")
	quit(1 if failed else 0)
