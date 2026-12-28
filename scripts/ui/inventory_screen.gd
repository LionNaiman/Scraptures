class_name InventoryScreen
extends Control
# Zetz's things on his old map. This screen only shows and asks; main.gd applies the rules and answers
# through the display_ functions. Nothing changes hands before an item is dropped, so closing is always safe.

signal equip_requested(module: ModuleDefinition)
signal unequip_requested(module: ModuleDefinition)
signal repair_requested
signal scrapture_selected(scrapture: ScraptureRuntime)

const REPAIR_PART: Texture2D = preload("res://art/world/details/gear.png")
const PAPER: Texture2D = preload("res://art/ui/inventory/paper_map.png")
const SPARK_COLOR := Color(1.0, 0.42, 0.08) # Pale sparks would disappear on the paper.

# All places are in map pixels, counted from the middle of the paper. The map is drawn at ZOOM.
const ZOOM: float = 2.0
const PAPER_AREA := Rect2(-205, -105, 410, 210)
const MODULE_START := Vector2(-184, -78)
const MODULE_STEP := Vector2(42, 34)
const MODULE_COLUMNS: int = 3
const MODULE_ROWS: int = 4
const PART_START := Vector2(92, 58)
const PART_STEP := Vector2(27, 25)
const PART_COLUMNS: int = 4
const PART_ROWS: int = 2
const PARTY_CENTER := Vector2(-10, 84)
const PARTY_WIDTH: float = 150.0
const PILE_OFFSET := Vector2(6, -5) # When all places are taken, things lie on top of each other.
const OFF_BODY := Vector2(-95, 20) # Where the hand waits when the keyboard aims at the paper.

const CLICK_DISTANCE: float = 6.0 # A shorter drag was a click: the item stays in the hand.
const UNFOLD_TIME: float = 0.28
const ZOOM_TIME: float = 0.32
const SMALL_ZOOM: float = 0.22

var displayed_scraptures: Array[ScraptureRuntime] = []
var displayed_scrapture: ScraptureRuntime
var repair_parts: int = 0
var module_items: Array[GroundItem] = []
var part_items: Array[GroundItem] = []
var party_items: Array[GroundItem] = []

var focused: GroundItem
var held: GroundItem # The item whose picture is in the hand. It keeps its place until it is dropped.
var aims_at_body: bool = false # Only for the keyboard.
var uses_mouse: bool = true
var press_position: Vector2
var arrival: Vector2 = Vector2.INF # Where a module that was pulled off lands.
var motion: Tween
var opened_from: Vector2

@onready var dim_background: ColorRect = $DimBackground
@onready var ground: Node2D = $Ground
@onready var things: Node2D = $Ground/Things
@onready var portrait: ScrapturePortrait = $Ground/Portrait
@onready var hand: Node2D = $Ground/Hand
@onready var hand_picture: Sprite2D = $Ground/Hand/Picture
@onready var hand_shadow: Sprite2D = $Ground/Hand/Shadow
@onready var loadout_panel: LoadoutPanel = $Ground/LoadoutPanel
@onready var info_label: Label = $Ground/InfoLabel
@onready var feedback_label: Label = $Ground/FeedbackLabel


func _ready() -> void:
	hand.hide()
	_finish_motion()
	visibility_changed.connect(_on_visibility_changed)


# --- What main.gd tells the screen ---

func show_feedback(message: String) -> void:
	feedback_label.text = message


# Items keep their places. Only what is new gets one, and only what is gone disappears.
func display_inventory(inventory: ModuleInventory) -> void:
	var wanted := inventory.get_modules().duplicate()
	var old_items := module_items.duplicate()
	if held in old_items: # Of two equal modules, the one in the hand is the one that leaves.
		old_items.erase(held)
		old_items.append(held)
	for item: GroundItem in old_items:
		if wanted.has(item.module):
			wanted.erase(item.module)
		else:
			module_items.erase(item)
			_remove(item)
	for module: ModuleDefinition in wanted:
		var item := GroundItem.create(GroundItem.Kind.LOOSE_MODULE, module.get_attached_texture())
		item.module = module
		item.home = _find_free_place(module_items, MODULE_START, MODULE_STEP, MODULE_COLUMNS, MODULE_ROWS)
		_add(item, module_items)


