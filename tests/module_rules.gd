extends SceneTree

const BattleHelper = preload("res://tests/support/battle_helper.gd")
const MAIN = preload("res://scenes/main.tscn")
const ENGINE = preload("res://resources/modules/engine.tres")
const BATTERY = preload("res://resources/modules/battery.tres")
const ARMOR = preload("res://resources/modules/armor_plate.tres")
const FAST = preload("res://resources/scraptures/fast_wild_scrapture.tres")
const SLOW = preload("res://resources/scraptures/slow_wild_scrapture.tres")
var failed := false


func _initialize() -> void:
	BattlePresenter.animated = false
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func run() -> void:
	var main = MAIN.instantiate()
	main.get_node("Story").skip_intro = true
	root.add_child(main)
	var battle: Battle = main.battle
	var screen: InventoryScreen = main.inventory_screen
	var starter: ScraptureRuntime = main.selected_scrapture
	for module in [ENGINE, ENGINE, BATTERY, ARMOR]:
		main.module_inventory.add_module(module)

	# Fast Wild acts first until the Engine is equipped.
	main.start_battle(FAST)
	var fast := battle.enemy_scrapture
	check(battle.get_first_scrapture() == fast, "Fast Wild should outspeed the bare Starter")
	screen.equip_requested.emit(ENGINE)
	check(starter.equipped_modules == [ENGINE], "Engine equipped")
	check(battle.get_first_scrapture() == starter, "Engine should outspeed Fast Wild")
	BattleHelper.capture(battle)

	# A duplicate is refused and stays in the inventory.
	screen.equip_requested.emit(ENGINE)
	check(starter.equipped_modules == [ENGINE], "Duplicate Engine equipped")
	check(main.module_inventory.has_module(ENGINE), "Refused duplicate was lost")
	check(screen.find_children("*", "Label", true, false).any(
		func(label): return label.text == "Engine is already equipped."), "Duplicate message")

	# Two different modules fit; the third is refused.
	screen.equip_requested.emit(ARMOR)
	check(starter.equipped_modules == [ENGINE, ARMOR], "Two modules should fit")
	screen.equip_requested.emit(BATTERY)
	check(starter.equipped_modules.size() == 2, "Third module equipped")
	check(main.module_inventory.has_module(BATTERY), "Refused module was lost")
	check(screen.find_children("*", "Label", true, false).any(
		func(label): return label.text == "Not enough Attachment Capacity."), "Capacity message")

	# The spare copy fits on another Scrapture.
	screen.scrapture_selected.emit(fast)
	screen.equip_requested.emit(ENGINE)
	check(fast.equipped_modules == [ENGINE], "Spare Engine on another Scrapture")
	screen.scrapture_selected.emit(starter)

	# Slow Wild guards, then lands a heavy hit: Guard takes 3 and Brace takes 1.
	for use_brace in [false, true]:
		main.start_battle(SLOW)
		battle.perform_guard_round()
		var health := starter.current_health
		if use_brace:
			battle.perform_granted_move_round(ARMOR.granted_move)
		else:
			battle.perform_guard_round()
		var expected := 1 if use_brace else 3
		check(health - starter.current_health == expected, "Heavy hit through %s should deal %d, dealt %d" % [
			"Brace" if use_brace else "Guard", expected, health - starter.current_health])
		BattleHelper.capture(battle)
	check(battle.get_guarded_damage(Battle.BASIC_ATTACK_DAMAGE) == 2, "Guard against a normal hit")
	check(battle.get_guarded_damage(Battle.BASIC_ATTACK_DAMAGE, ARMOR.granted_move.block_ratio) == 1, "Brace against a normal hit")

	if not failed:
		print("PASS: capacity, duplicates, guard strength and turn order")
	quit(1 if failed else 0)
