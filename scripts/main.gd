extends Node2D
#@oneready - initiatlize the variable only once the node and the child exist
#$ScrapLabel - find the child of the current node named scrapLabel


@onready var goal_label: Label = $HUD/GoalLabel
const REPAIR_PART_HEALTH: int = 8
var repair_parts: int = 0
# Without the junk arm, Zetz cannot open heavy things. The story switches this.
var has_arm: bool = false:
	set(value):
		has_arm = value
		player.set_look(Player.Look.JUNK_ARM if has_arm else Player.Look.NO_HAND)
		_update_salvage_spots()
@export var arm_definition: ScraptureDefinition
var arm: ScraptureRuntime # Uses the same module rules as a Scrapture. Empty until it is built.
var module_inventory: ModuleInventory = ModuleInventory.new() #this is the array that will be used to store the collected modules
@export var starter_definition: ScraptureDefinition #this is the definition that will be used to store the starter scrapture
var starter_scrapture: ScraptureRuntime #this is the scrapture that will be used to store the starter scrapture
var scrapture_party: Array[ScraptureRuntime] = []
var selected_scrapture: ScraptureRuntime #this is the scrapture that will be used to store the selected scrapture
var enemy_scrapture: ScraptureRuntime
var _starting_battle: bool = false
@onready var player: Player = $WorldSort/Player
@onready var starting_position: Vector2 = player.global_position
var retry_scene: PackedScene
var retry_parent: Node
var retry_position: Vector2
var battles_won: int = 0
var boss_defeated: bool = false
@onready var battle: Battle = $Battle 
@onready var end_screen: EndScreen = $EndScreen
@onready var pause_menu: PauseMenu = $PauseMenu
@onready var inventory_screen: InventoryScreen = $HUD/InventoryScreen
@onready var repair_station: RepairStation = $RepairStation
@onready var story: Story = $Story
@onready var transition: ScreenTransition = $ScreenTransition


func _ready() -> void: 
	var world_map: WorldArea = $WorldSort/WorldMap
	player.set_camera_limits(world_map.bounds)
	$Atmosphere.cover(world_map.bounds)
	for spot: SalvageSpot in get_salvage_spots():
		spot.completed.connect(_on_salvage_spot_searched)
	repair_station.find_problem = find_station_problem
	repair_station.completed.connect(_on_repair_station_used.unbind(1))
	battle.battle_ended.connect(_on_battle_ended) #battle ended signal connection
	battle.recovery_requested.connect(_on_recovery_requested)
	battle.battle_won.connect(_on_battle_won)
	end_screen.restart_requested.connect(restart_game)
	end_screen.quit_requested.connect(quit_game)
	pause_menu.restart_requested.connect(restart_game)
	pause_menu.quit_requested.connect(quit_game)
	battle.scrapture_captured.connect(_on_scrapture_captured) #scrapture captured signal connection
	battle.module_salvaged.connect(_on_module_salvaged)
	

	

	# Display the scrapture and inventory 
	inventory_screen.display_inventory(module_inventory)
	inventory_screen.equip_requested.connect(_on_equip_requested) #connect the equip requested signal to the _on_equip_requested function
	inventory_screen.repair_requested.connect(_on_repair_part_requested)
	inventory_screen.display_repair_parts(repair_parts)
	inventory_screen.unequip_requested.connect(_on_unequip_requested) #connect the unequip requested signal to the _on_unequip_requested function
	inventory_screen.scrapture_selected.connect(_on_scrapture_selected)
	story.begin()



func _on_unequip_requested(module: ModuleDefinition) -> void:
	var unequipped_successfully: bool = try_unequip_module_to_inventory(module)

	if not unequipped_successfully:
		return

	inventory_screen.show_feedback("")
	inventory_screen.display_inventory(module_inventory)
	inventory_screen.display_scrapture(selected_scrapture)



func _on_battle_won(enemy: ScraptureRuntime) -> void:
	battles_won += 1
	get_tree().call_group("gate", "update_progress", battles_won)
	story.update_objective()
	if enemy.definition.is_boss:
		boss_defeated = true


func restart_game() -> void:
	get_tree().reload_current_scene()


func quit_game() -> void:
	get_tree().quit()


func _on_battle_ended() -> void:
	transition.play(0.35, false)
	retry_scene = null
	retry_parent = null
	goal_label.show()
	inventory_screen.display_scrapture(selected_scrapture)
	print_party()
	if boss_defeated:
		end_screen.show_result(scrapture_party, battles_won)
		return
	player.set_movement_enabled(true)


