class_name SalvageSpot
extends Interactable
# Makes a prop on the map searchable: it glows until its contents have been taken once.

## What is inside. Leave empty for a repair part.
@export var module: ModuleDefinition
## Heavy things can only be opened with the junk arm.
@export var needs_arm: bool = false
## Optional picture of the prop after the search, such as an open trunk.
@export var opened_texture: Texture2D

const REPAIR_PART_ICON: Texture2D = preload("res://art/world/details/gear.png")
const OUTLINE: ShaderMaterial = preload("res://resources/world/salvage_outline.tres")
const MAX_SHAKE: float = 2.5
const BITS_INTERVAL: float = 0.22 # Seconds of searching between two puffs of bits.
const BITS_COLOR := Color(0.72, 0.6, 0.5)

var is_searched: bool = false
var arm_available: bool = true
var visual: Sprite2D
var outline: Sprite2D
var visual_position: Vector2
var next_bits: float = 0.0

@onready var sparks: CPUParticles2D = $Sparks


func _ready() -> void:
	super()
	if body == null:
		push_warning("%s is not linked to a prop." % name)
		return
	global_position = body.global_position
	visual = body.get_node("Visual")
	visual_position = visual.position
	var size := visual.texture.get_size()
	prompt_height = size.y / 2.0 - visual.offset.y
	sparks.position.y = visual.offset.y
	sparks.emission_rect_extents = size * 0.4
	# A copy of the prop's picture that draws only its edge, so the glow follows the exact shape.
	outline = Sprite2D.new()
	outline.texture = visual.texture
	outline.offset = visual.offset
	outline.flip_h = visual.flip_h
	outline.material = OUTLINE
	visual.add_child(outline)


func is_available() -> bool:
	return not is_searched


func get_refusal() -> String:
	return "Too heavy for one hand" if needs_arm and not arm_available else ""


func get_item_name() -> String:
	return module.display_name if module != null else "Repair Part"


func get_item_icon() -> Texture2D:
	return module.icon if module != null else REPAIR_PART_ICON


# Shakes harder the longer it is searched, and throws out bits of scrap.
func show_progress(progress: float) -> void:
	if progress <= 0.0:
		visual.position = visual_position
		next_bits = 0.0
		return
	var strength := lerpf(0.6, MAX_SHAKE, progress)
	visual.position = visual_position + Vector2(randf_range(-strength, strength), randf_range(-strength, 0.0) * 0.5).round()
	if progress * hold_time >= next_bits:
		next_bits += BITS_INTERVAL
		var puff := Burst.spawn(get_parent(), position + Vector2(randf_range(-12.0, 12.0), visual.offset.y * 0.6), BITS_COLOR)
		puff.z_index = 2


func complete() -> void:
	if is_searched:
		return
	is_searched = true
	show_progress(0.0)
	outline.hide()
	sparks.emitting = false
	if opened_texture != null:
		visual.texture = opened_texture
	var burst := Burst.spawn(get_parent(), position + Vector2(0, visual.offset.y), Color(1.0, 0.85, 0.45))
	burst.z_index = 2
	completed.emit(self)
