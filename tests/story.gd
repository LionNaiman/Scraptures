extends SceneTree
# Dialogue, objectives, the arm screen, and Bolter following. The opening itself is played in map_route.gd.

const MAIN = preload("res://scenes/main.tscn")
const BattleHelper = preload("res://tests/support/battle_helper.gd")
const FAST = preload("res://resources/scraptures/fast_wild_scrapture.tres")
var main: Node
var failed := false


func _initialize() -> void:
	BattlePresenter.animated = false
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func press(code: int) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = pressed
		root.push_input(event, true)


func frames(count: int) -> void:
	for i in count:
		await process_frame


func run() -> void:
	main = MAIN.instantiate()
	main.get_node("Story").skip_intro = true
	root.add_child(main)
	for encounter: EncounterTrigger in main.find_children("*", "EncounterTrigger", true, false):
		encounter.wander_enabled = false
		encounter.monitoring = false
	var story: Story = main.story
	var player: Player = main.player
	await physics_frame
	await frames(2)

	# Every line in the script has a speaker, a text, and fits in the box.
	var box := story.dialogue_box
	var constants: Dictionary = (load("res://scripts/story/dialogue.gd") as GDScript).get_script_constant_map()
	for scene_name: String in constants:
		if constants[scene_name] is not Array:
			continue
		for line: Array in constants[scene_name]:
			check(line.size() == 2 and line[1] != "", "%s has an incomplete line" % scene_name)
			box.text_label.text = line[1]
			box.show()
			await process_frame
			check(box.text_label.get_line_count() <= 2, "Too long for the box: %s" % line[1])
	box.hide()

	# The first press completes a line, the second goes on.
	var finished := [false]
	var read := func() -> void:
		await box.say([["Zetz", "A line that takes a moment."], ["", "The end."]])
		finished[0] = true
	read.call()
	await process_frame
	check(box.visible and not box.is_line_complete(), "Line did not start")
	press(KEY_E)
	check(box.is_line_complete() and box.name_label.text == "Zetz", "First press did not complete the line")
	press(KEY_E)
	check(box.text_label.text == "The end." and not box.name_label.visible, "Second press did not go on")
	press(KEY_E)
	press(KEY_E)
	check(finished[0] and not box.visible, "Dialogue did not end")

	# Letting go of a part cancels, holding attaches.
	var screen := story.arm_screen
	screen.attach("Test", Story.GEAR, false)
	await frames(2)
	Input.action_press("interact")
	await create_timer(ArmScreen.HOLD_TIME * 0.5).timeout
	Input.action_release("interact")
	await create_timer(0.4).timeout
	check(screen.is_waiting and screen.held_time == 0.0, "Letting go did not cancel")
	Input.action_press("interact")
	await screen.attached
	Input.action_release("interact")
	await screen.closed
	check(not screen.visible, "Arm screen stayed open")

	# The arm follows the module rules.
	check(main.arm.get_remaining_capacity() == 1 and not main.arm.can_equip_module(Story.CORE), "Arm capacity")

	# Bolter follows at one tile, never through anything solid, also around corners.
	var companion := story.companion
	check(companion.visible and companion.position.distance_to(player.position) <= 33.0, "Bolter is not beside Zetz")
	for action: String in ["move_right", "move_up", "move_left", "move_down"]:
		Input.action_press(action)
		for i in 40:
			await process_frame
			var distance := companion.position.distance_to(player.position)
			check(distance <= 33.0, "Bolter is %d pixels away" % distance)
			check(not player.is_position_blocked_by_map(companion.position), "Bolter walks through something")
		Input.action_release(action)
	while player.is_moving:
		await process_frame
	await frames(3)
	check(companion.sprite.animation.begins_with("idle_"), "Bolter keeps walking on the spot")
	player.return_to_start(main.starting_position)
	await frames(2)
	check(companion.position.distance_to(player.position) <= 33.0, "Bolter was left behind")

	# The objective always names the next step.
	check(main.goal_label.text.contains("trunk"), main.goal_label.text)
	main.get_node("WorldSort/WorldMap/Salvage/CarTrunk").complete()
	check(main.goal_label.text.contains("Press I"), main.goal_label.text)
	main.inventory_screen.equip_requested.emit(main.module_inventory.modules[0])
	check(main.goal_label.text.contains("Win 2 more battles"), main.goal_label.text)
	for left in ["Win 1 more battle ", "gate in the north-east"]:
		main.start_battle(FAST)
		BattleHelper.capture(main.battle)
		check(main.goal_label.text.contains(left), main.goal_label.text)
	if not failed:
		print("PASS: dialogue, arm screen, objectives and Bolter following")
	quit(1 if failed else 0)
