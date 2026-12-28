extends SceneTree
# With animation on: the player waits, the bars end at the truth, and nothing can break the rules.

const MAIN = preload("res://scenes/main.tscn")
const FAST = preload("res://resources/scraptures/fast_wild_scrapture.tres")
const BOSS = preload("res://resources/scraptures/boss_scrapture.tres")
const ENGINE = preload("res://resources/modules/engine.tres")
const BATTERY = preload("res://resources/modules/battery.tres")
var battle: Battle
var failed := false


func _initialize() -> void:
	BattlePresenter.animated = true
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func press(code: int) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		root.push_input(event, true)


func watch(fast: bool = true) -> float:
	var started := Time.get_ticks_msec()
	while battle.is_presenting() and Time.get_ticks_msec() - started < 8000:
		if fast:
			battle.presenter.hurry()
		await process_frame
	check(not battle.is_presenting(), "Animation never finished")
	return (Time.get_ticks_msec() - started) / 1000.0


# Every species has its own clip for each view it is shown in, and it plays once.
func check_clips() -> void:
	var views := {"starter": ["back"], "fast_wild": ["back", "front"], "slow_wild": ["back", "front"], "boss": ["front"]}
	for species: String in views:
		var definition: ScraptureDefinition = load("res://resources/scraptures/%s_scrapture.tres" % species)
		for view: String in views[species]:
			for pose in ["attack", "hit"]:
				var clip := "%s_%s" % [view, pose]
				check(definition.battle_sprite_frames.has_animation(clip) and not definition.battle_sprite_frames.get_animation_loop(clip), "%s: %s" % [species, clip])
		for direction in ["down", "left", "right", "up"]:
			for pose in ["idle_", "walk_"]:
				check(definition.overworld_frames.has_animation(pose + direction), "%s: %s" % [species, pose + direction])


func check_truth(when: String) -> void:
	check(is_equal_approx(battle.enemy_health_bar.value, battle.enemy_scrapture.current_health), when + ": enemy bar")
	check(is_equal_approx(battle.player_health_bar.value, battle.player_scrapture.current_health), when + ": player bar")
	check(battle.result_label.visible and not battle.presenter.step_label.visible, when + ": message")
	for sprite: AnimatedSprite2D in battle.presenter.home:
		if battle.current_state == Battle.BattleState.WAITING_FOR_PLAYER_ACTION:
			check(sprite.position.is_equal_approx(battle.presenter.home[sprite]), when + ": creature left its place")
	check(battle.presenter.screen.position == Vector2.ZERO, when + ": screen left its place")


func run() -> void:
	var main = MAIN.instantiate()
	main.get_node("Story").skip_intro = true
	root.add_child(main)
	battle = main.battle
	check_clips()
	var starter: ScraptureRuntime = main.starter_scrapture
	starter.equip_module(ENGINE)
	starter.equip_module(BATTERY)

	main.start_battle(FAST)
	press(KEY_1)
	check(battle.enemy_scrapture.current_health == FAST.base_max_health, "Attacked during the entrance")
	await watch()
	check_truth("Entrance")

	# One normal round at normal speed.
	press(KEY_1)
	var health := battle.enemy_scrapture.current_health
	check(health == FAST.base_max_health - 4, "The rules did not resolve at once")
	check(battle.enemy_health_bar.value == FAST.base_max_health, "The bar moved before the hit")
	battle.guard_button.pressed.emit()
	battle.perform_basic_attack_round()
	check(battle.enemy_scrapture.current_health == health, "Acted during the animation")
	check(battle.round_events.size() == 2, "Events: %d" % battle.round_events.size())
	var seen := {}
	battle.player_battle_sprite.animation_changed.connect(func(): seen[battle.player_battle_sprite.animation] = true)
	battle.enemy_battle_sprite.animation_changed.connect(func(): seen[battle.enemy_battle_sprite.animation] = true)
	seen[battle.player_battle_sprite.animation] = true
	seen[battle.enemy_battle_sprite.animation] = true
	var seconds := await watch(false)
	for clip: StringName in [&"back_attack", &"back_hit", &"front_attack", &"front_hit"]:
		check(seen.has(clip), "%s was not shown" % clip)
	check(seconds > 0.8 and seconds < 2.2, "A normal round took %.2f s" % seconds)
	check_truth("Round")

	# Pausing stops the animation, and it continues afterward.
	press(KEY_2)
	press(KEY_ESCAPE)
	check(paused and battle.is_presenting(), "Esc did not pause the animation")
	await create_timer(0.6, true).timeout
	check(battle.is_presenting(), "Animation ran while paused")
	press(KEY_ESCAPE)
	seconds = await watch()
	check(seconds < 1.0, "Speeding up took %.2f s" % seconds)
	check_truth("Guard")

	# The winning blow, the choice and the result each wait for their animation.
	battle.enemy_scrapture.current_health = 1
	starter.current_energy = starter.get_max_energy()
	press(KEY_3)
	check(battle.current_state == Battle.BattleState.CHOOSING_REWARD and not battle.reward_menu.visible, "Choice shown too early")
	battle.choose_capture()
	check(main.scrapture_party.size() == 1, "Captured before the choice was shown")
	await watch()
	check(battle.reward_menu.visible and battle.capture_button.has_focus(), "Choice not shown")
	battle.capture_button.pressed.emit()
	press(KEY_ENTER)
	check(battle.is_active() and main.scrapture_party.size() == 2, "Result skipped, or captured twice")
	await watch()
	check(battle.continue_button.visible and battle.continue_button.has_focus(), "Continue not shown")
	press(KEY_ENTER)
	check(not battle.is_active() and main.player.movement_enabled, "Battle did not close")

	# The next battle starts clean, and an announced heavy hit makes the enemy tremble.
	main.heal_party()
	main.start_battle(BOSS)
	await watch()
	check(battle.enemy_battle_sprite.rotation == 0.0 and battle.enemy_battle_sprite.self_modulate == Color.WHITE, "Enemy still looks beaten")
	check(battle.enemy_battle_sprite.animation == &"front_idle" and battle.enemy_battle_sprite.speed_scale == 1.0, "Enemy is not back to idle")
	check(not battle.presenter.is_enemy_threatening, "Threat without a heavy hit")
	press(KEY_2)
	await watch()
	press(KEY_2)
	await watch()
	check(battle.presenter.is_enemy_threatening == (battle.choose_enemy_action() == ScraptureDefinition.EnemyAction.HEAVY_ATTACK), "Threat does not match the next action")
	press(KEY_2)
	await watch()

	# Defeat also waits, then recovery works.
	starter.current_health = 1
	while battle.current_state == Battle.BattleState.WAITING_FOR_PLAYER_ACTION:
		battle.perform_guard_round()
		check(not battle.recover_button.visible, "Recovery shown too early")
		await watch()
	check(battle.recover_button.visible, "Recovery not shown")
	battle.recover_button.pressed.emit()
	check(not battle.is_active() and starter.current_health == starter.get_final_max_health(), "Recovery failed")
	if not failed:
		print("PASS: battle animation, locked input, speed-up, pause and true bars")
	quit(1 if failed else 0)
