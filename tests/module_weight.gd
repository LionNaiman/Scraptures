extends SceneTree

const MAIN = preload("res://scenes/main.tscn")
const ENGINE = preload("res://resources/modules/engine.tres")
const BATTERY = preload("res://resources/modules/battery.tres")
const ARMOR = preload("res://resources/modules/armor_plate.tres")
const FAST = preload("res://resources/scraptures/fast_wild_scrapture.tres")
const SLOW = preload("res://resources/scraptures/slow_wild_scrapture.tres")
var failed := false


func _initialize() -> void:
	BattlePresenter.animated = false
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func run() -> void:
	var main = MAIN.instantiate()
	main.get_node("Story").skip_intro = true
	root.add_child(main)
	var starter: ScraptureRuntime = main.selected_scrapture
	var panel: LoadoutPanel = main.inventory_screen.loadout_panel

	# Modules, final Speed, loadout text, and whether the Starter acts before Fast Wild.
	for case in [
		[[], 5, "Weight: 0 / 3", false],
		[[ENGINE], 7, "Weight: 2 / 3", true],
		[[BATTERY], 5, "Weight: 1 / 3", false],
		[[ARMOR], 5, "Weight: 3 / 3", false],
		[[ENGINE, BATTERY], 7, "Weight: 3 / 3", true],
		[[ENGINE, ARMOR], 5, "Weight: 5 / 3 (-2 Speed)", false],
		[[BATTERY, ARMOR], 4, "Weight: 4 / 3 (-1 Speed)", false],
	]:
		var label := str(case[2])
		for module in case[0]:
			check(starter.equip_module(module), label + " blocked equipping")
		check(starter.get_final_speed() == case[1], "%s: Speed %d" % [label, starter.get_final_speed()])
		check(panel.weight_label.text == case[2], "Loadout shows " + panel.weight_label.text)
		check(panel.speed_label.text == "Speed: %d" % case[1], label + " Speed label")
		main.battle.player_scrapture = starter
		main.battle.enemy_scrapture = ScraptureRuntime.new()
		main.battle.enemy_scrapture.initialize(FAST)
		check((main.battle.get_first_scrapture() == starter) == case[3], label + " turn order")
		for module in case[0]:
			starter.unequip_module(module)

	# Each species has its own limit: the turtle carries what slows the fox.
	for case in [[FAST, 7], [SLOW, 5]]:
		var member := ScraptureRuntime.new()
		member.initialize(case[0])
		member.equip_module(ENGINE)
		member.equip_module(BATTERY)
		check(member.get_final_speed() == case[1], "%s Speed %d" % [case[0].display_name, member.get_final_speed()])
	if not failed:
		print("PASS: module weight, Speed penalty and turn order")
	quit(1 if failed else 0)
