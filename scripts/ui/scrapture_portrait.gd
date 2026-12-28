class_name ScrapturePortrait
extends Node2D
# The large Scrapture on the map. Its modules are children of its body, so they breathe and hop with it.

const BREATH_TIME: float = 2.8 # Seconds for one breath.
const BREATH_SIZE: float = 0.012
const GREEN := Color(0.45, 1.0, 0.5)
const RED := Color(1.0, 0.3, 0.25)

var scrapture: ScraptureRuntime
var attached: Array[GroundItem] = []
var touch_area: Rect2
var place_mark: Node2D # Shows where the held module belongs.
var time: float = 0.0
var hop: Tween

@onready var body: Node2D = $Body
@onready var picture: Sprite2D = $Body/Picture
@onready var shadow: Sprite2D = $Shadow


# The body's origin is between the feet, so breathing never lifts them off the paper.
func display(new_scrapture: ScraptureRuntime) -> void:
	if scrapture != new_scrapture:
		scrapture = new_scrapture
		picture.texture = get_picture(scrapture.definition)
		var drawn := GroundItem.get_drawn_rect(picture.texture)
		var feet := drawn.end.y - picture.texture.get_height() / 2.0
		body.position.y = feet
		picture.position.y = -feet
		shadow.position.y = feet - 6.0
		shadow.scale = Vector2(drawn.size.x / 34.0, 0.7)
		touch_area = Rect2(Vector2(drawn.position) - picture.texture.get_size() / 2.0, drawn.size).grow(8.0)
	for item: GroundItem in attached:
		item.queue_free()
	attached.clear()
	for module: ModuleDefinition in scrapture.equipped_modules:
		var item := GroundItem.create(GroundItem.Kind.ATTACHED_MODULE, module.get_attached_texture())
		item.module = module
		item.position = get_place(module) - body.position
		body.add_child(item)
		attached.append(item)


static func get_picture(definition: ScraptureDefinition) -> Texture2D:
	return definition.portrait if definition.portrait != null else definition.overworld_frames.get_frame_texture("idle_down", 0)


# Counted from the middle of the picture.
func get_place(module: ModuleDefinition) -> Vector2:
	return scrapture.definition.module_places.get(module, Vector2.ZERO)


func contains(point: Vector2) -> bool:
	return touch_area.has_point(point - position)


func show_place(module: ModuleDefinition, fits: bool) -> void:
	hide_place()
	place_mark = Node2D.new()
	place_mark.position = get_place(module) - body.position
	var ghost := Sprite2D.new()
	ghost.texture = module.get_attached_texture()
	ghost.modulate = Color(GREEN if fits else RED, 0.4)
	place_mark.add_child(ghost)
	place_mark.add_child(GroundItem.create_outline(module.get_attached_texture(), GREEN if fits else RED))
	body.add_child(place_mark)


func hide_place() -> void:
	if place_mark != null:
		place_mark.queue_free()
		place_mark = null


func play_hop() -> void:
	_start_reaction()
	hop.tween_property(body, "position:y", body.position.y - 7.0, 0.1).set_ease(Tween.EASE_OUT)
	hop.tween_property(body, "position:y", body.position.y, 0.13).set_ease(Tween.EASE_IN)


func play_refusal() -> void:
	_start_reaction()
	for x: float in [-3.0, 3.0, -2.0, 0.0]:
		hop.tween_property(body, "position:x", x, 0.05)


func _start_reaction() -> void:
	if hop != null and hop.is_running():
		hop.custom_step(1.0) # Finish the last one, so the body always ends in its place.
	hop = create_tween().set_trans(Tween.TRANS_QUAD)


func _process(delta: float) -> void:
	time += delta
	var breath := sin(time * TAU / BREATH_TIME) * BREATH_SIZE
	body.scale = Vector2(1.0 - breath * 0.5, 1.0 + breath)
