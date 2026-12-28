class_name Burst
extends CPUParticles2D
# One puff of particles that removes itself.

const SCENE_PATH := "res://scenes/world/Burst.tscn"


static func spawn(parent: Node, at: Vector2, color: Color) -> Burst:
	var burst: Burst = load(SCENE_PATH).instantiate()
	burst.position = at
	burst.modulate = color
	burst.finished.connect(burst.queue_free)
	# Usually called while physics reports a contact, when the scene must not change yet.
	parent.add_child.call_deferred(burst)
	return burst


func _ready() -> void:
	emitting = true
