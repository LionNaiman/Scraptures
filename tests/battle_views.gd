extends SceneTree

const BattleHelper = preload("res://tests/support/battle_helper.gd")
const MAIN = preload("res://scenes/main.tscn")
const STARTER = preload("res://resources/scraptures/starter_scrapture.tres")
const FAST = preload("res://resources/scraptures/fast_wild_scrapture.tres")
const SLOW = preload("res://resources/scraptures/slow_wild_scrapture.tres")
var failed := false


func _initialize() -> void:
	BattlePresenter.animated = false
	run.call_deferred()


func check_view(sprite: AnimatedSprite2D, animation: String, flipped: bool, label: String) -> void:
	if sprite.animation != animation or sprite.flip_h != flipped or not sprite.is_playing():
		failed = true
		push_error("%s: got %s, flipped %s, playing %s" % [label, sprite.animation, sprite.flip_h, sprite.is_playing()])


func finish(battle: Battle) -> void:
	BattleHelper.capture(battle)


func run() -> void:
	var main = MAIN.instantiate()
	main.get_node("Story").skip_intro = true
	root.add_child(main)
	var battle: Battle = main.battle
	var starter: ScraptureRuntime = main.selected_scrapture
	main.start_battle(SLOW)
	var turtle := battle.enemy_scrapture
	check_view(battle.player_battle_sprite, "back_idle", false, "Own Starter")
	check_view(battle.enemy_battle_sprite, "front_idle", false, "Wild Slow Wild")
	finish(battle)

	main.start_battle(FAST)
	var fox := battle.enemy_scrapture
	check_view(battle.enemy_battle_sprite, "front_idle", false, "Wild Fast Wild")
	finish(battle)
	main._on_scrapture_selected(fox)
	main.start_battle(SLOW)
	var fox_view := "back_idle" if FAST.battle_sprite_frames.has_animation("back_idle") else "front_idle"
	check_view(battle.player_battle_sprite, fox_view, fox_view == "front_idle", "Own Fast Wild")
	finish(battle)

	# With only one view, the creature is mirrored to face its opponent.
	var one_view := SLOW.duplicate() as ScraptureDefinition
	one_view.battle_sprite_frames = SpriteFrames.new()
	one_view.battle_sprite_frames.add_animation("front_idle")
	one_view.battle_sprite_frames.add_frame("front_idle", PlaceholderTexture2D.new())
	turtle.definition = one_view
	main._on_scrapture_selected(turtle)
	main.start_battle(SLOW)
	check_view(battle.player_battle_sprite, "front_idle", true, "Own creature without a back view")
	finish(battle)

	# With both views, each side uses its own.
	var both := STARTER.duplicate() as ScraptureDefinition
	both.battle_sprite_frames = STARTER.battle_sprite_frames.duplicate()
	if not both.battle_sprite_frames.has_animation("front_idle"):
		both.battle_sprite_frames.add_animation("front_idle")
		both.battle_sprite_frames.add_frame("front_idle", PlaceholderTexture2D.new())
	main._on_scrapture_selected(starter)
	main.start_battle(both)
	check_view(battle.player_battle_sprite, "back_idle", false, "Own creature with both views")
	check_view(battle.enemy_battle_sprite, "front_idle", false, "Enemy with both views")
	if not failed:
		print("PASS: front and back battle views")
	quit(1 if failed else 0)
