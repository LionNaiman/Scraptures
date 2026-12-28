class_name LoadoutPanel
extends PanelContainer
# The paper tag with the Scrapture's values. While a module is looked at, it shows what would change.

const INK := Color(0.27, 0.17, 0.12)
const BETTER := Color(0.13, 0.42, 0.16)
const WORSE := Color(0.68, 0.14, 0.1)

@onready var name_label: Label = $Content/NameLabel
@onready var health_label: Label = $Content/HealthLabel
@onready var speed_label: Label = $Content/SpeedLabel
@onready var energy_label: Label = $Content/EnergyLabel
@onready var capacity_label: Label = $Content/CapacityLabel
@onready var weight_label: Label = $Content/WeightLabel
@onready var moves_label: Label = $Content/MovesLabel


# "after" is the same Scrapture with the change already made. Leave it out to show only today's values.
func display_scrapture(scrapture: ScraptureRuntime, after: ScraptureRuntime = null) -> void:
	if after == null:
		after = scrapture
	var definition := scrapture.definition
	name_label.text = definition.display_name
	_show_value(health_label, "Health: %d / %d" % [scrapture.current_health, scrapture.get_final_max_health()],
		scrapture.get_final_max_health(), after.get_final_max_health())
	_show_value(speed_label, "Speed: %d" % scrapture.get_final_speed(),
		scrapture.get_final_speed(), after.get_final_speed())
	_show_value(energy_label, "Max Energy: %d" % scrapture.get_max_energy(),
		scrapture.get_max_energy(), after.get_max_energy())
	# Capacity and weight are costs, so more of them is neither good nor bad.
	capacity_label.text = "Capacity: %s / %d" % [_get_change(scrapture.get_used_capacity(), after.get_used_capacity()), definition.attachment_capacity]
	weight_label.text = "Weight: %s / %d" % [_get_change(scrapture.get_total_weight(), after.get_total_weight()), definition.carry_limit]
	if after.get_weight_penalty() > 0:
		weight_label.text += " (-%d Speed)" % after.get_weight_penalty()
	for label: Label in [capacity_label, weight_label]:
		label.add_theme_color_override("font_color", INK)
	var moves: Array[String] = []
	for move: MoveDefinition in after.get_granted_moves():
		moves.append(move.display_name)
	moves_label.text = "Moves: " + (", ".join(moves) if not moves.is_empty() else "none added")
	moves_label.add_theme_color_override("font_color", INK if after.get_granted_moves().size() == scrapture.get_granted_moves().size() \
		else BETTER if after.get_granted_moves().size() > scrapture.get_granted_moves().size() else WORSE)


func _get_change(now: int, later: int) -> String:
	return str(now) if now == later else "%d > %d" % [now, later]


func _show_value(label: Label, text: String, now: int, later: int) -> void:
	label.text = text if now == later else "%s > %d" % [text, later]
	var color := INK
	if now != later:
		color = BETTER if later > now else WORSE
	label.add_theme_color_override("font_color", color)
