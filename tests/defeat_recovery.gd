extends SceneTree

const BattleHelper = preload("res://tests/support/battle_helper.gd")
const SLOW = preload("res://resources/scraptures/slow_wild_scrapture.tres")
const MAIN = preload("res://scenes/main.tscn")
var failed := false


func _initialize() -> void:
	BattlePresenter.animated = false
	run.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)


func settle() -> void:
	for tick in range(4):
		await physics_frame


func run() -> void:
	var main = MAIN.instantiate()
	main.get_node("Story").skip_intro = true
	root.add_child(main)
	SLOW.enemy_pattern.clear() # Always attacks.
	var player: Player = main.player
	var spawn := player.global_position
	var battle: Battle = main.battle
	var starter: ScraptureRuntime = main.selected_scrapture
	var bus: SalvageSpot = main.get_node("WorldSort/WorldMap/Salvage/Bus")
	var trunk: SalvageSpot = main.get_node("WorldSort/WorldMap/Salvage/CarTrunk")
	var armor := bus.module
	bus.complete()
	check(main.try_equip_module_from_inventory(armor), "Equip collected armor")
	var spare := trunk.module
	trunk.complete()
	main.get_node("EncounterTrigger").body_entered.emit(player)
	var captured := battle.enemy_scrapture
	BattleHelper.capture(battle)
	await settle()

	for attempt in range(2):
		var encounter := main.get_node_or_null("WorldSort/SlowWildEncounter") as EncounterTrigger
		if encounter == null:
			push_error("Encounter missing on retry")
			quit(1)
			return
		player.global_position = encounter.global_position
		await settle()
		check(battle.is_active(), "Physics overlap starts retry battle")
		starter.current_health = 1
		captured.current_health = 1
		battle.perform_guard_round()
		check(starter.is_defeated() and battle.current_state == Battle.BattleState.DEFEATED, "Defeat persists")
		check(battle.result_label.is_visible_in_tree() and battle.result_label.text.contains("Defeat"), "Visible defeat")
		check(battle.recover_button.is_visible_in_tree() and not player.movement_enabled, "Recovery prompt locks movement")
		var key := InputEventKey.new()
		key.keycode = KEY_ENTER
		for pressed in [true, false]:
			key.pressed = pressed
			root.push_input(key, true)
		await settle()
		check(player.global_position == spawn and player.movement_enabled and not player.is_moving, "Player returned to start")
		check(not battle.is_active() and not battle.battle_ui.visible, "Battle closed")
		check(main.scrapture_party == [starter, captured], "Party identities and order")
		for member: ScraptureRuntime in main.scrapture_party:
			check(member.current_health == member.get_final_max_health(), "Party healed to calculated HP")
		check(starter.equipped_modules == [armor], "Armor preserved")
		check(main.module_inventory.get_count() == 1 and main.module_inventory.has_module(spare), "Inventory preserved")
		check(bus.is_searched and trunk.is_searched and not trunk.is_available(), "Searched spots stay searched")
		check(main.find_children("*", "EncounterTrigger", true, false).size() == 2, "Exactly two uncaptured encounters")
		check(not main.has_node("EncounterTrigger"), "Previously captured encounter stays consumed")

	Input.action_press("move_right")
	await settle()
	Input.action_release("move_right")
	for tick in range(20):
		await physics_frame
	check(player.global_position == spawn + Vector2.RIGHT * player.cell_size, "Movement input resumes")
	if not failed:
		print("PASS: repeated defeat, recovery, retry and ownership")
	quit(1 if failed else 0)
