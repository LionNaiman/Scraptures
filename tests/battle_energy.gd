extends SceneTree

const BattleHelper = preload("res://tests/support/battle_helper.gd")
const MAIN = preload("res://scenes/main.tscn")
const ENGINE = preload("res://resources/modules/engine.tres")
const BATTERY = preload("res://resources/modules/battery.tres")
const ARMOR = preload("res://resources/modules/armor_plate.tres")
const SLOW = preload("res://resources/scraptures/slow_wild_scrapture.tres")
var battle: Battle
var starter: ScraptureRuntime
var failed := false


func _initialize() -> void:
	BattlePresenter.animated = false
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func check_energy(expected: int, message: String) -> void:
	check(starter.current_energy == expected, "%s: expected %d Energy, got %d" % [message, expected, starter.current_energy])
	check(battle.player_energy_label.text == "Energy: %d / %d" % [expected, starter.get_max_energy()], message + " label")


func press_key(code: int) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = pressed
		root.push_input(event, true)


func run() -> void:
	var main = MAIN.instantiate()
	main.get_node("Story").skip_intro = true
	root.add_child(main)
	battle = main.battle
	starter = main.selected_scrapture

	# Maximum Energy follows the equipped modules.
	for case in [[[], 4], [[ENGINE], 3], [[BATTERY], 7], [[ARMOR], 4], [[ENGINE, BATTERY], 6]]:
		for module in case[0]:
			check(starter.equip_module(module), "Equip")
		check(starter.get_max_energy() == case[1], "Maximum Energy for %d modules" % case[0].size())
		for module in case[0]:
			starter.unequip_module(module)
	check(starter.get_max_energy() == 4, "Unequipping restores the maximum")
	var drain := ModuleDefinition.new()
	drain.power = -10
	starter.equip_module(drain)
	check(starter.get_max_energy() == 1, "Maximum never drops below 1")
	starter.unequip_module(drain)

	# Engine only: Ram spends everything, then both attacks are locked.
	starter.equip_module(ENGINE)
	check(main.start_battle(SLOW), "Start battle")
	var enemy := battle.enemy_scrapture
	var ram: Button = battle.module_move_buttons[0]
	check_energy(3, "Full at battle start")
	check(ram.text == "Engine Ram (3)" and battle.basic_attack_button.text == "Basic Attack (1)", "Costs on buttons")
	battle.perform_granted_move_at_index(0)
	check_energy(0, "After Ram")
	check(ram.disabled and battle.basic_attack_button.disabled, "Unaffordable buttons stay enabled")
	check(not battle.action_menu.get_node("GuardButton").disabled, "Guard is always available")
	var enemy_health := enemy.current_health
	var health := starter.current_health
	var turn := battle.enemy_turn
	for key in [KEY_1, KEY_3]:
		press_key(key)
		check(battle.result_label.text.contains("Not enough Energy"), "Refusal message")
		check(battle.result_label.text.contains("heavy hit"), "Heavy-hit warning survives a refusal")
	check(enemy.current_health == enemy_health and starter.current_health == health and battle.enemy_turn == turn,
		"Refused attack used a turn")

	# Guard restores 2 and stops at the maximum.
	press_key(KEY_2)
	check_energy(2, "After Guard")
	check(battle.result_label.text.contains("+2 Energy"), "Restore message")
	check(ram.disabled and not battle.basic_attack_button.disabled, "Only Basic Attack is affordable")
	battle.perform_guard_round()
	check_energy(3, "Guard stops at the maximum")
	check(not ram.disabled, "Ram available again")
	battle.perform_basic_attack_round()
	check_energy(2, "After Basic Attack")
	BattleHelper.capture(battle)

	# Energy refills between battles, and Brace restores it too.
	starter.equip_module(ARMOR)
	starter.current_health = starter.get_final_max_health()
	check(main.start_battle(SLOW), "Start second battle")
	check_energy(3, "Refilled for the next battle")
	battle.perform_granted_move_at_index(0)
	battle.perform_granted_move_at_index(1)
	check_energy(2, "After Brace")
	enemy = battle.enemy_scrapture
	BattleHelper.capture(battle)

	# A captured Scrapture fights with its own Energy.
	main.inventory_screen.scrapture_selected.emit(enemy)
	enemy.current_health = enemy.get_final_max_health()
	check(main.start_battle(SLOW), "Start battle with captured Scrapture")
	check(battle.player_energy_label.text == "Energy: 4 / 4", "Captured Scrapture Energy")
	check(starter.energy_changed.get_connections().is_empty(), "Battle still observes the previous fighter")

	if not failed:
		print("PASS: Energy maximum, costs, refusal, recovery and refill")
	quit(1 if failed else 0)
