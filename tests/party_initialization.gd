extends SceneTree

const MainController = preload("res://scripts/main.gd")
const BattleHelper = preload("res://tests/support/battle_helper.gd")
const MAIN = preload("res://scenes/main.tscn")
var main: MainController
var failed := false


func _initialize() -> void:
	BattlePresenter.animated = false
	run.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)


func check_party(expected: Array, selected: ScraptureRuntime) -> void:
	var screen := main.inventory_screen
	var selector := screen.party_option_button
	check(main.scrapture_party == expected, "Party membership or order changed")
	check(selector.item_count == expected.size() and not selector.disabled, "Selector entry count")
	for i in mini(selector.item_count, expected.size()):
		check(selector.get_item_text(i) == expected[i].definition.display_name, "Incorrect party entry")
	check(main.selected_scrapture == selected and selector.selected == expected.find(selected), "Selection out of sync")
	check(screen.loadout_panel.name_label.text == selected.definition.display_name, "Incorrect displayed creature")
	check(screen.loadout_panel.health_label.text == "Health: %d / %d" % [
		selected.current_health, selected.get_final_max_health()], "Incorrect displayed HP")


func choose(index: int) -> void:
	var selector := main.inventory_screen.party_option_button
	selector.select(index)
	selector.item_selected.emit(index)


func capture_wild(definition: ScraptureDefinition) -> ScraptureRuntime:
	main.start_battle(definition)
	var enemy := main.battle.enemy_scrapture
	BattleHelper.capture(main.battle)
	return enemy


func run() -> void:
	main = MAIN.instantiate()
	main.get_node("Story").skip_intro = true
	root.add_child(main)
	var starter := main.starter_scrapture
	check_party([starter], starter)
	var wild: ScraptureDefinition = main.get_node("EncounterTrigger").scrapture_definition
	var first := capture_wild(wild)
	main.battle.scrapture_captured.emit(first)
	check_party([starter, first], starter)
	choose(1)
	check_party([starter, first], first)
	choose(0)
	check_party([starter, first], starter)
	choose(1)
	var second := capture_wild(wild)
	var party := [starter, first, second]
	check_party(party, first)
	for open in [true, false, true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_I
		for pressed in [true, false]:
			key.pressed = pressed
			root.push_input(key, true)
		check(main.inventory_screen.visible == open, "Inventory toggle")
		check_party(party, first)
	main.start_battle(wild)
	first.current_health = 1
	main.battle.perform_guard_round()
	check(main.battle.current_state == Battle.BattleState.DEFEATED, "Expected defeat")
	main.battle.recover_button.pressed.emit()
	check_party(party, first)
	if not failed:
		print("PASS: startup party, captures, selection, inventory and recovery")
	quit(1 if failed else 0)
