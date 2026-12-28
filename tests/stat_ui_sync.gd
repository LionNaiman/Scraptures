extends SceneTree

const BattleHelper = preload("res://tests/support/battle_helper.gd")
const SLOW = preload("res://resources/scraptures/slow_wild_scrapture.tres")
const MAIN = preload("res://scenes/main.tscn")
const ARMOR = preload("res://resources/modules/armor_plate.tres")
const ENGINE = preload("res://resources/modules/engine.tres")
const BATTERY = preload("res://resources/modules/battery.tres")
var screen: InventoryScreen
var failed := false


func _initialize() -> void:
	BattlePresenter.animated = false
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func check_panel(member: ScraptureRuntime) -> void:
	var panel := screen.loadout_panel
	var health := "Health: %d / %d" % [member.current_health, member.get_final_max_health()]
	check(panel.health_label.text == health, "Expected %s, displayed %s" % [health, panel.health_label.text])
	check(panel.name_label.text == member.definition.display_name, "Selected name")
	check(panel.speed_label.text == "Speed: %d" % member.get_final_speed(), "Selected speed")
	check(panel.energy_label.text == "Max Energy: %d" % member.get_max_energy(), "Selected Energy")
	check(panel.capacity_label.text == "Capacity: %d / %d" % [
		member.get_used_capacity(), member.definition.attachment_capacity], "Selected capacity")
	check(panel.weight_label.text.begins_with("Weight: %d / %d" % [
		member.get_total_weight(), member.definition.carry_limit]), "Selected weight")
	check(screen.portrait.attached.map(func(item): return item.module) == member.equipped_modules, "Equipment count")


func run() -> void:
	var main = MAIN.instantiate()
	main.get_node("Story").skip_intro = true
	root.add_child(main)
	SLOW.enemy_pattern.clear() # Always attacks.
	screen = main.inventory_screen
	var starter: ScraptureRuntime = main.selected_scrapture
	starter.definition.attachment_capacity = 3 # Room for all three modules.
	screen.display_scrapture(starter)
	var battle: Battle = main.battle
	check_panel(starter)
	main.start_battle(SLOW)
	battle.perform_basic_attack_round()
	check_panel(starter)
	var enemy := battle.enemy_scrapture
	starter.equip_module(ARMOR)
	check_panel(starter)
	check(battle.player_health_bar.max_value == starter.get_final_max_health(), "Battle max HP")
	starter.equip_module(ENGINE)
	check_panel(starter)
	starter.equip_module(BATTERY)
	check_panel(starter)
	starter.current_health = starter.get_final_max_health()
	starter.unequip_module(ARMOR)
	check_panel(starter)
	enemy.take_damage(enemy.current_health - 1)
	check(battle.enemy_health_bar.value == 1, "Battle enemy HP")
	BattleHelper.capture(battle)
	check_panel(starter)
	for i in range(3):
		screen.scrapture_selected.emit(main.scrapture_party[0])
		screen.scrapture_selected.emit(main.scrapture_party[1])
		for pressed in [true, false, true, false]:
			var event := InputEventKey.new()
			event.physical_keycode = KEY_I
			event.pressed = pressed
			root.push_input(event, true)
		starter.take_damage(1)
		check_panel(enemy)
		for connection in starter.health_changed.get_connections() + starter.changed.get_connections():
			check(connection.callable.get_object() != screen, "Inventory still observes previous member")
		for notification: Signal in [enemy.health_changed, enemy.changed]:
			var listeners := 0
			for connection in notification.get_connections():
				if connection.callable.get_object() == screen:
					listeners += 1
			check(listeners == 1, "Expected one inventory subscription on selected member")
	main.start_battle(SLOW)
	enemy.current_health = 1
	battle.perform_guard_round()
	battle.recover_button.pressed.emit()
	check(enemy.current_health == enemy.get_final_max_health(), "Recovered selected member")
	check_panel(enemy)
	screen.scrapture_selected.emit(main.scrapture_party[0])
	check(starter.current_health == starter.get_final_max_health(), "Recovered other member")
	check_panel(starter)
	if not failed:
		print("PASS: runtime health and equipment synchronized across battle and party UI")
	quit(1 if failed else 0)