func display_repair_parts(count: int) -> void:
	repair_parts = count
	while part_items.size() > count:
		var item: GroundItem = held if held in part_items else part_items.back()
		part_items.erase(item)
		_remove(item)
	while part_items.size() < count:
		var item := GroundItem.create(GroundItem.Kind.REPAIR_PART, REPAIR_PART)
		item.home = _find_free_place(part_items, PART_START, PART_STEP, PART_COLUMNS, PART_ROWS)
		_add(item, part_items)


func display_party(party: Array[ScraptureRuntime]) -> void:
	displayed_scraptures = party
	_refresh_party()


func display_scrapture(scrapture: ScraptureRuntime) -> void:
	if displayed_scrapture != scrapture:
		if displayed_scrapture != null:
			displayed_scrapture.health_changed.disconnect(_refresh_tag)
			displayed_scrapture.changed.disconnect(_refresh_scrapture)
		displayed_scrapture = scrapture
		scrapture.health_changed.connect(_refresh_tag)
		scrapture.changed.connect(_refresh_scrapture)
	_refresh_party()
	_refresh_scrapture()


func _refresh_scrapture() -> void:
	if held in portrait.attached:
		_empty_hand()
	if focused in portrait.attached:
		_focus(null)
	portrait.display(displayed_scrapture)
	_refresh_tag()


func _refresh_party() -> void:
	for item: GroundItem in party_items:
		_remove(item)
	party_items.clear()
	var others := displayed_scraptures.filter(func(member: ScraptureRuntime) -> bool: return member != displayed_scrapture)
	var step := minf(44.0, PARTY_WIDTH / maxi(1, others.size()))
	for i in others.size():
		var member: ScraptureRuntime = others[i]
		var frames := member.definition.overworld_frames
		var item := GroundItem.create(GroundItem.Kind.PARTY_MEMBER, frames.get_frame_texture("idle_down", 0))
		item.scrapture = member
		item.frames = frames
		item.home = PARTY_CENTER + Vector2((i - (others.size() - 1) / 2.0) * step, 0)
		_add(item, party_items)


func _refresh_tag() -> void:
	if displayed_scrapture == null:
		return
	loadout_panel.display_scrapture(displayed_scrapture, _preview_change())


# The Scrapture as it would be with the module that is held or looked at. Null when nothing would change.
func _preview_change() -> ScraptureRuntime:
	var item := held if held != null else focused
	if item == null or item.module == null:
		return null
	var after := ScraptureRuntime.new()
	after.initialize(displayed_scrapture.definition)
	after.equipped_modules = displayed_scrapture.equipped_modules.duplicate()
	if item.kind == GroundItem.Kind.ATTACHED_MODULE:
		return after if after.unequip_module(item.module) else null
	return after if after.equip_module(item.module) else null


# --- Places on the paper ---

func _add(item: GroundItem, list: Array[GroundItem]) -> void:
	list.append(item)
	things.add_child(item)
	item.position = item.home
	if arrival != Vector2.INF and item.kind == GroundItem.Kind.LOOSE_MODULE:
		item.position = arrival
		arrival = Vector2.INF
		item.glide_home()


func _remove(item: GroundItem) -> void:
	if item == held:
		_empty_hand()
	if item == focused:
		_focus(null)
	item.queue_free()


func _find_free_place(items: Array[GroundItem], start: Vector2, step: Vector2, columns: int, rows: int) -> Vector2:
	var index := 0
	while true:
		var cell := index % (columns * rows)
		# A little out of line, but always the same, so things look dropped there and never jump around.
		var untidy := Vector2((cell * 7) % 5 - 2, (cell * 5) % 7 - 3)
		var place := start + Vector2(cell % columns, cell / columns) * step + untidy + PILE_OFFSET * (index / (columns * rows))
		if not items.any(func(item: GroundItem) -> bool: return item.home == place):
			return place
		index += 1
	return start


# --- Looking, picking up and dropping ---

func get_items() -> Array[GroundItem]:
	return portrait.attached + module_items + part_items + party_items


# Attached modules are children of the breathing body, so ask for the place on the map.
func get_map_position(item: GroundItem) -> Vector2:
	if item.kind == GroundItem.Kind.ATTACHED_MODULE:
		return portrait.position + portrait.get_place(item.module)
	return item.home


