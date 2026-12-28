class_name GroundItem
extends Node2D
# One thing on Zetz's map: a module, a repair part, or a Scrapture of the party.

enum Kind { LOOSE_MODULE, ATTACHED_MODULE, REPAIR_PART, PARTY_MEMBER }

const OUTLINE: Shader = preload("res://shaders/salvage_outline.gdshader")
const GOLD := Color(1.0, 0.8, 0.35)
const GLIDE_TIME: float = 0.22
const MIN_SIZE := Vector2(16, 16) # Small things are still easy to grab.

var kind: Kind
var module: ModuleDefinition
var scrapture: ScraptureRuntime
var home: Vector2
var sprite := Sprite2D.new()
var outline: Sprite2D
var touch_area: Rect2
var frames: SpriteFrames # Only for party members, which keep breathing.
var time: float = randf() * 4.0


static func create(item_kind: Kind, texture: Texture2D) -> GroundItem:
	if texture == null:
		texture = PlaceholderTexture2D.new() # A module without any picture yet.
		texture.size = MIN_SIZE
	var item := GroundItem.new()
	item.kind = item_kind
	item.sprite.texture = texture
	item.add_child(item.sprite)
	item.outline = create_outline(texture, GOLD)
	item.outline.hide()
	item.add_child(item.outline)
	var drawn := Rect2(get_drawn_rect(texture))
	item.touch_area = Rect2(drawn.position - texture.get_size() / 2.0, drawn.size)
	var missing := (MIN_SIZE - drawn.size).max(Vector2.ZERO)
	item.touch_area = item.touch_area.grow_individual(missing.x / 2.0, missing.y / 2.0, missing.x / 2.0, missing.y / 2.0)
	return item


static func create_outline(texture: Texture2D, color: Color) -> Sprite2D:
	var edge := Sprite2D.new()
	edge.texture = texture
	var look := ShaderMaterial.new()
	look.shader = OUTLINE
	look.set_shader_parameter("glow_color", color)
	look.set_shader_parameter("pulse_speed", 6.0)
	edge.material = look
	return edge


static func get_drawn_rect(texture: Texture2D) -> Rect2i:
	var image := texture.get_image()
	if image == null or image.is_empty():
		return Rect2i(Vector2i.ZERO, texture.get_size())
	if image.is_compressed():
		image.decompress()
	return image.get_used_rect()


func _process(delta: float) -> void:
	if frames == null:
		return
	time += delta
	var clip := &"idle_down"
	sprite.texture = frames.get_frame_texture(clip, int(time * frames.get_animation_speed(clip)) % frames.get_frame_count(clip))
	outline.texture = sprite.texture


func contains(point: Vector2) -> bool:
	return touch_area.has_point(point - position)


func set_focused(focused: bool) -> void:
	outline.visible = focused


# While it is in the hand, its place is empty.
func set_picked_up(picked_up: bool) -> void:
	visible = not picked_up


func glide_home() -> void:
	create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(self, "position", home, GLIDE_TIME)
