class_name BattlePresenter
extends Node2D
# Plays back what Battle has already decided, one step at a time.
# It never changes Health, Energy or the battle state, so an animation cannot cause a rule bug.

# Rule tests turn this off to see results at once.
static var animated: bool = true

const FAST_FORWARD: float = 4.0
const LUNGE: float = 78.0
const CYAN := Color(0.5, 0.95, 1.0)
const ORANGE := Color(1.0, 0.62, 0.25)
const GOLD := Color(1.0, 0.85, 0.45)

var speed: float = 1.0
var running_tweens: Array[Tween] = []
var idle_time: float = 0.0
var is_enemy_threatening: bool = false
var home: Dictionary[AnimatedSprite2D, Vector2] = {}

@onready var screen: Control = get_parent()
@onready var player_sprite: AnimatedSprite2D = $"../PlayerBattleSprite"
@onready var enemy_sprite: AnimatedSprite2D = $"../EnemyBattleSprite"
@onready var step_label: Label = $"../StepLabel"
@onready var result_label: Label = $"../ResultLabel"
@onready var player_bar: ProgressBar = $"../PlayerInfo/PlayerInfoBox/PlayerHealthBar"
@onready var enemy_bar: ProgressBar = $"../EnemyInfo/EnemyInfoBox/EnemyHealthBar"
@onready var player_health_label: Label = $"../PlayerInfo/PlayerInfoBox/PlayerHealthLabel"
@onready var enemy_health_label: Label = $"../EnemyInfo/EnemyInfoBox/EnemyHealthLabel"


func _ready() -> void:
	for sprite: AnimatedSprite2D in [player_sprite, enemy_sprite]:
		home[sprite] = sprite.position
		sprite.animation_finished.connect(_return_to_idle.bind(sprite))


func _process(delta: float) -> void:
	if not screen.is_visible_in_tree():
		return
	idle_time += delta
	for sprite: AnimatedSprite2D in [player_sprite, enemy_sprite]:
		# Art without idle frames still floats a little. Offset leaves position free for attacks.
		var frames := sprite.sprite_frames
		var is_still := frames != null and frames.get_frame_count(sprite.animation) < 2
		sprite.offset = Vector2(0, sin(idle_time * 2.2) * 1.2 if is_still else 0.0)
	if is_enemy_threatening:
		enemy_sprite.offset.x += sin(idle_time * 55.0) * 0.8
		set_flash(enemy_sprite, 0.16 + 0.16 * sin(idle_time * 7.0), Color(1.0, 0.25, 0.15))


# Puts both creatures back after the previous battle.
func reset() -> void:
	set_threat(false)
	screen.position = Vector2.ZERO
	for sprite: AnimatedSprite2D in home:
		sprite.position = home[sprite]
		sprite.rotation = 0.0
		sprite.speed_scale = 1.0
		set_flash(sprite, 0.0)


# The enemy trembles while it winds up a heavy hit.
func set_threat(is_threatening: bool) -> void:
	is_enemy_threatening = is_threatening and animated
	if not is_enemy_threatening:
		set_flash(enemy_sprite, 0.0)


func hurry() -> void:
	speed = FAST_FORWARD
	for tween in running_tweens:
		if tween.is_valid():
			tween.set_speed_scale(speed)
	for sprite: AnimatedSprite2D in home:
		if not sprite.animation.ends_with("_idle"):
			sprite.speed_scale = speed


func play_intro(enemy_name: String) -> void:
	_begin()
	step_label.text = "%s appears!" % enemy_name
	player_sprite.position.x -= 340.0
	enemy_sprite.position.x += 340.0
	var tween := _tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(player_sprite, "position", home[player_sprite], 0.6).set_delay(0.35)
	tween.tween_property(enemy_sprite, "position", home[enemy_sprite], 0.6).set_delay(0.35)
	await tween.finished
	await _pause(0.25)
	_finish()


func play_round(events: Array[Dictionary]) -> void:
	_begin()
	for event in events:
		step_label.text = event.text
		match event.kind:
			"guard":
				await _show_guard(event)
			"attack":
				await _show_attack(event)
	_finish()


