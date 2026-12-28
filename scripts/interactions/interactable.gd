class_name Interactable
extends Node2D
# Something Zetz can face and use with the interact key. Interactor finds it and counts the hold.

signal completed(interactable: Interactable)

## The solid object the player has to face.
@export var body: CollisionObject2D
## Shown above the object, after the key.
@export var action_text: String = ""
## Seconds the key must be held.
@export var hold_time: float = 1.0
## How far above the object's ground point the prompt appears.
@export var prompt_height: float = 60.0


func _ready() -> void:
	add_to_group("interactable")


func is_available() -> bool:
	return true


# Why it cannot be used right now. Empty means it can.
func get_refusal() -> String:
	return ""


# Called every frame while the key is held, and with 0 when the player lets go.
func show_progress(_progress: float) -> void:
	pass


func complete() -> void:
	completed.emit(self)
