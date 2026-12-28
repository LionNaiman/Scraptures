class_name PauseMenu
extends CanvasLayer
# Keeps running while the game is paused, so its buttons and Esc still work.

signal restart_requested
signal quit_requested

var previous_focus: Control

@onready var resume_button: Button = $Center/Content/ResumeButton
@onready var restart_button: Button = $Center/Content/RestartButton
@onready var fullscreen_button: Button = $Center/Content/FullscreenButton
@onready var quit_button: Button = $Center/Content/QuitButton


func _ready() -> void:
	resume_button.pressed.connect(close)
	restart_button.pressed.connect(_on_restart_pressed)
	fullscreen_button.pressed.connect(_on_fullscreen_pressed)
	quit_button.pressed.connect(quit_requested.emit)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func open() -> void:
	previous_focus = get_viewport().gui_get_focus_owner()
	get_tree().paused = true
	show()
	UiMotion.appear($Center/Content, $Background)
	resume_button.grab_focus()


func close() -> void:
	hide()
	get_tree().paused = false
	if is_instance_valid(previous_focus) and previous_focus.is_visible_in_tree():
		previous_focus.grab_focus()


func _on_restart_pressed() -> void:
	close()
	restart_requested.emit()


func _on_fullscreen_pressed() -> void:
	var windowed := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if windowed else DisplayServer.WINDOW_MODE_WINDOWED
	)
