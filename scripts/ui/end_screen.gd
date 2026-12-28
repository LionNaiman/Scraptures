class_name EndScreen
extends CanvasLayer

signal restart_requested
signal quit_requested

@onready var title_label: Label = $Center/Content/TitleLabel
@onready var summary_label: Label = $Center/Content/SummaryLabel
@onready var play_again_button: Button = $Center/Content/PlayAgainButton
@onready var quit_button: Button = $Center/Content/QuitButton


func _ready() -> void:
	play_again_button.pressed.connect(restart_requested.emit)
	quit_button.pressed.connect(quit_requested.emit)


func show_result(party: Array[ScraptureRuntime], battles_won: int) -> void:
	var names: Array[String] = []
	for member: ScraptureRuntime in party:
		names.append(member.definition.display_name)
	summary_label.text = "Battles won: %d\nYour party: %s" % [battles_won, ", ".join(names)]
	show()
	UiMotion.appear($Center/Content, $Background)
	play_again_button.grab_focus()
