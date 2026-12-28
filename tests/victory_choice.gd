extends SceneTree

const BattleHelper = preload("res://tests/support/battle_helper.gd")
const MAIN = preload("res://scenes/main.tscn")
const ENGINE = preload("res://resources/modules/engine.tres")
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
	var starter: ScraptureRuntime = main.selected_scrapture
	var expected_modules := 0
	var expected_party := 1

	for case in [[FAST, ENGINE, 4], [SLOW, ARMOR, 5]]:
		for capture in [true, false]:
			var label := "%s capture=%s" % [case[0].display_name, capture]
			starter.current_health = starter.get_final_max_health()
			check(main.start_battle(case[0]), label + " start")
			check(not battle.reward_menu.visible, label + " choice shown too early")
			battle.choose_salvage()
			check(main.module_inventory.get_count() == expected_modules, label + " salvaged before winning")

			# Win with a real attack.
			var enemy := battle.enemy_scrapture
			enemy.current_health = 1
			battle.perform_basic_attack_round()
			check(battle.reward_menu.is_visible_in_tree() and not battle.action_menu.visible, label + " choice hidden")
			check(battle.salvage_button.text.contains(case[1].display_name), label + " reward not named")
			battle.acknowledge_result()
			check(battle.is_active() and not main.player.movement_enabled, label + " skipped the choice")

			# Both buttons pressed: only the first one counts.
			var buttons := [battle.capture_button, battle.salvage_button]
			if not capture:
				buttons.reverse()
			for button: Button in buttons + buttons:
				button.pressed.emit()
			if capture:
				expected_party += 1
				check(main.scrapture_party.back() == enemy, label + " not in party")
				check(enemy.current_health == case[2], label + " health was %d" % enemy.current_health)
			else:
				expected_modules += 1
				check(main.module_inventory.modules.back() == case[1], label + " wrong module")
			check(main.scrapture_party.size() == expected_party, label + " party size")
			check(main.module_inventory.get_count() == expected_modules, label + " module count")
			check(not battle.reward_menu.visible and not main.player.movement_enabled, label + " needs Continue")
			battle.acknowledge_result()
			check(not battle.is_active() and main.player.movement_enabled, label + " exploration resumes")
	check(main.get_salvage_spots().all(func(spot: SalvageSpot) -> bool: return not spot.is_searched), "Battle salvage used up a map spot")

	# A freshly captured Scrapture can fight.
	main._on_scrapture_selected(main.scrapture_party[1])
	check(main.start_battle(SLOW), "Captured Scrapture can fight")
	BattleHelper.capture(battle)

	# Without a salvage module there is no choice, only Continue.
	var boss := SLOW.duplicate() as ScraptureDefinition
	boss.salvage_module = null
	main._on_scrapture_selected(starter)
	main.start_battle(boss)
	BattleHelper.win(battle)
	check(battle.current_state == Battle.BattleState.AWAITING_CONTINUE and not battle.reward_menu.visible, "Boss offered a choice")
	battle.acknowledge_result()

	# Defeat never offers a reward.
	main.start_battle(FAST)
	starter.current_health = 1
	battle.perform_guard_round()
	check(battle.current_state == Battle.BattleState.DEFEATED and not battle.reward_menu.visible, "Defeat offered a choice")
	if not failed:
		print("PASS: capture or salvage after victory")
	quit(1 if failed else 0)
