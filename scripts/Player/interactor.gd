class_name Interactor
extends Node
# Finds what Zetz is facing, shows its prompt and counts how long the key is held.

const LIFT: float = 6.0 # Space between the object and its prompt.
const MAX_HEIGHT: float = 72.0 # On tall things the prompt stays close to the player.
const HEAD_HEIGHT: float = 34.0

var target: Interactable
var held_time: float = 0.0
var needs_release: bool = false # One long press must not start a second search.

@onready var player: Player = get_parent()
@onready var prompt: Node2D = $Prompt
@onready var label: Label = $Prompt/Label
@onready var bar: ProgressBar = $Prompt/Bar


func _process(delta: float) -> void:
	var found := _find_target()
	if not player.movement_enabled and Input.is_action_pressed("interact"):
		needs_release = true # The key was meant for a dialogue or a menu.
	if found != target:
		_stop_holding()
		target = found
	if not Input.is_action_pressed("interact"):
		needs_release = false
	prompt.visible = target != null
	if target == null:
		return
	var refusal := target.get_refusal()
	label.text = refusal if refusal != "" else "Hold E  -  %s" % target.action_text
	# Above the object, and never over Zetz's head when he stands behind it.
	var top := target.global_position.y - minf(target.prompt_height, MAX_HEIGHT)
	prompt.global_position = Vector2(target.global_position.x, minf(top, player.global_position.y - HEAD_HEIGHT) - LIFT)
	if refusal != "" or needs_release or not Input.is_action_pressed("interact"):
		_stop_holding()
		return
	held_time += delta
	bar.show()
	bar.value = held_time / target.hold_time
	if held_time < target.hold_time:
		target.show_progress(bar.value)
		return
	var finished := target
	needs_release = true
	_stop_holding()
	finished.complete()


func _stop_holding() -> void:
	if held_time > 0.0 and is_instance_valid(target):
		target.show_progress(0.0)
	held_time = 0.0
	bar.hide()


func _find_target() -> Interactable:
	# Movement is locked in battles and menus, and walking away cancels a search.
	if not player.movement_enabled or player.is_moving:
		return null
	var body := player.get_faced_body()
	if body == null:
		return null
	for node: Node in get_tree().get_nodes_in_group("interactable"):
		var interactable := node as Interactable
		if interactable.body == body and interactable.is_available():
			return interactable
	return null
