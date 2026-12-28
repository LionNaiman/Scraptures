class_name ScreenTransition
extends CanvasLayer
# Keeps a picture of the old screen on top and wipes it away.
# The game underneath has already changed, so the transition can never get in its way.

@onready var snapshot: TextureRect = $Snapshot


func play(duration: float, with_flash: bool) -> void:
	# There is no picture to take without a window.
	if not BattlePresenter.animated or DisplayServer.get_name() == "headless":
		return
	snapshot.texture = ImageTexture.create_from_image(get_viewport().get_texture().get_image())
	snapshot.material.set_shader_parameter("progress", 0.0)
	snapshot.material.set_shader_parameter("flash", 0.0)
	show()
	var tween := create_tween()
	if with_flash:
		for i in 2:
			tween.tween_property(snapshot.material, "shader_parameter/flash", 0.8, 0.07)
			tween.tween_property(snapshot.material, "shader_parameter/flash", 0.0, 0.07)
	tween.tween_property(snapshot.material, "shader_parameter/progress", 1.0, duration)
	tween.tween_callback(hide)
