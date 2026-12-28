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


func walk(action: String, player: Player) -> void:
	Input.action_press(action)
	while not player.is_moving:
		await process_frame
	Input.action_release(action)
	while player.is_moving:
		await physics_frame
	for tick in 3:
		await physics_frame


func run() -> void:
	var main = MAIN.instantiate()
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

	# Start a few steps away, on the grid the player walks from the spawn point.
	var start := station.global_position + Vector2(-1, 2) * player.cell_size
	check((start - player.global_position).posmod(player.cell_size) == Vector2.ZERO, "Station is off the spawn's grid")
	player.global_position = start
	await physics_frame
	await physics_frame
	# Walk there with real input to prove the station sits on the movement grid.
	await walk("move_right", player)
	await walk("move_up", player)
	check(starter.current_health == 1, "Healed before reaching the station")
	await walk("move_up", player)
	check(player.global_position == station.global_position, "Station is off the movement grid")
	for member: ScraptureRuntime in main.scrapture_party:
		check(member.current_health == member.get_final_max_health(), "Party member not healed")
	check(starter.current_health == 30, "Armor bonus not included")
	check(station.label.text == "Party repaired!", "Missing repair message")
	check(player.movement_enabled, "Station locked movement")

	station.body_entered.emit(player)
	check(station.label.text == "Party is at full health.", "Missing full-health message")
	station.message_timer.timeout.emit()
	check(station.label.text == RepairStation.IDLE_TEXT, "Message did not reset")

	main.start_battle(FAST)
	starter.current_health = 1
	station.body_entered.emit(player)
	check(starter.current_health == 1, "Station healed during battle")
	if not failed:
		print("PASS: repair station heals the party outside battle")
	quit(1 if failed else 0)
