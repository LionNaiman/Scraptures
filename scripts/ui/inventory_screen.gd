class_name InventoryScreen
extends Control
signal equip_requested(module: ModuleDefinition)
signal unequip_requested(module: ModuleDefinition)
signal repair_requested
signal scrapture_selected(scrapture: ScraptureRuntime)


@onready var dim_background: ColorRect = $DimBackground
@onready var loadout_panel: LoadoutPanel = (
	$Panel/Content/LeftColumn/LoadoutPanel
)

@onready var equip_button: Button = (
	$Panel/Content/RightColumn/EquipButton
)

@onready var unequip_button: Button = (
	$Panel/Content/RightColumn/UnequipButton
)

@onready var available_modules_option_button: OptionButton = (
	$Panel/Content/RightColumn/AvailableModulesOptionButton
)

@onready var equipped_modules_option_button: OptionButton = (
	$Panel/Content/RightColumn/EquippedModulesOptionButton
)

@onready var repair_button: Button = (
	$Panel/Content/RightColumn/RepairButton
)

@onready var feedback_label: Label = (
	$Panel/Content/RightColumn/FeedbackLabel
)

@onready var party_option_button: OptionButton = (
	$Panel/Content/LeftColumn/PartyOptionButton
)

var selected_module: ModuleDefinition
var displayed_modules: Array[ModuleDefinition] = []
var selected_equipped_module: ModuleDefinition
var displayed_equipped_modules: Array[ModuleDefinition] = []
var displayed_scraptures: Array[ScraptureRuntime] = []
var displayed_scrapture: ScraptureRuntime
var repair_parts: int = 0

func show_feedback(message: String) -> void:
	feedback_label.text = message

	
func display_inventory(inventory: ModuleInventory) -> void:
	displayed_modules = inventory.get_modules()
	if inventory.get_count() == 0:
		selected_module = null
		available_modules_option_button.clear()
		available_modules_option_button.disabled = true
		equip_button.disabled = true
		return
	available_modules_option_button.clear()
	available_modules_option_button.disabled = false
	equip_button.disabled = false

	for module: ModuleDefinition in inventory.get_modules():
		available_modules_option_button.add_item(module.display_name)
		
	selected_module = inventory.get_modules()[0]

func display_scrapture(scrapture: ScraptureRuntime) -> void: # Function to display the scrapture
	if displayed_scrapture != scrapture:
		if displayed_scrapture != null:
			displayed_scrapture.health_changed.disconnect(_refresh_stats)
			displayed_scrapture.changed.disconnect(_refresh_equipment)
		displayed_scrapture = scrapture
		scrapture.health_changed.connect(_refresh_stats)
		scrapture.changed.connect(_refresh_equipment)
	party_option_button.select(displayed_scraptures.find(scrapture))
	_refresh_equipment()


func _refresh_stats() -> void:
	loadout_panel.display_scrapture(displayed_scrapture)
	_refresh_repair_button()


func display_repair_parts(count: int) -> void:
	repair_parts = count
	_refresh_repair_button()


# Off at full Health, so a part is never wasted.
func _refresh_repair_button() -> void:
	repair_button.text = "Use Repair Part (%d)" % repair_parts
	repair_button.disabled = (
		repair_parts <= 0
		or displayed_scrapture == null
		or displayed_scrapture.current_health >= displayed_scrapture.get_final_max_health()
	)


func _refresh_equipment() -> void:
	_refresh_stats()
	equipped_modules_option_button.clear()
	displayed_equipped_modules = displayed_scrapture.equipped_modules

	if displayed_equipped_modules.is_empty():
		selected_equipped_module = null
		equipped_modules_option_button.disabled = true
		unequip_button.disabled = true
		return

	equipped_modules_option_button.disabled = false
	unequip_button.disabled = false

	for module: ModuleDefinition in displayed_equipped_modules:
		equipped_modules_option_button.add_item(module.display_name)

	selected_equipped_module = displayed_equipped_modules[0] #this is the command that will be sent to the selected equipped module variable to display the first equipped module


func _on_equip_button_pressed() -> void: # Function to equip a module
	if selected_module == null: #this is the command that will be sent to the selected module variable
		return

	equip_requested.emit(selected_module) #this is the command that will be sent to the equip requested signal
	

func _on_unequip_button_pressed() -> void: # Function to unequip a module
	if selected_equipped_module == null: #this is the command that will be sent to the selected equipped module variable
		return #this is the command that will be sent to the return function

	unequip_requested.emit(selected_equipped_module) #this is the command that will be sent to the unequip requested signal

func _on_available_modules_option_button_item_selected(index: int) -> void:
	selected_module = displayed_modules[index]


func _on_equipped_modules_option_button_item_selected(index: int) -> void:
	selected_equipped_module = displayed_equipped_modules[index]


func display_party(party: Array[ScraptureRuntime]) -> void: # Function to display the party option button and the scraptures in the party
	displayed_scraptures = party
	party_option_button.clear()

	if displayed_scraptures.is_empty():
		party_option_button.disabled = true
		return

	party_option_button.disabled = false

	for scrapture: ScraptureRuntime in displayed_scraptures:
		party_option_button.add_item(
			scrapture.definition.display_name
		)

func _on_party_option_button_item_selected(index: int) -> void:
	if index < 0 or index >= displayed_scraptures.size():
		return

	scrapture_selected.emit(displayed_scraptures[index])

func _ready() -> void:
	dim_background.position = Vector2.ZERO
	dim_background.size = get_viewport_rect().size
