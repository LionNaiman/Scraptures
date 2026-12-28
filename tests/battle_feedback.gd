extends SceneTree

const SLOW = preload("res://resources/scraptures/slow_wild_scrapture.tres")
const MAIN = preload("res://scenes/main.tscn")
const ENGINE = preload("res://resources/modules/engine.tres")
var failed := false
var ended := 0
var captures := 0


func _initialize() -> void:
	BattlePresenter.animated = false
	run.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)


func run() -> void:
	var main = MAIN.instantiate()
	main.get_node("Story").skip_intro = true
	root.add_child(main)
	SLOW.enemy_pattern.clear() # Always attacks.
	var battle: Battle = main.battle
	var wild: ScraptureDefinition = SLOW
	var starter: ScraptureRuntime = main.selected_scrapture
	starter.equip_module(ENGINE)
	battle.battle_ended.connect(func(): ended += 1)
	battle.scrapture_captured.connect(func(_member): captures += 1)
	for capture in [true, false]:
		check(main.start_battle(wild), "New battle accepted")
		check(not main.goal_label.visible, "Goal text overlaps the battle")
		check(battle.result_label.text.is_empty(), "Old feedback survived entry")
		var enemy := battle.enemy_scrapture
		battle.perform_basic_attack_round()
		for member: ScraptureRuntime in [enemy, starter]:
			check(battle.result_label.text.contains("4 damage to %s" % member.definition.display_name), "Basic damage feedback")
		battle.perform_guard_round()
		check(battle.result_label.text.contains("guards") and battle.result_label.text.contains("2 damage"), "Guard feedback")
		battle.perform_granted_move_at_index(0)
		check(battle.result_label.text.contains(ENGINE.granted_move.display_name) and battle.result_label.text.contains("%d damage" % ENGINE.granted_move.damage), "Move feedback")
		enemy.current_health = 1
		starter.current_energy = starter.get_max_energy()
		battle.perform_basic_attack_round()
		check(battle.result_label.text.contains("Victory") and battle.result_label.text.contains("1 damage to"),
			"Victory should report actual HP lost")
		if capture:
			battle.choose_capture()
		else:
			battle.choose_salvage()
		var message := battle.result_label.text
		var hp := starter.current_health
		await process_frame
		await process_frame
		check(battle.result_label.is_visible_in_tree() and battle.is_active(), "Result disappeared")
		check(message.contains("Captured" if capture else "Salvaged"), "Missing outcome")
		check(not main.player.movement_enabled, "Movement unlocked before acknowledgment")
		if not battle.is_active():
			continue
		check(not main.start_battle(wild), "Result allowed battle entry")
		battle.choose_capture()
		battle.perform_basic_attack_round()
		check(captures == 1 and main.scrapture_party.size() == 2, "Duplicate capture")
		check(starter.current_health == hp and battle.result_label.text == message, "Result allowed combat")
		if capture:
			var button: Button = battle.get_node("BattleUI/BattleScreen/ContinueButton")
			for pressed in [true, false]:
				var mouse := InputEventMouseButton.new()
				mouse.button_index = MOUSE_BUTTON_LEFT
				mouse.position = button.get_global_transform_with_canvas() * (button.size / 2)
				mouse.pressed = pressed
				root.push_input(mouse, true)
		else:
			for pressed in [true, false]:
				var key := InputEventKey.new()
				key.keycode = KEY_ENTER
				key.pressed = pressed
				root.push_input(key, true)
		check(not battle.is_active() and main.player.movement_enabled, "Acknowledgment failed")
		check(main.goal_label.visible, "Goal text should return after battle")
		check(ended == (1 if capture else 2), "Unexpected battle end count")
		starter.current_health = starter.get_final_max_health()
	if not failed:
		print("PASS: combat feedback and persistent acknowledged results")
	quit(1 if failed else 0)
