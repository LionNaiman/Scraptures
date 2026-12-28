extends SceneTree

const MainController = preload("res://scripts/main.gd")
const BattleHelper = preload("res://tests/support/battle_helper.gd")
const MAIN_SCENE = preload("res://scenes/main.tscn")

var failures: int = 0


func _initialize() -> void:
	BattlePresenter.animated = false
	_run.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var main: MainController = MAIN_SCENE.instantiate()
	main.get_node("Story").skip_intro = true
	root.add_child(main)
	var first: EncounterTrigger = main.get_node("EncounterTrigger")
	var other: EncounterTrigger = main.get_node("WorldSort/SlowWildEncounter")
	first.wander_enabled = false
	other.wander_enabled = false
	var player := main.player
	var battle := main.battle
	var starter := main.selected_scrapture
	var spawn := player.global_position

	main.selected_scrapture = null
	first.body_entered.emit(player)
	check(not first.is_queued_for_deletion(), "No selection consumed the encounter")
	check(not battle.is_active(), "No selection started a battle")

	main.selected_scrapture = starter
	starter.take_damage(starter.current_health)
	player.global_position = first.global_position
	await settle_physics()
	check(is_instance_valid(first), "Defeated starter lost the encounter after contact")
	check(not battle.is_active() and player.movement_enabled, "Defeated entry changed overworld state")
	if not is_instance_valid(first):
		quit(1)
		return
	check(first.overlaps_body(player), "Defeated-entry test did not reach the encounter")

	player.global_position = spawn
	await settle_physics()
	starter.current_health = starter.get_final_max_health()
	main.inventory_screen.visible = true
	# Deliver a second contact synchronously, while the first battle is opening.
	battle.battle_ui.visibility_changed.connect(
		func(): other.body_entered.emit(player), CONNECT_ONE_SHOT
	)
	first.body_entered.emit(player)
	var enemy := battle.enemy_scrapture
	check(battle.is_active() and battle.player_scrapture == starter, "Healthy entry failed")
	check(first.is_queued_for_deletion(), "Accepted encounter was retained")
	check(not other.is_queued_for_deletion(), "Nested contact consumed a second encounter")
	check(not player.movement_enabled and not main.inventory_screen.visible, "Battle entry did not lock exploration")
	if enemy == null:
		quit(1)
		return
	check(enemy.definition == first.scrapture_definition, "Battle started with the wrong encounter")

	other.body_entered.emit(player)
	first.body_entered.emit(player)
	check(not other.is_queued_for_deletion(), "Active battle consumed a second encounter")
	check(battle.enemy_scrapture == enemy and main.enemy_scrapture == enemy, "Repeated contact replaced the enemy")

	battle.choose_capture()
	check(battle.is_active() and main.scrapture_party.size() == 1, "Enemy was captured before the battle was won")
	battle.perform_basic_attack_round()
	check(enemy.current_health < enemy.get_final_max_health(), "Attack did not damage the enemy")
	BattleHelper.capture(battle)
	check(not battle.is_active() and player.movement_enabled, "Capture failed to restore exploration")
	check(main.scrapture_party.size() == 2 and main.scrapture_party.has(enemy), "Capture did not add the enemy once")

	# queue_free is deferred. The accepted trigger can still receive contact this frame.
	first.body_entered.emit(player)
	check(not battle.is_active(), "Consumed encounter restarted after same-frame capture")
	await settle_physics()
	check(not is_instance_valid(first), "Consumed encounter survived frame cleanup")
	if not is_instance_valid(other):
		push_error("Rejected encounter did not survive frame cleanup")
		quit(1)
		return

	# Retry the previously rejected encounter through a real Area2D overlap.
	main.inventory_screen.scrapture_selected.emit(enemy)
	player.global_position = other.global_position
	await settle_physics()
	check(battle.is_active() and battle.enemy_scrapture != enemy, "Rejected encounter could not start a later battle")
	check(not is_instance_valid(other), "Later accepted encounter survived frame cleanup")
	if battle.is_active():
		check(battle.player_scrapture == enemy, "Battle ignored the selected captured Scrapture")
		battle.enemy_scrapture.take_damage(battle.enemy_scrapture.current_health - 1)
		battle.perform_basic_attack_round()
		battle.choose_salvage()
		battle.acknowledge_result()
		check(not battle.is_active() and player.movement_enabled, "Victory failed to restore exploration")
		check(main.scrapture_party.size() == 2, "Salvage added the enemy to the party")

	if failures == 0:
		print("PASS: encounter lifecycle, attack, capture, and victory")
	quit(0 if failures == 0 else 1)


func settle_physics() -> void:
	for tick in range(3):
		await physics_frame
