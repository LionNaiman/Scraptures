extends SceneTree
# Uses the inventory like a player: once with the mouse, once with the keyboard.

const MAIN = preload("res://scenes/main.tscn")
const ENGINE = preload("res://resources/modules/engine.tres")
const BATTERY = preload("res://resources/modules/battery.tres")
const ARMOR = preload("res://resources/modules/armor_plate.tres")
const SPECIES = [
	preload("res://resources/scraptures/starter_scrapture.tres"),
	preload("res://resources/scraptures/fast_wild_scrapture.tres"),
	preload("res://resources/scraptures/slow_wild_scrapture.tres"),
]
const EMPTY_PAPER := Vector2(-90, 0)
var main
var screen: InventoryScreen
var failed := false


func _initialize() -> void:
	BattlePresenter.animated = false
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func press(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		root.push_input(event, true)


func move_mouse(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = screen.ground.transform * at
	root.push_input(event, true)


func click(at: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = screen.ground.transform * at
	event.pressed = pressed
	root.push_input(event, true)


func drag(item: GroundItem, to: Vector2) -> void:
	var from := screen.get_map_position(item)
	move_mouse(from)
	click(from, true)
	check(screen.held == item, "The mouse did not pick it up")
	move_mouse(to)
	click(to, false)
	check(screen.held == null and not screen.hand.visible, "Something stayed in the hand")


func find_item(module: ModuleDefinition) -> GroundItem:
	for item in screen.module_items + screen.portrait.attached:
		if item.module == module:
			return item
	return null


# Everything owned, wherever it is. Must never change by moving things around.
func count_modules() -> int:
	var count: int = main.module_inventory.get_count()
	for member in main.scrapture_party:
		count += member.equipped_modules.size()
	return count


func check_items(when: String) -> void:
	var shown := screen.module_items.map(func(item): return item.module.display_name)
	var owned: Array = main.module_inventory.modules.map(func(module): return module.display_name)
	shown.sort()
	owned.sort()
	check(shown == owned, "%s: %s on the map, %s owned" % [when, shown, owned])
	check(count_modules() == 4, "%s: a module was lost or copied" % when)
	for item in screen.get_items():
		check(item.visible, "%s: an item is invisible" % when)
		check(InventoryScreen.PAPER_AREA.has_point(screen.get_map_position(item)), "%s: an item is off the paper" % when)


func run() -> void:
	for definition in SPECIES:
		check(definition.portrait != null, definition.display_name + " has no portrait")
		for module in [ENGINE, BATTERY, ARMOR]:
			check(module.attached_texture != null, module.display_name + " has no attached picture")
			check(definition.module_places.has(module), "%s has no place for %s" % [definition.display_name, module.display_name])

	main = MAIN.instantiate()
	main.get_node("Story").skip_intro = true
	root.add_child(main)
	screen = main.inventory_screen
	var body := screen.portrait.position
	var bolter: ScraptureRuntime = main.selected_scrapture
	for module in [ENGINE, BATTERY, ARMOR, ENGINE]:
		main._on_module_salvaged(module)
	main.repair_parts = 2
	screen.display_repair_parts(2)
	await process_frame

	# Opening: Zetz kneels, the map comes closer, and any key finishes that at once.
	press(KEY_I)
	check(screen.visible and main.player.is_kneeling and not main.player.movement_enabled, "The map did not open")
	check(screen.ground.scale.x < InventoryScreen.ZOOM, "No opening movement")
	await process_frame
	await process_frame
	check(main.player.animated_sprite.animation == Player.KNEEL, "Zetz does not kneel")
	press(KEY_SHIFT)
	check(screen.ground.scale.x == InventoryScreen.ZOOM and screen.ground.position == screen.size / 2.0, "A key did not skip the opening")
	check_items("After opening")

	# Mouse: looking shows the change, dropping on the body attaches.
	var speed := bolter.get_final_speed()
	move_mouse(screen.get_map_position(find_item(ENGINE)))
	check(screen.loadout_panel.speed_label.text == "Speed: %d > %d" % [speed, speed + 2], "Preview: " + screen.loadout_panel.speed_label.text)
	drag(find_item(ENGINE), body)
	check(bolter.equipped_modules == [ENGINE] and bolter.get_final_speed() == speed + 2, "Engine not attached")
	check(screen.portrait.attached.size() == 1, "The Engine is not on the body")
	move_mouse(EMPTY_PAPER)
	check(screen.loadout_panel.speed_label.text == "Speed: %d" % (speed + 2), "Preview stayed: " + screen.loadout_panel.speed_label.text)
	check_items("After attaching")

	# Impossible drops change nothing and say why.
	drag(find_item(ENGINE), body) # The spare one.
	check(bolter.equipped_modules == [ENGINE] and screen.feedback_label.text == "Engine is already equipped.", "Second Engine: " + screen.feedback_label.text)
	drag(find_item(BATTERY), EMPTY_PAPER)
	check(bolter.equipped_modules == [ENGINE], "Dropping on the paper attached it")
	drag(find_item(BATTERY), body)
	drag(find_item(ARMOR), body)
	check(bolter.equipped_modules == [ENGINE, BATTERY] and screen.feedback_label.text == "Not enough Attachment Capacity.", "Third module: " + screen.feedback_label.text)
	check_items("After refusals")

	# Pulling off, and letting go over the body again.
	drag(screen.portrait.attached[1], body)
	check(bolter.equipped_modules.size() == 2, "Letting go over the body removed it")
	drag(screen.portrait.attached[1], EMPTY_PAPER)
	check(bolter.equipped_modules == [ENGINE], "Battery not removed")
	check_items("After removing")

	# Repair parts are used only when there is damage.
	drag(screen.part_items[0], body)
	check(main.repair_parts == 2 and screen.part_items.size() == 2 and screen.feedback_label.text.contains("full Health"), "A part was wasted")
	bolter.current_health = 5
	drag(screen.part_items[0], body)
	check(bolter.current_health == 13 and main.repair_parts == 1 and screen.part_items.size() == 1, "Not repaired")

	# A short click keeps it in the hand until the next click.
	var battery := find_item(BATTERY)
	var place := screen.get_map_position(battery)
	click(place, true)
	click(place, false)
	check(screen.held == battery, "A click did not keep the item in the hand")
	click(body, true)
	click(body, false)
	check(bolter.equipped_modules == [ENGINE, BATTERY], "The second click did not attach it")

	# Closing with something in the hand loses nothing.
	click(screen.get_map_position(find_item(ARMOR)), true)
	check(screen.held != null, "Nothing held before closing")
	press(KEY_ESCAPE)
	check(not screen.visible and screen.held == null and main.player.movement_enabled and not main.player.is_kneeling, "Esc did not close the map")
	check_items("After closing while holding")

	# The party: the chosen one comes to the middle.
	var fox := ScraptureRuntime.new()
	fox.initialize(SPECIES[1])
	main._on_scrapture_captured(fox)
	press(KEY_I)
	press(KEY_SHIFT)
	click(screen.get_map_position(screen.party_items[0]), true)
	click(screen.get_map_position(screen.party_items[0]), false)
	check(main.selected_scrapture == fox and screen.portrait.scrapture == fox, "Zipfang was not chosen")
	check(screen.party_items.size() == 1 and screen.party_items[0].scrapture == bolter, "Bolter is not at the edge")

	# Keyboard: everything can be reached, and E picks up and puts down.
	var reached := {}
	screen._focus(null)
	press(KEY_D)
	var waiting: Array = [screen.focused]
	while not waiting.is_empty():
		var item: GroundItem = waiting.pop_back()
		reached[item] = true
		for key in [KEY_W, KEY_A, KEY_S, KEY_D]:
			screen._focus(item)
			press(key)
			if not reached.has(screen.focused):
				waiting.append(screen.focused)
	check(reached.size() == screen.get_items().size(), "The keyboard reaches %d of %d things" % [reached.size(), screen.get_items().size()])
	screen._focus(find_item(ARMOR))
	press(KEY_E)
	check(screen.held != null, "E did not pick it up")
	press(KEY_E)
	check(fox.equipped_modules == [ARMOR], "E did not attach it")
	check(screen.focused == screen.portrait.attached[0], "The keyboard lost its place")
	press(KEY_E)
	press(KEY_E)
	check(fox.equipped_modules.is_empty() and screen.held == null, "E did not take it off")
	check_items("After the keyboard")
	screen._focus(find_item(ARMOR))
	press(KEY_E)
	press(KEY_A)
	press(KEY_E)
	check(fox.equipped_modules.is_empty() and screen.held == null, "Aiming at the paper attached it")
	fox.current_health = 1
	screen._focus(screen.part_items[0])
	press(KEY_E)
	press(KEY_E)
	check(fox.current_health == 9 and main.repair_parts == 0, "The keyboard did not repair")
	screen._focus(screen.party_items[0])
	press(KEY_E)
	check(main.selected_scrapture == bolter, "The keyboard did not choose Bolter")
	press(KEY_I)
	check(not screen.visible, "I did not close the map")

	# Many things still have places on the paper, each its own.
	for i in 14:
		main.module_inventory.add_module(ARMOR)
	screen.display_inventory(main.module_inventory)
	screen.display_repair_parts(12)
	var places := {}
	for item in screen.module_items + screen.part_items:
		places[item.home] = true
		check(InventoryScreen.PAPER_AREA.has_point(item.home), "A pile left the paper")
	check(places.size() == screen.module_items.size() + 12, "Two things lie in the same place")
	if not failed:
		print("PASS: the inventory map with mouse and keyboard")
	quit(1 if failed else 0)
