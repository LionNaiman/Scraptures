extends SceneTree
# Searching glowing props with the interact key, and using repair parts.

const MAIN = preload("res://scenes/main.tscn")
const FAST = preload("res://resources/scraptures/fast_wild_scrapture.tres")
var main: Node
var player: Player
var interactor: Interactor
var failed := false


func _initialize() -> void:
	BattlePresenter.animated = false
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


# Puts the player next to the prop, facing it from below.
func face(spot: SalvageSpot) -> void:
	player.global_position = spot.body.global_position + Vector2(0, 16)
	player.facing_direction = Vector2.UP
	await physics_frame
	await process_frame
	await process_frame


func hold(seconds: float) -> void:
	Input.action_press("interact")
	await create_timer(seconds).timeout


func release() -> void:
	Input.action_release("interact")
	await process_frame
	await process_frame


func use_part(screen: InventoryScreen) -> void:
	screen.pick_up(screen.part_items[0])
	screen.drop(screen.portrait.position)


func run() -> void:
	main = MAIN.instantiate()
	main.get_node("Story").skip_intro = true
	root.add_child(main)
	await process_frame
	player = main.player
	interactor = player.get_node("Interactor")
	var spots := main.get_node("WorldSort/WorldMap/Salvage")
	var trunk: SalvageSpot = spots.get_node("CarTrunk")
	var pile: SalvageSpot = spots.get_node("PartPile")
	check(not interactor.prompt.visible, "Prompt shown while facing nothing")

	# Letting go early cancels and loses nothing.
	await face(trunk)
	check(interactor.target == trunk and interactor.prompt.visible, "No prompt at the trunk")
	check(trunk.outline.is_visible_in_tree(), "The trunk does not glow")
	await hold(trunk.hold_time * 0.5)
	check(interactor.held_time > 0.0 and interactor.bar.visible, "Holding does not count")
	await release()
	check(interactor.held_time == 0.0 and not interactor.bar.visible, "Progress kept after letting go")
	check(trunk.visual.position == trunk.visual_position, "The trunk stayed shaken")
	await hold(trunk.hold_time * 0.6)
	check(not trunk.is_searched, "Two short holds were added up")
	await release()

	# Without the arm, heavy things refuse and light things still open.
	main.has_arm = false
	await hold(trunk.hold_time * 1.3)
	check(not trunk.is_searched and interactor.label.text == "Too heavy for one hand", "Opened a heavy thing with one hand")
	await release()
	await face(pile)
	await hold(pile.hold_time * 1.3)
	check(pile.is_searched and main.repair_parts == 1, "Light spot not searched without the arm")
	await release()
	main.has_arm = true

	# Nothing works while the player is locked, as in battles and menus.
	await face(trunk)
	main.inventory_screen.visible = true
	player.set_movement_enabled(false)
	await hold(trunk.hold_time * 1.3)
	check(not trunk.is_searched and not interactor.prompt.visible, "Searched while a menu is open")
	await release()
	main.inventory_screen.visible = false
	player.set_movement_enabled(true)
	main.start_battle(FAST)
	await hold(trunk.hold_time * 1.3)
	check(not trunk.is_searched, "Searched during a battle")
	main.selected_scrapture.current_health = 1
	check(not main.try_use_repair_part(), "Repair part used during a battle")
	await release()
	main.battle.current_state = Battle.BattleState.INACTIVE
	main.battle.battle_ui.hide()
	player.set_movement_enabled(true)

	# A full hold gives the item once, and one long press does not start again.
	await process_frame
	await hold(trunk.hold_time * 1.3)
	check(trunk.is_searched and main.module_inventory.modules == [trunk.module], "Trunk did not give its module")
	check(trunk.visual.texture == trunk.opened_texture, "The trunk still looks closed")
	check(not trunk.outline.visible and not interactor.prompt.visible, "The searched trunk still attracts attention")
	await create_timer(trunk.hold_time * 1.2).timeout
	trunk.complete()
	check(main.module_inventory.get_count() == 1, "The trunk gave its module twice")
	await release()

	# Repair parts, through the inventory screen.
	var bolter: ScraptureRuntime = main.selected_scrapture
	var screen: InventoryScreen = main.inventory_screen
	bolter.current_health = 5
	check(screen.part_items.size() == 1, "The repair part is not on the map")
	use_part(screen)
	check(bolter.current_health == 13 and main.repair_parts == 0, "Repaired to %d" % bolter.current_health)
	check(screen.part_items.is_empty(), "The used repair part is still on the map")
	main.repair_parts = 2
	main.inventory_screen.display_repair_parts(2)
	bolter.current_health = bolter.get_final_max_health() - 3
	use_part(screen)
	check(bolter.current_health == bolter.get_final_max_health(), "Repair went past the maximum")
	use_part(screen)
	check(screen.part_items.size() == 1 and not main.try_use_repair_part() and main.repair_parts == 1, "A part was wasted at full Health")
	bolter.current_health = 0
	check(main.try_use_repair_part() and bolter.current_health == 8, "A defeated Scrapture was not repaired")
	if not failed:
		print("PASS: salvaging and repair parts")
	quit(1 if failed else 0)
