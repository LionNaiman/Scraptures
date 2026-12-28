extends SceneTree

const SLOW = preload("res://resources/scraptures/slow_wild_scrapture.tres")
const MAIN = preload("res://scenes/main.tscn")
const ENGINE = preload("res://resources/modules/engine.tres")
const BATTERY = preload("res://resources/modules/battery.tres")
const ACTIONS = ["battle_basic_attack", "battle_guard", "battle_module_move",
	"battle_module_move_2"]
const BUTTONS = ["BasicAttackButton", "GuardButton", "ModuleMove1Button",
	"ModuleMove2Button"]
var failed := false


func _initialize() -> void:
	BattlePresenter.animated = false
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func key_event(code: int, pressed: bool) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	return event


func press_key(code: int) -> void:
	root.push_input(key_event(code, true), true)
	root.push_input(key_event(code, false), true)


func click(button: Button) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = button.get_global_transform_with_canvas() * (button.size / 2)
		event.pressed = pressed
		root.push_input(event, true)


func run() -> void:
	var main = MAIN.instantiate()
	main.get_node("Story").skip_intro = true
	root.add_child(main)
	SLOW.enemy_pattern.clear() # Always attacks.
	var battle: Battle = main.battle
	var player: ScraptureRuntime = main.selected_scrapture
	for i in ACTIONS.size():
		var event := key_event(KEY_1 + i, true)
		check(InputMap.has_action(ACTIONS[i]) and event.is_action_pressed(ACTIONS[i]), ACTIONS[i])
		for action in ["move_left", "move_right", "move_up", "move_down", "inventory"]:
			check(not event.is_action_pressed(action), "Shortcut conflicts with " + action)
		press_key(KEY_1 + i)
	press_key(KEY_W)
	check(not battle.is_active() and main.player.movement_enabled, "Overworld input state")
	check(player.equip_module(ENGINE) and player.equip_module(BATTERY), "Equip test moves")
	for use_mouse in [false, true]:
		check(main.start_battle(SLOW), "Start input test battle")
		await process_frame
		await process_frame
		var enemy := battle.enemy_scrapture
		battle.current_state = Battle.BattleState.RESOLVING
		press_key(KEY_1)
		check(enemy.current_health == enemy.get_final_max_health(), "Attack during resolution")
		battle.current_state = Battle.BattleState.WAITING_FOR_PLAYER_ACTION
		for i in ACTIONS.size():
			player.current_health = player.get_final_max_health()
			enemy.current_health = enemy.get_final_max_health()
			var hp := enemy.current_health
			if use_mouse:
				click(battle.action_menu.get_node(BUTTONS[i]))
			else:
				press_key(KEY_1 + i)
			var label := "%s (mouse=%s)" % [ACTIONS[i], use_mouse]
			match i:
				0: check(hp - enemy.current_health == Battle.BASIC_ATTACK_DAMAGE, label)
				1: check(enemy.current_health == hp and player.current_health ==
					player.get_final_max_health() - battle.get_guarded_damage(Battle.BASIC_ATTACK_DAMAGE), label)
				2: check(hp - enemy.current_health == ENGINE.granted_move.damage, label)
				3: check(hp - enemy.current_health == BATTERY.granted_move.damage, label)
		# Win, then pick a reward with the same device: mouse captures, keyboard salvages.
		enemy.current_health = 1
		press_key(KEY_1)
		await process_frame
		await process_frame
		check(battle.current_state == Battle.BattleState.CHOOSING_REWARD, "Reward choice after victory")
		var modules: int = main.module_inventory.get_count()
		if use_mouse:
			click(battle.capture_button)
			check(main.scrapture_party.has(enemy), "Capture with the mouse")
		else:
			for code in [KEY_DOWN, KEY_ENTER]:
				for pressed in [true, false]:
					var event := InputEventKey.new()
					event.keycode = code
					event.pressed = pressed
					root.push_input(event, true)
			check(main.module_inventory.get_count() == modules + 1, "Salvage with the keyboard")
		battle.acknowledge_result()
		check(not battle.is_active(), "Battle closed after the reward")
	if not failed:
		print("PASS: battle input mappings, keyboard actions, and mouse controls")
	quit(1 if failed else 0)
