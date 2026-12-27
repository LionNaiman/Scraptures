class_name RepairStation
extends Area2D

signal repair_requested(station: RepairStation)

const IDLE_TEXT := "Repair Station"
const MESSAGE_DURATION: float = 1.5

@onready var label: Label = $Label
@onready var message_timer: Timer = $MessageTimer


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
