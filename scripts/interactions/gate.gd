class_name Gate
extends StaticBody2D
# Blocks the way until enough battles are won. The condition is a placeholder until the objectives are decided.

@export var required_wins: int = 2

const OPEN_DURATION: float = 0.7
const REVEAL_DISTANCE: float = 170.0

var is_open: bool = false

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
	Burst.spawn(get_parent(), position + Vector2(0, 28), Color(0.75, 0.6, 0.42))
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	for part: Node2D in [$Visual, $Bars]:
		# Sinks into the ground: the foot stays in place.
		tween.parallel().tween_property(part, "scale:y", 0.0, OPEN_DURATION)
		tween.parallel().tween_property(part, "position:y", 32.0, OPEN_DURATION)
	tween.tween_callback(hide)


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
