extends Control

signal enemy_behavior_state_changed(state_name : String)

@onready var master_volume_slider := %MasterVolumeSlider
@onready var music_volume_slider := %MusicVolumeSlider
@onready var sfx_volume_slider := %SFXVolumeSlider


func _ready() -> void:
	var master_bus_index = AudioServer.get_bus_index("Master")
	var music_bus_index = AudioServer.get_bus_index("Music")
	var sfx_bus_index = AudioServer.get_bus_index("Sound Effects")
	master_volume_slider.value = AudioServer.get_bus_volume_linear(master_bus_index)
	music_volume_slider.value = AudioServer.get_bus_volume_linear(music_bus_index)
	sfx_volume_slider.value = AudioServer.get_bus_volume_linear(sfx_bus_index)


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
