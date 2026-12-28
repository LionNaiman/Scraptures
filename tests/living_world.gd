extends SceneTree
# Animation must never move what the rules use: positions, contacts and pickups.

const MAIN = preload("res://scenes/main.tscn")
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
	var player: Player = main.player
	var fox: EncounterTrigger = main.get_node("EncounterTrigger")
	await physics_frame
	await physics_frame

	# Wind and light cover the whole map, and everything that stands casts a shadow.
	var map: WorldArea = main.get_node("WorldSort/WorldMap")
	var trees := map.find_children("GoldenTree*", "Prop", true, false).map(func(tree: Prop) -> Node: return tree.get_node("Visual"))
	check(trees.size() > 5, "Trees: %d" % trees.size())
	check(trees.all(func(tree: Sprite2D) -> bool: return tree.material is ShaderMaterial), "A tree has no wind")
	check(main.get_node("Atmosphere/TreeShadows").get_child_count() + main.get_node("Atmosphere/ShadowCanvas").get_child_count() == map.get_node("Objects").get_child_count(), "Shadows")
	check(main.get_node("Atmosphere/Sunlight").get_global_rect() == map.bounds, "Light does not cover the map")
	check(main.get_node("Atmosphere/Sunlight").mouse_filter == Control.MOUSE_FILTER_IGNORE, "Light blocks the mouse")

	# Wandering: a walk that ends on the grid, facing the way it went.
	check(not fox.has_noticed, "Noticed a player who is far away")
	var give_up := Time.get_ticks_msec() + 5000
	var before := fox.position
	while fox.position == before and Time.get_ticks_msec() < give_up:
		fox._on_wander_timer_timeout()
		await process_frame
	while fox.is_moving and Time.get_ticks_msec() < give_up:
		check(fox.scrapture_sprite.animation.begins_with("walk_"), "Fox slides without walking")
		await process_frame
	await process_frame
	check(fox.position != before, "Fox never wandered")
	check((fox.position - fox.spawn_position).posmod(32) == Vector2.ZERO, "Fox landed off the grid at %s" % fox.position)
	var went := fox.position - before
	var expected := ("right" if went.x > 0.0 else "left") if went.x != 0.0 else ("down" if went.y > 0.0 else "up")
	check(fox.scrapture_sprite.animation == "idle_" + expected, "Fox went %s but shows %s" % [expected, fox.scrapture_sprite.animation])

	# Noticing: turns to the player, stands still, and forgets when they leave.
	player.global_position = fox.global_position + Vector2(64, 0)
	await process_frame
	await process_frame
	check(fox.has_noticed and fox.notice_label.visible and fox.scrapture_sprite.animation == "idle_right", "Fox did not notice the player")
	var held := fox.position
	for i in 20:
		fox._on_wander_timer_timeout()
	check(not fox.is_moving and fox.position == held, "Fox wandered off while watching the player")
	player.global_position = main.starting_position
	await process_frame
	await process_frame
	check(not fox.has_noticed, "Fox did not forget the player")

	# A copy made for a retry looks the same, not bigger.
	var packed := PackedScene.new()
	packed.pack(fox)
	var copy: EncounterTrigger = packed.instantiate()
	copy.monitoring = false
	main.add_child(copy)
	check(copy.shadow.scale.is_equal_approx(fox.shadow.scale) and copy.shadow.position == fox.shadow.position, "Retry changed the shadow")
	check(copy.notice_label.position == fox.notice_label.position and not copy.notice_label.visible, "Retry changed the notice sign")

	# A find is owned at once; only its effects stay, and they clean up after themselves.
	main.get_node("WorldSort/WorldMap/Salvage/CarTrunk").complete()
	await process_frame
	await process_frame
	check(main.module_inventory.get_count() == 1, "Find not collected at once")
	check(main.find_children("*", "FoundItem", true, false).size() == 1, "The found item is not shown")
	check(main.find_children("*", "Burst", true, false).size() == 1, "No burst")
	await create_timer(2.0).timeout
	check(main.find_children("*", "FoundItem", true, false).is_empty(), "The found item was not removed")
	check(main.find_children("*", "Burst", true, false).is_empty(), "Burst was not removed")
	if not failed:
		print("PASS: wind, light, creature motion and finds")
	quit(1 if failed else 0)