func _on_recovery_requested() -> void:
	player.return_to_start(starting_position)
	heal_party()
	if retry_scene:
		var encounter := retry_scene.instantiate() as EncounterTrigger
		encounter.position = retry_position
		encounter.monitoring = false
		encounter.encounter_triggered.connect(_on_encounter_triggered)
		retry_parent.add_child(encounter)
		# Let physics apply the player's teleport before checking this area for contact.
		await get_tree().physics_frame
		encounter.set_deferred("monitoring", true)

func heal_party() -> bool:
	var healed := false
	for member in scrapture_party:
		if member.current_health < member.get_final_max_health():
			member.current_health = member.get_final_max_health()
			healed = true
	return healed


func find_station_problem() -> String:
	if scrapture_party.all(func(member: ScraptureRuntime) -> bool: return member.current_health >= member.get_final_max_health()):
		return "Party is at full Health"
	return "" if repair_parts > 0 else "You need a repair part"


# One part repairs everyone, which is a better deal than using it in the inventory.
func _on_repair_station_used() -> void:
	if battle.is_active() or find_station_problem() != "":
		return
	repair_parts -= 1
	inventory_screen.display_repair_parts(repair_parts)
	heal_party()
	repair_station.play_repair_effect()
	repair_station.show_message("Party repaired!")


func _on_module_salvaged(module: ModuleDefinition) -> void:
	module_inventory.add_module(module)
	inventory_screen.display_inventory(module_inventory)
	story.update_objective()


func _on_scrapture_captured(scrapture: ScraptureRuntime) -> void:
	if scrapture == null:
		return

	if scrapture_party.has(scrapture):
		return

	scrapture_party.append(scrapture)
	inventory_screen.display_party(scrapture_party)
	inventory_screen.display_scrapture(selected_scrapture)

	print(
		"Added to party: ",
		scrapture.definition.display_name
	)

	print(
		"Party size: ",
		scrapture_party.size()
	)

func _on_encounter_triggered(encounter: EncounterTrigger) -> void:
	if start_battle(encounter.scrapture_definition):
		retry_scene = PackedScene.new()
		retry_scene.pack(encounter)
		retry_parent = encounter.get_parent()
		retry_position = encounter.spawn_position
		# Release the original name even if recovery happens before frame cleanup.
		encounter.name = "Consumed_" + str(encounter.get_instance_id())
		encounter.queue_free()



	
func _on_scrapture_selected(
	scrapture: ScraptureRuntime
) -> void:
	if not scrapture_party.has(scrapture):
		return

	selected_scrapture = scrapture

	inventory_screen.display_scrapture(
		selected_scrapture
	)

	inventory_screen.show_feedback("")
func _on_equip_requested(module: ModuleDefinition) -> void:
	var equipped_successfully: bool = try_equip_module_from_inventory(module)

	if not equipped_successfully:
		if selected_scrapture != null and selected_scrapture.equipped_modules.has(module):
			inventory_screen.show_feedback("%s is already equipped." % module.display_name)
		else:
			inventory_screen.show_feedback("Not enough Attachment Capacity.")
		return

	inventory_screen.show_feedback("")
	inventory_screen.display_inventory(module_inventory)
	inventory_screen.display_scrapture(selected_scrapture)
	story.update_objective()

func create_starter_scrapture() -> void: #this is the function that will be called to create the starter scrapture
	if starter_definition == null:
		push_warning("Main has no starter ScraptureDefinition assigned.")
		return

	starter_scrapture = ScraptureRuntime.new()
	starter_scrapture.initialize(starter_definition)
	scrapture_party.append(starter_scrapture)
	selected_scrapture = starter_scrapture
	print("Starter: ", starter_scrapture.definition.display_name)
	print("Starting health: ", starter_scrapture.current_health)


# Bolter joins. Until then there is no party, so no battle can start.
func receive_starter() -> void:
	create_starter_scrapture()
	inventory_screen.display_party(scrapture_party)
	if selected_scrapture != null:
		inventory_screen.display_scrapture(selected_scrapture)


func build_arm(core: ModuleDefinition) -> void:
	arm = ScraptureRuntime.new()
	arm.initialize(arm_definition)
	arm.equip_module(core)
	has_arm = true


func show_objective(text: String) -> void:
	goal_label.text = text

func create_enemy_scrapture(
	enemy_definition: ScraptureDefinition
) -> void:
	if enemy_definition == null:
		push_warning("Cannot create enemy without a ScraptureDefinition.")
		return

	enemy_scrapture = ScraptureRuntime.new()
	enemy_scrapture.initialize(enemy_definition)

	print(
		"Created enemy: ",
		enemy_scrapture.definition.display_name
	)

