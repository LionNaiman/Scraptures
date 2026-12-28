extends SceneTree
# Every look of Zetz must have the same animations, and swapping must not interrupt a step.

const PLAYER = preload("res://scenes/player.tscn")
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func run() -> void:
	var player: Player = PLAYER.instantiate()
	root.add_child(player)
	await process_frame
	player.set_process(false)

	for look: Player.Look in Player.LOOK_FRAMES:
		var frames := Player.LOOK_FRAMES[look]
		for clip: String in ["idle", "walk"]:
			for direction: String in ["down", "left", "right", "up"]:
				var animation_name := "%s_%s" % [clip, direction]
				check(frames.has_animation(animation_name), "Look %d misses %s" % [look, animation_name])
				check(frames.get_frame_count(animation_name) == 8, "Look %d: %s is incomplete" % [look, animation_name])
				for i in frames.get_frame_count(animation_name):
					check(frames.get_frame_texture(animation_name, i) != null, "Missing image in %s" % animation_name)

	player.animated_sprite.play("walk_left")
	player.animated_sprite.set_frame_and_progress(5, 0.25)
	for look: Player.Look in Player.LOOK_FRAMES:
		player.set_look(look)
		check(player.animated_sprite.sprite_frames == Player.LOOK_FRAMES[look], "Look %d was not applied" % look)
		check(player.animated_sprite.animation == &"walk_left", "Swapping changed the animation")
		check(player.animated_sprite.frame == 5, "Swapping restarted the step")

	print("Player looks: ", "FAILED" if failed else "passed")
	quit(1 if failed else 0)
