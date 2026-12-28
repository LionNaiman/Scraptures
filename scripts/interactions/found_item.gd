class_name FoundItem
extends Node2D
# Shows what was just salvaged: it jumps out, waits so its name can be read, then flies to the player.

const SCENE_PATH := "res://scenes/interactions/FoundItem.tscn"

@onready var icon: Sprite2D = $Icon
@onready var label: Label = $Label


static func spawn(parent: Node, from: Vector2, item_name: String, texture: Texture2D, receiver: Node2D) -> FoundItem:
	var item: FoundItem = load(SCENE_PATH).instantiate()
	parent.add_child(item)
	item.global_position = from
	item.label.text = item_name
	item.icon.texture = texture
	item._play(receiver)
	return item


func _play(receiver: Node2D) -> void:
	scale = Vector2(0.3, 0.3)
	var tween := create_tween()
	tween.tween_property(self, "position:y", position.y - 26.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.9)
	tween.tween_callback(label.hide)
	var start := [Vector2.ZERO]
	tween.tween_callback(func() -> void: start[0] = global_position)
	# Follows the player, who may already be walking again.
	tween.tween_method(func(t: float) -> void: global_position = start[0].lerp(receiver.global_position, t), 0.0, 1.0, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(self, "scale", Vector2(0.4, 0.4), 0.3)
	tween.tween_callback(queue_free)
