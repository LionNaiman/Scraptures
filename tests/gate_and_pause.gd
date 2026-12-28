extends SceneTree

const BattleHelper = preload("res://tests/support/battle_helper.gd")
const MAIN = preload("res://scenes/main.tscn")
const FAST = preload("res://resources/scraptures/fast_wild_scrapture.tres")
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
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		root.push_input(event, true)


func run() -> void:
	# Skips the opening, but stays the current scene so that restarting works.
	var first := MAIN.instantiate()
	first.get_node("Story").skip_intro = true
	root.add_child(first)
	current_scene = first
	await process_frame
	await process_frame
	var main := current_scene
	var player: Player = main.player
	var battle: Battle = main.battle
	var gate: Gate = main.get_node("Gate")
	for encounter: EncounterTrigger in main.find_children("*", "EncounterTrigger", true, false):
		encounter.wander_enabled = false
		encounter.monitoring = false

	# The gate stops the player until enough battles are won.
	await physics_frame
	await physics_frame
	check(player.is_position_blocked_by_map(gate.global_position), "Closed gate does not block")
	check(gate.label.text == "Win 2 more battles", gate.label.text)
	main.start_battle(FAST)
	main.selected_scrapture.current_health = 1
	battle.perform_guard_round()
	battle.recover_button.pressed.emit()
	check(gate.label.text == "Win 2 more battles", "A defeat counted as a win")
	main.start_battle(FAST)
	BattleHelper.capture(battle)
	check(not gate.is_open and gate.label.text == "Win 1 more battle", "One win: " + gate.label.text)
	main.start_battle(FAST)
	BattleHelper.capture(battle)
	await physics_frame
	await physics_frame
	check(gate.is_open and not gate.label.visible, "Gate did not open")
	check(not player.is_position_blocked_by_map(gate.global_position), "Open gate still blocks")
	await create_timer(0.9).timeout
	check(not gate.doors_opened and gate.get_node("LeftDoor").scale.x == 1.0, "Gate opened while the player was too far away to see it")
	player.global_position = gate.global_position + Vector2(16, 96)
	await create_timer(1.0).timeout
	check(gate.doors_opened and gate.get_node("LeftDoor").scale.x < 0.2 and gate.get_node("RightDoor").scale.x < 0.2, "Doors did not swing open when the player came close")

	# Esc pauses and resumes. An open loadout screen closes first.
	press(KEY_I)
	check(main.inventory_screen.visible, "Loadout opens")
	press(KEY_ESCAPE)
	check(not main.inventory_screen.visible and not paused and player.movement_enabled, "Esc closes the loadout first")
	press(KEY_ESCAPE)
	check(paused and main.pause_menu.visible, "Esc pauses")
	press(KEY_I)
	check(not main.inventory_screen.visible, "Loadout opened while paused")
	press(KEY_ESCAPE)
	check(not paused and not main.pause_menu.visible, "Esc resumes")

	# Pausing a battle changes nothing in it.
	main.start_battle(FAST)
	press(KEY_ESCAPE)
	var health := battle.enemy_scrapture.current_health
	press(KEY_1)
	check(battle.enemy_scrapture.current_health == health, "Attacked while paused")
	main.pause_menu.resume_button.pressed.emit()
	press(KEY_1)
	check(battle.enemy_scrapture.current_health < health, "Battle did not resume")

	press(KEY_ESCAPE)
	main.pause_menu.restart_button.pressed.emit()
	await process_frame
	await process_frame
	check(not paused and current_scene != main and current_scene.battles_won == 0, "Restart from the pause menu")
	check(not current_scene.get_node("Gate").is_open, "Gate stayed open after restart")
	if not failed:
		print("PASS: gate progress, pause, resume and restart")
	quit(1 if failed else 0)
