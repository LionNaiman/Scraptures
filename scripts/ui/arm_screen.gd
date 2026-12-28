class_name ArmScreen
extends CanvasLayer
# A close look at Zetz while the player holds the interact key to push a part onto his arm.

signal attached
signal closed

const HOLD_TIME: float = 1.4
const PART_START := Vector2(250, -10) # Next to Zetz, before it is pushed onto the arm.

var is_waiting: bool = false
var held_time: float = 0.0
var needs_release: bool = false

@onready var background: ColorRect = $Background
@onready var portrait: Sprite2D = $Stage/Portrait
@onready var stump: Marker2D = $Stage/Portrait/Stump
@onready var part: Sprite2D = $Stage/Part
@onready var glow: Sprite2D = $Stage/Glow
@onready var title: Label = $Title
@onready var hint: Label = $Hint
@onready var bar: ProgressBar = $Bar


func _process(delta: float) -> void:
	if not is_waiting:
		return
	if not Input.is_action_pressed("interact"):
		needs_release = false
		held_time = maxf(0.0, held_time - delta * 3.0) # Slides back.
	elif not needs_release:
		held_time += delta
	var progress := minf(held_time / HOLD_TIME, 1.0)
	bar.value = progress
	var shake := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * progress * 5.0
	part.position = PART_START.lerp(get_stump_position(), ease(progress, 0.6)) + shake
	if progress >= 1.0:
		is_waiting = false
		attached.emit()


func get_stump_position() -> Vector2:
	return portrait.position + stump.position * portrait.scale


# Returns after the part was attached and either held or fell off.
func attach(part_name: String, texture: Texture2D, fits: bool) -> void:
	portrait.texture = _get_portrait(Player.Look.NO_HAND)
	portrait.modulate = Color.WHITE
	part.texture = texture
	part.position = PART_START
	part.rotation = 0.0
	part.show()
	glow.hide()
	title.text = part_name
	hint.text = "Hold E to attach it"
	bar.show()
	held_time = 0.0
	needs_release = true # The key may still be down from the dialogue.
	show()
	background.modulate.a = 0.0
	create_tween().tween_property(background, "modulate:a", 1.0, 0.25)
	is_waiting = true
	await attached
	bar.hide()
	part.position = get_stump_position()
	if fits:
		await _light_up()
	else:
		await _fall_off()
	hide()
	closed.emit()


func _fall_off() -> void:
	hint.text = "..."
	var tween := create_tween()
	tween.tween_interval(0.7)
	tween.tween_property(part, "rotation", 0.25, 0.12)
	tween.tween_property(part, "rotation", -0.15, 0.12)
	tween.tween_callback(func() -> void: hint.text = "It falls off.")
	tween.tween_property(part, "position", part.position + Vector2(50, 460), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(part, "rotation", 2.6, 0.55)
	tween.tween_interval(0.9)
	await tween.finished


func _light_up() -> void:
	hint.text = ""
	glow.position = part.position
	glow.scale = Vector2.ONE
	glow.modulate.a = 0.0
	glow.show()
	var tween := create_tween()
	for i in 2: # It almost starts, twice.
		tween.tween_property(glow, "modulate:a", 0.7, 0.12)
		tween.tween_property(glow, "modulate:a", 0.1, 0.3)
	tween.tween_property(glow, "modulate:a", 1.0, 0.25)
	tween.parallel().tween_property(glow, "scale", Vector2(7, 7), 0.25)
	tween.parallel().tween_property(portrait, "modulate", Color(3, 3, 3), 0.25)
	tween.tween_callback(func() -> void:
		portrait.texture = _get_portrait(Player.Look.JUNK_ARM)
		part.hide()
		hint.text = "It holds.")
	tween.tween_property(portrait, "modulate", Color.WHITE, 0.6)
	tween.parallel().tween_property(glow, "scale", Vector2(2.5, 2.5), 0.6)
	tween.parallel().tween_property(glow, "modulate:a", 0.45, 0.6)
	tween.tween_interval(1.4)
	await tween.finished


func _get_portrait(look: Player.Look) -> Texture2D:
	return Player.LOOK_FRAMES[look].get_frame_texture("idle_down", 0)