func play_capture(message: String) -> void:
	_begin()
	step_label.text = message
	_return_to_idle(enemy_sprite)
	_burst(enemy_sprite.position, CYAN)
	var tween := _tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(enemy_sprite, "rotation", 0.0, 0.35)
	tween.tween_property(enemy_sprite, "position", home[enemy_sprite], 0.35)
	tween.tween_property(enemy_sprite, "self_modulate", Color.WHITE, 0.35)
	tween.tween_method(func(value: float): set_flash(enemy_sprite, value, CYAN), 0.9, 0.0, 0.6)
	await tween.finished
	await _pause(0.3)
	_finish()


func play_salvage(message: String, module_name: String) -> void:
	_begin()
	step_label.text = message
	for i in 3:
		_burst(enemy_sprite.position + Vector2(randf_range(-50, 50), randf_range(-20, 40)), GOLD)
		_shake(4.0)
		await _pause(0.13)
	_pop_text("+ " + module_name, enemy_sprite.position + Vector2(0, -30), GOLD, 24)
	var tween := _tween()
	tween.tween_property(enemy_sprite, "self_modulate:a", 0.0, 0.4)
	await tween.finished
	await _pause(0.3)
	_finish()


func set_flash(sprite: AnimatedSprite2D, amount: float, color: Color = Color.WHITE) -> void:
	sprite.material.set_shader_parameter("flash", amount)
	sprite.material.set_shader_parameter("flash_color", color)


func _begin() -> void:
	speed = 1.0
	running_tweens.clear()
	set_threat(false)
	result_label.hide()
	step_label.show()


func _finish() -> void:
	step_label.hide()
	result_label.show()