func find_item_at(point: Vector2) -> GroundItem:
	var closest: GroundItem = null
	for item: GroundItem in get_items():
		var offset := point - get_map_position(item)
		if item.touch_area.has_point(offset) and (closest == null or offset.length() < point.distance_to(get_map_position(closest))):
			closest = item
	return closest


func _find_nearest_item(point: Vector2) -> GroundItem:
	var nearest: GroundItem = null
	for item: GroundItem in get_items():
		if nearest == null or point.distance_to(get_map_position(item)) < point.distance_to(get_map_position(nearest)):
			nearest = item
	return nearest


func _focus(item: GroundItem) -> void:
	if focused == item:
		return
	if is_instance_valid(focused):
		focused.set_focused(false)
	focused = item
	info_label.text = ""
	if item != null:
		item.set_focused(true)
		info_label.text = _describe(item)
	_refresh_tag()


func _describe(item: GroundItem) -> String:
	match item.kind:
		GroundItem.Kind.PARTY_MEMBER:
			return "%s   Health %d / %d" % [item.scrapture.definition.display_name, item.scrapture.current_health, item.scrapture.get_final_max_health()]
		GroundItem.Kind.REPAIR_PART:
			return "Repair Part"
		_:
			return item.module.display_name


func pick_up(item: GroundItem) -> void:
	_focus(item)
	held = item
	held.set_picked_up(true)
	aims_at_body = item.kind != GroundItem.Kind.ATTACHED_MODULE
	hand_picture.texture = item.sprite.texture
	hand_shadow.texture = item.sprite.texture
	hand.position = get_map_position(item)
	hand.show()
	show_feedback("")
	if item.kind == GroundItem.Kind.LOOSE_MODULE:
		portrait.show_place(item.module, displayed_scrapture.can_equip_module(item.module))
	_refresh_tag()


func _empty_hand() -> void:
	if held == null:
		return
	held.set_picked_up(false)
	held = null
	hand.hide()
	portrait.hide_place()
	_refresh_tag()


func drop(point: Vector2) -> void:
	var item := held
	var on_body := portrait.contains(point)
	match item.kind:
		GroundItem.Kind.LOOSE_MODULE when on_body:
			_try_attach(item)
		GroundItem.Kind.ATTACHED_MODULE when not on_body:
			arrival = point.clamp(PAPER_AREA.position, PAPER_AREA.end)
			unequip_requested.emit(item.module)
			arrival = Vector2.INF
		GroundItem.Kind.REPAIR_PART when on_body:
			_try_repair()
	if held != null: # Nobody took it.
		_slide_back(hand.position)
	elif not uses_mouse:
		_focus(_find_nearest_item(point)) # The keyboard goes on from here.


func _try_attach(item: GroundItem) -> void:
	var module := item.module
	var count := displayed_scrapture.equipped_modules.size()
	equip_requested.emit(module)
	if displayed_scrapture.equipped_modules.size() > count:
		_spark(portrait.position + portrait.get_place(module))
		portrait.play_hop()
	else:
		portrait.play_refusal()


func _try_repair() -> void:
	var health := displayed_scrapture.current_health
	if health >= displayed_scrapture.get_final_max_health():
		show_feedback("%s is at full Health." % displayed_scrapture.definition.display_name)
		return
	repair_requested.emit()
	if displayed_scrapture.current_health > health:
		_spark(portrait.position + Vector2(0, 10))
		portrait.play_hop()


func _slide_back(from: Vector2) -> void:
	var item := held
	_empty_hand()
	if item.kind == GroundItem.Kind.ATTACHED_MODULE:
		return # It only clicks back into its place.
	item.position = from
	item.glide_home()


func _spark(at: Vector2) -> void:
	var burst := Burst.spawn(ground, at, SPARK_COLOR)
	burst.amount = 30
	burst.scale_amount_min = 1.5
	burst.scale_amount_max = 3.5


func _choose(item: GroundItem) -> void:
	scrapture_selected.emit(item.scrapture)
	portrait.play_hop()


