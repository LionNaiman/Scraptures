class_name LoadoutPanel
extends PanelContainer


@onready var name_label: Label = $Content/NameLabel
@onready var health_label: Label = $Content/HealthLabel
@onready var speed_label: Label = $Content/SpeedLabel
@onready var energy_label: Label = $Content/EnergyLabel
@onready var capacity_label: Label = $Content/CapacityLabel
@onready var weight_label: Label = $Content/WeightLabel
@onready var equipped_modules_label: Label = $Content/EquippedModulesLabel


func display_scrapture(scrapture: ScraptureRuntime) -> void:
	name_label.text = scrapture.definition.display_name

	health_label.text = (
		"Health: "
		+ str(scrapture.current_health)
		+ " / "
		+ str(scrapture.get_final_max_health())
	)

	speed_label.text = (
		"Speed: "
		+ str(scrapture.get_final_speed())
	)

	energy_label.text = "Max Energy: %d" % scrapture.get_max_energy()

	capacity_label.text = (
		"Capacity: "
		+ str(scrapture.get_used_capacity())
		+ " / "
		+ str(scrapture.definition.attachment_capacity)
	)

	weight_label.text = "Weight: %d / %d" % [scrapture.get_total_weight(), scrapture.definition.carry_limit]
	if scrapture.get_weight_penalty() > 0:
		weight_label.text += " (-%d Speed)" % scrapture.get_weight_penalty()

	equipped_modules_label.text = "Equipped Modules:"

	if scrapture.equipped_modules.is_empty():
		equipped_modules_label.text += "\nNone"
		return

	for module: ModuleDefinition in scrapture.equipped_modules:
		equipped_modules_label.text += "\n" + module.display_name
