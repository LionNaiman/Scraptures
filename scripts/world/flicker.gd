extends Sprite2D
# Makes a light breathe. Fire flickers fast, lamps barely.

@export_range(0.0, 1.0) var amount: float = 0.2
@export var speed: float = 6.0

var time: float = randf() * 100.0
@onready var full_alpha: float = modulate.a


func _process(delta: float) -> void:
	time += delta * speed
	modulate.a = full_alpha * (1.0 - amount * (0.5 + 0.3 * sin(time) + 0.2 * sin(time * 2.7)))
