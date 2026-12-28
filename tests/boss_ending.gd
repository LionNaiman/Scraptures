extends SceneTree
# Plays the boss fight through real rounds, then restarts from the ending screen.

const MAIN = preload("res://scenes/main.tscn")
const BOSS = preload("res://resources/scraptures/boss_scrapture.tres")
const ENGINE = preload("res://resources/modules/engine.tres")
const BATTERY = preload("res://resources/modules/battery.tres")
const ARMOR = preload("res://resources/modules/armor_plate.tres")
var main: Node
var battle: Battle
var failed := false


func _initialize() -> void:
	BattlePresenter.animated = false
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


# Uses the strongest affordable attack; optionally guards announced heavy hits.
func fight(modules: Array, block_heavy: bool) -> bool:
	var starter: ScraptureRuntime = main.starter_scrapture
	for module in starter.equipped_modules.duplicate():
		starter.unequip_module(module)
	for module in modules:
		starter.equip_module(module)
	main.heal_party()
	check(main.start_battle(BOSS), "Boss battle starts")
	for turn in 60:
		if battle.current_state != Battle.BattleState.WAITING_FOR_PLAYER_ACTION:
			break
		var guard_move: MoveDefinition = null
		var attack: MoveDefinition = null
		for move in starter.get_granted_moves():
			if move.move_kind == MoveDefinition.MoveKind.GUARD:
				guard_move = move
			elif move.energy_cost <= starter.current_energy and (attack == null or move.damage > attack.damage):
				attack = move
		var heavy := battle.choose_enemy_action() == ScraptureDefinition.EnemyAction.HEAVY_ATTACK
		if starter.current_energy < Battle.BASIC_ATTACK_ENERGY_COST or (block_heavy and heavy):
			if guard_move != null:
				battle.perform_granted_move_round(guard_move)
			else:
				battle.perform_guard_round()
		elif attack != null:
			battle.perform_granted_move_round(attack)
		else:
			battle.perform_basic_attack_round()
	return battle.current_state == Battle.BattleState.AWAITING_CONTINUE


func lose_battle() -> void:
	check(battle.current_state == Battle.BattleState.DEFEATED, "Expected a defeat")
	battle.recover_button.pressed.emit()
	check(not main.boss_defeated and not main.end_screen.visible, "Defeat showed the ending")


func run() -> void:
	# Skips the opening, but stays the current scene so that restarting works.
	var first := MAIN.instantiate()
	first.get_node("Story").skip_intro = true
	root.add_child(first)
	current_scene = first
	await process_frame
	await process_frame
	main = current_scene
	battle = main.battle
	check(main.get_node("FinalEncounter").scrapture_definition == BOSS, "Final encounter is the boss")

	check(not fight([], true), "The boss should beat a Starter without modules")
	lose_battle()
	check(not fight([ENGINE, BATTERY], false), "Careless attacks should lose with Engine and Battery")
	lose_battle()
	# Every pair can win by blocking heavy hits. Only the last win continues to the ending.
	for pair in [[ENGINE, ARMOR], [BATTERY, ARMOR], [ENGINE, BATTERY]]:
		check(fight(pair, true), "%s + %s cannot beat the boss" % [pair[0].display_name, pair[1].display_name])
		check(not battle.reward_menu.visible, "Boss offered capture or salvage")
		if pair[1] == ARMOR:
			# Close this win and clear the ending, so the next pair can fight.
			battle.acknowledge_result()
			main.boss_defeated = false
			main.end_screen.hide()
	check(not main.end_screen.visible, "Ending appeared before Continue")
	battle.acknowledge_result()
	check(main.end_screen.visible and not main.player.movement_enabled, "Ending screen")
	check(main.end_screen.summary_label.text.contains("Battles won: 3"), "Win count")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_I
	key.pressed = true
	root.push_input(key, true)
	check(not main.inventory_screen.visible, "Loadout opened over the ending")

	main.module_inventory.add_module(ENGINE)
	main.end_screen.play_again_button.pressed.emit()
	await process_frame
	await process_frame
	var fresh := current_scene
	check(fresh != null and fresh != main, "Scene was not reloaded")
	check(fresh.battles_won == 0 and not fresh.boss_defeated and not fresh.end_screen.visible, "Progress survived the restart")
	check(fresh.scrapture_party.is_empty() and fresh.module_inventory.get_count() == 0, "Party or inventory survived")
	check(fresh.story.is_scene_playing and not fresh.has_arm, "Restart did not begin with the opening")
	check(fresh.has_node("FinalEncounter"), "Boss missing after restart")
	if not failed:
		print("PASS: boss balance, ending and restart")
	quit(1 if failed else 0)