func _show_guard(event: Dictionary) -> void:
	var sprite := player_sprite if event.by_player else enemy_sprite
	var is_brace: bool = event.move != null
	var color := ORANGE if is_brace else CYAN
	# Brace is an angular plate, Guard a round shield.
	var shield := Line2D.new()
	shield.closed = true
	shield.width = 7.0 if is_brace else 4.0
	shield.default_color = color
	var corners := 6 if is_brace else 24
	for i in corners:
		shield.add_point(Vector2.from_angle(TAU * i / corners) * Vector2(105, 115))
	shield.position = sprite.position
	shield.scale = Vector2(0.6, 0.6)
	add_child(shield)
	set_flash(sprite, 0.35, color)
	var tween := _tween()
	tween.tween_property(shield, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_method(func(value: float): set_flash(sprite, value, color), 0.35, 0.0, 0.3)
	tween.tween_interval(0.12)
	tween.tween_property(shield, "modulate:a", 0.0, 0.2)
	tween.tween_callback(shield.queue_free)
	await tween.finished


func _show_attack(event: Dictionary) -> void:
	var attacker := player_sprite if event.by_player else enemy_sprite
	var target := enemy_sprite if event.by_player else player_sprite
	var start := attacker.position
	var direction := attacker.position.direction_to(target.position)
	var move: MoveDefinition = event.move
	var is_pulse: bool = move != null and move.effect == MoveDefinition.Effect.ARC
	var is_strong: bool = event.is_heavy or (move != null and move.effect == MoveDefinition.Effect.RAM)
	# A strong attack winds up longer, so its clip runs slower to land with the lunge.
	_play_pose(attacker, "attack", 0.65 if is_strong else 1.0)

	# Wind up, then strike.
	var tween := _tween()
	tween.tween_property(attacker, "position", start - direction * (30.0 if is_strong else 16.0), 0.2 if is_strong else 0.13) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if is_strong:
		tween.tween_interval(0.08)
	if not is_pulse:
		tween.tween_property(attacker, "position", start + direction * LUNGE * (1.9 if is_strong else 1.0), 0.09) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tween.finished
	if is_pulse:
		await _show_lightning(attacker.position, target.position)
	elif is_strong:
		_burst(start, ORANGE)

	# Impact: everything holds still for a moment, then the target is thrown back.
	set_flash(target, 1.0)
	_play_pose(target, "hit")
	_burst(target.position - direction * 40.0, CYAN if is_pulse else GOLD)
	_pop_text(str(event.damage), target.position + Vector2(0, -60), Color.WHITE if event.by_player else Color(1.0, 0.5, 0.4), 40 if is_strong else 30)
	await _pause(0.1 if is_strong else 0.05)
	_shake(11.0 if is_strong else 5.0)
	_slide_health(event)
	var target_home := target.position
	tween = _tween().set_parallel()
	tween.tween_method(func(value: float): set_flash(target, value), 1.0, 0.0, 0.16)
	tween.tween_property(attacker, "position", start, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(target, "position", target_home + direction * (34.0 if is_strong else 18.0), 0.08)
	tween.tween_property(target, "position", target_home, 0.24).set_delay(0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tween.finished
	if event.is_defeated:
		await _show_collapse(target, 1.0 if event.by_player else -1.0)
	await _pause(0.22)


func _show_collapse(sprite: AnimatedSprite2D, side: float) -> void:
	sprite.pause()
	var tween := _tween().set_parallel().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_property(sprite, "rotation", side * 0.28, 0.5)
	tween.tween_property(sprite, "position:y", sprite.position.y + 26.0, 0.5)
	tween.tween_property(sprite, "self_modulate", Color(0.42, 0.4, 0.5), 0.4)
	await tween.finished


func _show_lightning(from: Vector2, to: Vector2) -> void:
	for flicker in 3:
		var bolt := Line2D.new()
		bolt.width = 6.0 - flicker
		bolt.default_color = CYAN
		var side := from.direction_to(to).orthogonal()
		for i in 9:
			var spread := 0.0 if i == 0 or i == 8 else randf_range(-24.0, 24.0)
			bolt.add_point(from.lerp(to, i / 8.0) + side * spread)
		add_child(bolt)
		await _pause(0.06)
		bolt.queue_free()


func _slide_health(event: Dictionary) -> void:
	var bar := enemy_bar if event.by_player else player_bar
	var label := enemy_health_label if event.by_player else player_health_label
	label.text = event.health_text
	var tween := _tween()
	tween.tween_method(func(value: float): set_bar(bar, value), bar.value, float(event.health_after), 0.35) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


static func set_bar(bar: ProgressBar, value: float) -> void:
	bar.value = value
	var ratio := value / bar.max_value
	var color := Color(0.45, 0.8, 0.45)
	if ratio <= 0.25:
		color = Color(0.9, 0.32, 0.27)
	elif ratio <= 0.5:
		color = Color(0.95, 0.72, 0.28)
	bar.self_modulate = Color.WHITE
	(bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = color


# Uses the view the creature is shown in, for example back_attack, when that art exists.
func _play_pose(sprite: AnimatedSprite2D, pose: String, pace: float = 1.0) -> void:
	var pose_name := sprite.animation.get_slice("_", 0) + "_" + pose
	if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(pose_name):
		return
	sprite.stop() # Starts over even if the same pose is still playing.
	sprite.speed_scale = speed * pace
	sprite.play(pose_name)


func _return_to_idle(sprite: AnimatedSprite2D) -> void:
	var idle := sprite.animation.get_slice("_", 0) + "_idle"
	if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(idle):
		return
	sprite.speed_scale = 1.0
	sprite.play(idle)


func _pop_text(text: String, at: Vector2, color: Color, font_size: int) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.15, 0.09, 0.12))
	label.add_theme_constant_override("outline_size", 10)
	add_child(label)
	label.position = at - label.get_minimum_size() / 2.0
	label.pivot_offset = label.get_minimum_size() / 2.0
	label.scale = Vector2(0.4, 0.4)
	var tween := _tween()
	tween.tween_property(label, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "position:y", label.position.y - 34.0, 0.5).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.2)
	tween.tween_callback(label.queue_free)


func _burst(at: Vector2, color: Color) -> void:
	Burst.spawn(self, at, color).scale = Vector2(5, 5)


func _shake(strength: float) -> void:
	var tween := _tween()
	for i in 6:
		var offset := Vector2.from_angle(randf() * TAU) * strength * (1.0 - i / 6.0)
		tween.tween_property(screen, "position", offset, 0.035)
	tween.tween_property(screen, "position", Vector2.ZERO, 0.035)


func _pause(seconds: float) -> void:
	await _tween().tween_interval(seconds).finished


func _tween() -> Tween:
	var tween := create_tween().set_speed_scale(speed)
	running_tweens.append(tween)
	return tween
