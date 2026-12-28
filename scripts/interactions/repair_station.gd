class_name RepairStation
extends Area2D

signal repair_requested(station: RepairStation)

const IDLE_TEXT := "Repair Station"
const MESSAGE_DURATION: float = 1.5

@onready var label: Label = $Label
@onready var message_timer: Timer = $MessageTimer
@onready var visual: Node2D = $Visual
@onready var glow: Sprite2D = $Glow

var pulse_time: float = 0.0


func _process(delta: float) -> void:
	pulse_time += delta * 2.0
	var pulse := sin(pulse_time)
	visual.scale = Vector2.ONE * (1.0 + 0.05 * pulse)
	glow.modulate.a = 0.5 + 0.2 * pulse


func play_repair_effect() -> void:
	Burst.spawn(get_parent(), position, Color(0.45, 0.95, 1.0))


func _ready() -> void:
	label.text = IDLE_TEXT


func show_message(message: String) -> void:
	label.text = message
	message_timer.start(MESSAGE_DURATION)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		repair_requested.emit(self)


func _on_message_timer_timeout() -> void:
	label.text = IDLE_TEXT
