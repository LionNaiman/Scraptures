extends SceneTree

const BattleHelper = preload("res://tests/support/battle_helper.gd")
const MAIN = preload("res://scenes/main.tscn")
const FAST = preload("res://resources/scraptures/fast_wild_scrapture.tres")
const ARMOR = preload("res://resources/modules/armor_plate.tres")
var failed := false


func _initialize() -> void:
	BattlePresenter.animated = false
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func hold() -> void:
	Input.action_press("interact")
	await create_timer(1.0).timeout
	Input.action_release("interact")
	await process_frame
	await process_frame


func run() -> void:
	var main = MAIN.instantiate()
	main.get_node("Story").skip_intro = true
	root.add_child(main)
	for encounter: EncounterTrigger in main.find_children("*", "EncounterTrigger", true, false):
		encounter.wander_enabled = false
	var player: Player = main.player
	var station: RepairStation = main.get_node("RepairStation")
	var starter: ScraptureRuntime = main.selected_scrapture
	main.start_battle(FAST)
	var captured: ScraptureRuntime = main.battle.enemy_scrapture
	BattleHelper.capture(main.battle)
	starter.equip_module(ARMOR)
	starter.current_health = 1

	# Stand on the station's tile, facing the bench.
	check((station.global_position - player.global_position).posmod(player.cell_size) == Vector2.ZERO, "Station is off the spawn's grid")
	player.global_position = station.global_position
	player.facing_direction = Vector2.UP
	await physics_frame
	await process_frame
	await process_frame
	var interactor: Interactor = player.get_node("Interactor")
	check(interactor.target == station, "The bench is not offered")
	await hold()
	check(starter.current_health == 1 and interactor.label.text == "You need a repair part", "Repaired without a part")

	main.repair_parts = 2
	check(starter.current_health == 1, "Repaired before the key was held")
	await hold()
	for member: ScraptureRuntime in main.scrapture_party:
		check(member.current_health == member.get_final_max_health(), "Party member not healed")
	check(starter.current_health == 30, "Armor bonus not included")
	check(main.repair_parts == 1, "Parts left: %d" % main.repair_parts)
	check(station.label.text == "Party repaired!", "Missing repair message")
	check(player.movement_enabled, "Station locked movement")
	await hold()
	check(main.repair_parts == 1 and interactor.label.text == "Party is at full Health", "Paid at full Health")
	station.message_timer.timeout.emit()
	check(station.label.text == RepairStation.IDLE_TEXT, "Message did not reset")

	main.start_battle(FAST)
	starter.current_health = 1
	station.complete()
	check(starter.current_health == 1 and main.repair_parts == 1, "Station healed during battle")
	if not failed:
		print("PASS: repair station repairs the party for one part")
	quit(1 if failed else 0)
