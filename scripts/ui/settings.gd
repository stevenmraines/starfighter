extends Control

#signal enemy_behavior_state_changed(state_name : String)
signal debug_overlay_toggled(toggled_on : bool)
signal inversion_toggled(x : bool, y : bool)
signal joypad_deadzones_changed(left : float, right : bool)
signal music_changed(title : String)
signal settings_close_requested

@export var songs : Dictionary[String, AudioStream]

@onready var music_option_button := %MusicOptionButton
@onready var master_volume_slider := %MasterVolumeSlider
@onready var music_volume_slider := %MusicVolumeSlider
@onready var sfx_volume_slider := %SFXVolumeSlider
@onready var enemy_state_button := %EnemyStateButton
@onready var debug_overlay_button := %DebugOverlayButton
@onready var invert_x_button := %InvertXButton
@onready var invert_y_button := %InvertYButton
@onready var left_joypad_deadzone := %LeftJoypadDeadzone
@onready var right_joypad_deadzone := %RightJoypadDeadzone


func _ready() -> void:
	var i = 0
	var selected_track_index = -1
	
	# keys is alphabetical, so we need to figure out the index of the Hoth battle theme
	for title in songs.keys():
		music_option_button.add_item(title)
		if title.contains("Hoth"):
			selected_track_index = i
		i += 1
	
	music_option_button.select(selected_track_index)
	
	var master_bus_index = AudioServer.get_bus_index("Master")
	var music_bus_index = AudioServer.get_bus_index("Music")
	var sfx_bus_index = AudioServer.get_bus_index("Sound Effects")
	master_volume_slider.value = AudioServer.get_bus_volume_linear(master_bus_index)
	music_volume_slider.value = AudioServer.get_bus_volume_linear(music_bus_index)
	sfx_volume_slider.value = AudioServer.get_bus_volume_linear(sfx_bus_index)
	left_joypad_deadzone.set_deadzone(InputMap.action_get_deadzone("Throttle Up"))
	right_joypad_deadzone.set_deadzone(InputMap.action_get_deadzone("Pitch Up"))
	
	#enemy_state_button.add_item(GlobalEnums.BehaviorStateText[GlobalEnums.BehaviorState.IDLE])
	#enemy_state_button.add_item(GlobalEnums.BehaviorStateText[GlobalEnums.BehaviorState.CHASE])
	#enemy_state_button.add_item(GlobalEnums.BehaviorStateText[GlobalEnums.BehaviorState.EVADE])
	#enemy_state_button.selected = 1


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_released("Settings Menu"):
		settings_close_requested.emit()
		get_viewport().set_input_as_handled()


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


func _on_option_button_item_selected(_index):
	pass
	# FIXME Clean up old enemy state stuff
	#var state_name = GlobalEnums.BehaviorStateText.IDLE
	#if index == GlobalEnums.BehaviorState.CHASE:
		#state_name = GlobalEnums.BehaviorStateText.CHASE
	#elif index == GlobalEnums.BehaviorState.EVADE:
		#state_name = GlobalEnums.BehaviorStateText.EVADE
	#enemy_behavior_state_changed.emit(state_name)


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


func _on_music_option_button_item_selected(index):
	music_changed.emit(music_option_button.get_item_text(index))
