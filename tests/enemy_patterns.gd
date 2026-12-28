extends SceneTree

const MAIN = preload("res://scenes/main.tscn")
const FAST = preload("res://resources/scraptures/fast_wild_scrapture.tres")
const SLOW = preload("res://resources/scraptures/slow_wild_scrapture.tres")
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func run() -> void:
	var main = MAIN.instantiate()
	root.add_child(main)
	var battle: Battle = main.battle
	var starter: ScraptureRuntime = main.selected_scrapture
	# Two cycles, all below half health, where enemies used to stop attacking.
	for case in [[FAST, [4, 4, 0, 4, 4, 0]], [SLOW, [0, 6, 0, 6]]]:
		check(main.start_battle(case[0]), "Start battle")
		var enemy := battle.enemy_scrapture
		for turn in case[1].size():
			var damage: int = case[1][turn]
			var label := "%s turn %d" % [enemy.definition.display_name, turn + 1]
			enemy.current_health = floori(enemy.get_final_max_health() / 2.0)
			starter.current_health = starter.get_final_max_health()
			starter.current_energy = starter.get_max_energy()
			check(battle.result_label.text.contains("heavy hit") == (damage == 6), label + " warning")
			battle.perform_capture_attempt()
			check(battle.result_label.text.contains("heavy hit") == (damage == 6), label + " warning after failed capture")
			var hp := enemy.current_health
			battle.perform_basic_attack_round()
			check(starter.get_final_max_health() - starter.current_health == damage, label + " damage taken")
			check(hp - enemy.current_health == (2 if damage == 0 else 4), label + " damage dealt")
		enemy.current_health = 1
		battle.perform_capture_attempt()
		battle.acknowledge_result()

	# A new battle restarts the pattern, and Guard halves a heavy hit.
	check(main.start_battle(SLOW), "Restart battle")
	battle.perform_basic_attack_round()
	starter.current_health = starter.get_final_max_health()
	battle.perform_guard_round()
	check(starter.get_final_max_health() - starter.current_health == 3, "Guarded heavy hit")
	if not failed:
		print("PASS: enemy patterns, heavy-hit warnings and guarded heavy damage")
	quit(1 if failed else 0)
