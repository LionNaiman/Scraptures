class_name RepairStation
extends Interactable
# Repairs the whole party for one repair part. Main owns the party and the parts, and decides if it can be used.

const IDLE_TEXT := "Repair Station"
const MESSAGE_DURATION: float = 1.5

## Set by Main. Returns why the station cannot be used, or an empty text.
var find_problem: Callable
var pulse_time: float = 0.0

@onready var label: Label = $Label
@onready var message_timer: Timer = $MessageTimer
@onready var visual: Node2D = $Visual
@onready var glow: Sprite2D = $Glow


func _ready() -> void:
	super()
	label.text = IDLE_TEXT


func _process(delta: float) -> void:
	pulse_time += delta * 2.0
	var pulse := sin(pulse_time)
	visual.scale = Vector2.ONE * (1.0 + 0.05 * pulse)
	glow.modulate.a = 0.5 + 0.2 * pulse


func get_refusal() -> String:
	return find_problem.call() if find_problem.is_valid() else ""


func play_repair_effect() -> void:
	Burst.spawn(get_parent(), position, Color(0.45, 0.95, 1.0))


func show_message(message: String) -> void:
	label.text = message
	message_timer.start(MESSAGE_DURATION)


func _on_message_timer_timeout() -> void:
	label.text = IDLE_TEXT