func _unhandled_input(event: InputEvent) -> void: #this is the function that will be called when the input is received
	if event.is_action_pressed("ui_cancel") and not end_screen.visible:
		get_viewport().set_input_as_handled()
		if inventory_screen.visible:
			close_inventory()
		else:
			pause_menu.open()
		return
	if battle.is_presenting():
		# Any key speeds up what is being shown.
		if (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed() and not event.is_echo():
			battle.presenter.hurry()
		return
	if battle.current_state == Battle.BattleState.AWAITING_CONTINUE and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		battle.acknowledge_result()
		return
	if event.is_action_pressed("inventory"):
		if battle.is_active() or end_screen.visible or story.is_scene_playing or scrapture_party.is_empty():
			return

		if inventory_screen.visible:
			close_inventory()
		else:
			open_inventory()
	if battle.current_state != Battle.BattleState.WAITING_FOR_PLAYER_ACTION:
		return

	if event.is_action_pressed("battle_basic_attack"):
		battle.perform_basic_attack_round()
	if event.is_action_pressed("battle_guard"):
		battle.perform_guard_round()
	if event.is_action_pressed("battle_module_move"):
		battle.perform_granted_move_at_index(0)
	if event.is_action_pressed("battle_module_move_2"):
		battle.perform_granted_move_at_index(1)	
	if event.is_action_pressed("battle_module_move_3"):
		battle.perform_granted_move_at_index(2)



# Zetz kneels and lays everything out on his map.
func open_inventory() -> void:
	player.set_movement_enabled(false)
	player.kneel()
	inventory_screen.open(player.get_global_transform_with_canvas().origin)


func close_inventory() -> void:
	inventory_screen.close()
	player.stand_up()
	player.set_movement_enabled(true)


func get_salvage_spots() -> Array[SalvageSpot]:
	var spots: Array[SalvageSpot] = []
	for node: Node in get_tree().get_nodes_in_group("interactable"):
		if node is SalvageSpot and is_ancestor_of(node):
			spots.append(node)
	return spots


func _update_salvage_spots() -> void:
	for spot: SalvageSpot in get_salvage_spots():
		spot.arm_available = has_arm


# The item is owned at once; only its picture still has to fly to the player.
func _on_salvage_spot_searched(spot: SalvageSpot) -> void:
	if spot.module != null:
		module_inventory.add_module(spot.module)
		inventory_screen.display_inventory(module_inventory)
	else:
		repair_parts += 1
		inventory_screen.display_repair_parts(repair_parts)
	story.update_objective()
	FoundItem.spawn(self, spot.global_position - Vector2(0, spot.prompt_height * 0.6), spot.get_item_name(), spot.get_item_icon(), player)


func _on_repair_part_requested() -> void:
	if not try_use_repair_part():
		return
	inventory_screen.show_feedback("%s repaired." % selected_scrapture.definition.display_name)
	inventory_screen.display_repair_parts(repair_parts)


func try_use_repair_part() -> bool:
	if repair_parts <= 0 or selected_scrapture == null or battle.is_active():
		return false
	var max_health := selected_scrapture.get_final_max_health()
	if selected_scrapture.current_health >= max_health:
		return false
	repair_parts -= 1
	selected_scrapture.current_health = mini(selected_scrapture.current_health + REPAIR_PART_HEALTH, max_health)
	return true


func try_equip_module_from_inventory(
	module: ModuleDefinition
) -> bool:
	if selected_scrapture == null:
		return false

	if not module_inventory.has_module(module):
		return false

	if not selected_scrapture.can_equip_module(module):
		return false

	module_inventory.remove_module(module)
	selected_scrapture.equip_module(module)

	return true




func try_unequip_module_to_inventory(
	module: ModuleDefinition
) -> bool:
	if selected_scrapture == null:
		return false

	if not selected_scrapture.unequip_module(module):
		return false

	module_inventory.add_module(module)

	return true


func print_party() -> void:
	print("----- PARTY -----")

	for scrapture: ScraptureRuntime in scrapture_party:
		print(
			scrapture.definition.display_name,
			" HP: ",
			scrapture.current_health,
			" / ",
			scrapture.get_final_max_health()
		)

	print("Party size: ", scrapture_party.size())
	print("-----------------")

func start_battle(
	enemy_definition: ScraptureDefinition
) -> bool:
	if _starting_battle or battle.is_active() or enemy_definition == null:
		return false

	if selected_scrapture == null:
		push_warning("No Scrapture selected for battle.")
		return false

	if selected_scrapture.is_defeated():
		print("Selected Scrapture is defeated and cannot battle.")
		return false

	# Initializing the battle UI can emit signals before Battle becomes active.
	_starting_battle = true
	create_enemy_scrapture(enemy_definition)

	battle.initialize(
		selected_scrapture,
		enemy_scrapture
	)

	var accepted := battle.is_active()
	if accepted:
		transition.play(0.45, true)
		inventory_screen.visible = false
		player.stand_up()
		goal_label.hide() # It would overlap the battle messages.
		player.set_movement_enabled(false)
	_starting_battle = false
	return accepted
