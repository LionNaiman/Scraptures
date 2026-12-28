extends SceneTree

const MAIN = preload("res://scenes/main.tscn")
const ENGINE = preload("res://resources/modules/engine.tres")
const BATTERY = preload("res://resources/modules/battery.tres")
const ARMOR = preload("res://resources/modules/armor_plate.tres")
var battle: Battle
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)


func check_menu(modules: Array) -> void:
	var buttons := battle.action_menu.get_children()
	check(buttons.size() == 3 + modules.size(), "Unexpected action count")
	for action in ["BasicAttackButton", "GuardButton", "CaptureButton"]:
		check(battle.action_menu.get_node(action).is_visible_in_tree(), action)
	for i in modules.size():
		var button := battle.action_menu.get_node_or_null("ModuleMove%dButton" % (i + 1)) as Button
		check(button != null and button.text.begins_with(modules[i].granted_move.display_name), "Wrong move at slot %d" % i)


func press_six() -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_6
		event.pressed = pressed
		root.push_input(event, true)


func click(button: Button) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = button.get_global_transform_with_canvas() * (button.size / 2)
		event.pressed = pressed
		root.push_input(event, true)


func run() -> void:
	var main = MAIN.instantiate()
	root.add_child(main)
	main.get_node("FinalEncounter").scrapture_definition.enemy_pattern.clear() # Always attacks.
	battle = main.battle
	var player: ScraptureRuntime = main.selected_scrapture
	player.definition.attachment_capacity = 3 # Room for three moves in the menu.
	var encounter: EncounterTrigger = main.get_node("FinalEncounter")
	check(main.start_battle(encounter.scrapture_definition), "Start battle")
	var enemy := battle.enemy_scrapture
	check_menu([])
	battle.perform_basic_attack_round()
	check(enemy.current_health == enemy.get_final_max_health() - Battle.BASIC_ATTACK_DAMAGE, "Default attack")
	check(player.equip_module(ENGINE), "Equip Engine")
	check_menu([ENGINE])
	battle.action_menu.get_node("ModuleMove1Button").pressed.emit()
	check(enemy.current_health == enemy.get_final_max_health() - Battle.BASIC_ATTACK_DAMAGE - ENGINE.granted_move.damage, "Single granted move")
	check(player.equip_module(BATTERY), "Equip Battery")
	check_menu([ENGINE, BATTERY])
	check(player.equip_module(ARMOR), "Equip Armor Plate")
	check(player.get_remaining_capacity() == 0 and not player.equip_module(ENGINE.duplicate()), "Capacity exceeded")
	check_menu([ENGINE, BATTERY, ARMOR])
	await process_frame
	await process_frame
	var third := battle.action_menu.get_node("ModuleMove3Button") as Button
	enemy.current_health = enemy.get_final_max_health()
	player.current_health = player.get_final_max_health()
	battle.current_state = Battle.BattleState.RESOLVING
	click(third)
	press_six()
	check(player.current_health == player.get_final_max_health(), "Move ran during resolution")
	battle.current_state = Battle.BattleState.WAITING_FOR_PLAYER_ACTION
	for mouse in [true, false]:
		var hp := player.current_health
		if mouse:
			click(third)
		else:
			press_six()
		check(player.current_health == hp - battle.get_guarded_damage(Battle.BASIC_ATTACK_DAMAGE, ARMOR.granted_move.block_ratio), "Brace damage reduction")
		check(battle.result_label.text.contains(ARMOR.granted_move.display_name), "Expected Brace")
		check(enemy.current_health == enemy.get_final_max_health(), "Brace damaged the enemy")
	check(player.unequip_module(ENGINE), "Remove Engine")
	check_menu([BATTERY, ARMOR])
	var hp := player.current_health
	press_six()
	check(player.current_health == hp, "Removed slot still active")
	enemy.current_health = 1
	battle.perform_capture_attempt()
	battle.acknowledge_result()
	main.inventory_screen.scrapture_selected.emit(enemy)
	check(main.start_battle(encounter.scrapture_definition), "Start battle with captured creature")
	check_menu([])
	check(enemy.equip_module(BATTERY), "Equip new active creature")
	check_menu([BATTERY])
	player.unequip_module(ARMOR)
	check_menu([BATTERY])
	if not failed:
		print("PASS: dynamic move count, state gates, third shortcut, effects and loadout changes")
	quit(1 if failed else 0)
