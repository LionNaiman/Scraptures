class_name Gate
extends StaticBody2D
# Blocks the way until enough battles are won. The condition is a placeholder until the objectives are decided.

@export var required_wins: int = 2

const OPEN_DURATION: float = 0.7
const OPEN_DOOR_WIDTH: float = 0.16
const REVEAL_DISTANCE: float = 170.0

var is_open: bool = false
var doors_opened: bool = false # True once the player has seen it happen.

@onready var lamps: Node2D = $Lamps
@onready var label: Label = $Label
@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	set_process(false)
	update_progress(0)


# The last battle is won far from here, so the opening waits until the player can see it.
func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or not player.movement_enabled:
		return
	if global_position.distance_to(player.global_position) > REVEAL_DISTANCE:
		return
	set_process(false)
	Burst.spawn(get_parent(), position + Vector2(0, 10), Color(0.75, 0.6, 0.42))
	lamps.show()
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for door: Node2D in [$LeftDoor, $RightDoor]:
		# Swings open on its hinges, seen from the front.
		tween.tween_property(door, "scale:x", OPEN_DOOR_WIDTH, OPEN_DURATION)
	tween.chain().tween_callback(func() -> void: doors_opened = true)


func update_progress(battles_won: int) -> void:
	if is_open:
		return
	var remaining := required_wins - battles_won
	if remaining <= 0:
		is_open = true
		label.hide()
		set_process(true)
		collision_shape.set_deferred("disabled", true)
		return
	label.text = "Win %d more %s" % [remaining, "battle" if remaining == 1 else "battles"]
