class_name UiMotion
# Small entrance for menus. They work from the first frame; only their look is animated.


static func appear(content: Control, background: CanvasItem = null) -> void:
	content.modulate.a = 0.0
	content.pivot_offset = content.size / 2.0
	content.scale = Vector2(0.94, 0.94)
	var tween := content.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(content, "modulate:a", 1.0, 0.18)
	tween.tween_property(content, "scale", Vector2.ONE, 0.22)
	if background != null:
		background.modulate.a = 0.0
		tween.tween_property(background, "modulate:a", 1.0, 0.18)
