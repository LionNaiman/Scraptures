class_name DialogueBox
extends CanvasLayer
# Shows lines one by one, letter by letter. The interact key first completes a line, then goes on.

signal advanced

const LETTERS_PER_SECOND: float = 45.0
const NARRATOR_COLOR := Color(0.78, 0.82, 0.88)

var shown_letters: float = 0.0

@onready var panel: PanelContainer = $Panel
@onready var name_label: Label = $Panel/Content/NameLabel
@onready var text_label: Label = $Panel/Content/TextLabel
@onready var next_label: Label = $NextLabel


func _process(delta: float) -> void:
	if not visible:
		return
	shown_letters += LETTERS_PER_SECOND * delta
	text_label.visible_characters = int(shown_letters)
	next_label.visible = is_line_complete()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or event.is_echo():
		return
	var click := event is InputEventMouseButton and event.is_pressed()
	if not (click or event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")):
		return
	get_viewport().set_input_as_handled()
	if is_line_complete():
		advanced.emit()
	else:
		shown_letters = text_label.text.length()
		text_label.visible_characters = -1


func is_line_complete() -> bool:
	return shown_letters >= text_label.text.length()


# Returns when the player has read all lines.
func say(lines: Array) -> void:
	show()
	for line: Array in lines:
		var speaker: String = line[0]
		name_label.text = speaker
		name_label.visible = speaker != ""
		text_label.modulate = NARRATOR_COLOR if speaker == "" else Color.WHITE
		text_label.text = line[1]
		text_label.visible_characters = 0
		next_label.hide()
		shown_letters = 0.0
		await advanced
	hide()
