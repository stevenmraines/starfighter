extends Control

signal enemy_behavior_state_changed(state_name : String)
signal debug_overlay_toggled(toggled_on : bool)
signal inversion_toggled(x : bool, y : bool)
signal joypad_deadzones_changed(left : float, right : bool)

@onready var master_volume_slider := %MasterVolumeSlider
@onready var music_volume_slider := %MusicVolumeSlider
@onready var sfx_volume_slider := %SFXVolumeSlider
@onready var debug_overlay_button := %DebugOverlayButton
@onready var invert_x_button := %InvertXButton
@onready var invert_y_button := %InvertYButton
@onready var left_joypad_deadzone := %LeftJoypadDeadzone
@onready var right_joypad_deadzone := %RightJoypadDeadzone


func _ready() -> void:
	var master_bus_index = AudioServer.get_bus_index("Master")
	var music_bus_index = AudioServer.get_bus_index("Music")
	var sfx_bus_index = AudioServer.get_bus_index("Sound Effects")
	master_volume_slider.value = AudioServer.get_bus_volume_linear(master_bus_index)
	music_volume_slider.value = AudioServer.get_bus_volume_linear(music_bus_index)
	sfx_volume_slider.value = AudioServer.get_bus_volume_linear(sfx_bus_index)
	left_joypad_deadzone.set_deadzone(InputMap.action_get_deadzone("Throttle Up"))
	right_joypad_deadzone.set_deadzone(InputMap.action_get_deadzone("Pitch Up"))


func _on_master_volume_slider_value_changed(value):
	var bus_index = AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(value))


func _on_music_volume_slider_value_changed(value):
	var bus_index = AudioServer.get_bus_index("Music")
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(value))


func _on_sfx_volume_slider_value_changed(value):
	var bus_index = AudioServer.get_bus_index("Sound Effects")
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(value))


func _on_quit_button_button_up():
	get_tree().quit()


func _on_option_button_item_selected(index):
	var state_name = "Hostile" if index == 0 else "Idle"
	enemy_behavior_state_changed.emit(state_name)


func _on_check_button_toggled(toggled_on: bool) -> void:
	debug_overlay_toggled.emit(toggled_on)


func _on_inversion_button_toggled(_toggled_on: bool) -> void:
	inversion_toggled.emit(invert_x_button.button_pressed, invert_y_button.button_pressed)


func _on_left_joypad_deadzone_slider_value_changed(value):
	left_joypad_deadzone.set_deadzone(value)
	joypad_deadzones_changed.emit(left_joypad_deadzone.value, right_joypad_deadzone.value)


func _on_right_joypad_deadzone_slider_value_changed(value):
	right_joypad_deadzone.set_deadzone(value)
	joypad_deadzones_changed.emit(left_joypad_deadzone.value, right_joypad_deadzone.value)