# --- Mouse ---

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		uses_mouse = true
		var point: Vector2 = ground.transform.affine_inverse() * (event as InputEventMouse).position
		if held != null:
			hand.position = point
		elif event is InputEventMouseMotion:
			_focus(find_item_at(point))
	var button := event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if button.pressed and held == null:
		press_position = button.position
		_use(find_item_at(ground.transform.affine_inverse() * button.position))
	elif held != null and (button.pressed or button.position.distance_to(press_position) > CLICK_DISTANCE):
		drop(ground.transform.affine_inverse() * button.position)


func _use(item: GroundItem) -> void:
	if item == null:
		return
	if item.kind == GroundItem.Kind.PARTY_MEMBER:
		_choose(item)
	else:
		pick_up(item)


# --- Keyboard ---

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		uses_mouse = false
		if held != null:
			drop(_get_keyboard_target())
		else:
			_use(focused)
		return
	for action: String in Player.MOVE_ACTIONS:
		if event.is_action_pressed(action, true):
			get_viewport().set_input_as_handled()
			uses_mouse = false
			_move_focus(Player.MOVE_ACTIONS[action])
			return


func _get_keyboard_target() -> Vector2:
	if aims_at_body:
		return portrait.position + (portrait.get_place(held.module) if held.module != null else Vector2.ZERO)
	return OFF_BODY if held.kind == GroundItem.Kind.ATTACHED_MODULE else held.home


func _move_focus(direction: Vector2) -> void:
	if held != null:
		aims_at_body = not aims_at_body
		return
	if focused == null:
		if not get_items().is_empty():
			_focus(get_items()[0])
		return
	var here := get_map_position(focused)
	var best: GroundItem = null
	var best_score := INF
	for item: GroundItem in get_items():
		var offset := get_map_position(item) - here
		var ahead := offset.dot(direction)
		var aside := absf(offset.dot(direction.orthogonal()))
		if item == focused or ahead < 4.0 or aside > ahead * 2.5:
			continue
		var score := ahead + aside * 2.0
		if score < best_score:
			best_score = score
			best = item
	if best != null:
		_focus(best)


func _process(delta: float) -> void:
	if held != null and not uses_mouse:
		hand.position = hand.position.lerp(_get_keyboard_target() - Vector2(0, 5), 1.0 - exp(-18.0 * delta))


# --- Opening and closing ---

# Unfolds a small map in front of Zetz, then brings it close. Everything works from the first frame.
func open(from: Vector2) -> void:
	opened_from = from + Vector2(0, 58) # In front of his knee.
	show()
	show_feedback("")
	_focus(null)
	ground.position = opened_from
	ground.scale = Vector2(0.03, SMALL_ZOOM)
	dim_background.modulate.a = 0.0
	motion = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	motion.tween_property(ground, "scale:x", SMALL_ZOOM, UNFOLD_TIME)
	motion.set_ease(Tween.EASE_IN_OUT)
	motion.tween_property(ground, "scale", Vector2.ONE * ZOOM, ZOOM_TIME)
	motion.parallel().tween_property(ground, "position", size / 2.0, ZOOM_TIME)
	motion.parallel().tween_property(dim_background, "modulate:a", 1.0, ZOOM_TIME)


# The screen is gone at once, so the player can walk. Only a picture of the map still folds away.
func close() -> void:
	hide()
	var paper := Sprite2D.new()
	paper.texture = PAPER
	paper.position = size / 2.0
	paper.scale = Vector2.ONE * ZOOM
	get_parent().add_child(paper)
	var folding := paper.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	folding.tween_property(paper, "position", opened_from, 0.2)
	folding.parallel().tween_property(paper, "scale", Vector2.ONE * SMALL_ZOOM, 0.2)
	folding.tween_property(paper, "scale:x", 0.0, 0.12)
	folding.tween_callback(paper.queue_free)


# Any key or click skips the opening, and still does what it normally does.
func _input(event: InputEvent) -> void:
	if visible and event.is_pressed() and not event.is_echo():
		_finish_motion()


func _finish_motion() -> void:
	if motion != null:
		motion.kill()
		motion = null
	ground.position = size / 2.0
	ground.scale = Vector2.ONE * ZOOM
	dim_background.modulate.a = 1.0


func _on_visibility_changed() -> void:
	if not visible:
		_empty_hand()
		_finish_motion()
