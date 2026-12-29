extends Node3D

@export var space_level_scene : PackedScene
@export var nar_shaddaa_level_scene : PackedScene

@onready var level_selection_ui := $CanvasLayer/LevelSelection

var chosen_level_scene : PackedScene
var level : Node3D
var space_level_button : TextureButton
var nar_shaddaa_level_button : TextureButton
var chosen_ship_type := "X-Wing"


func _ready() -> void:
	space_level_button = level_selection_ui.get_node("%SpaceButton")
	nar_shaddaa_level_button = level_selection_ui.get_node("%NarShaddaaButton")
	space_level_button.button_up.connect(_on_space_level_button_button_up)
	nar_shaddaa_level_button.button_up.connect(_on_nar_shaddaa_level_button_button_up)


func _on_space_level_button_button_up() -> void:
	_start_level(space_level_scene)


func _on_nar_shaddaa_level_button_button_up() -> void:
	_start_level(nar_shaddaa_level_scene)


func _start_level(scene : PackedScene) -> void:
	chosen_level_scene = scene
	level = chosen_level_scene.instantiate()
	level.restart_button_up.connect(_on_level_restart_button_up)
	level.return_button_up.connect(_on_level_return_button_up)
	var ship_type_button = level_selection_ui.get_node("%ShipTypeButton")
	chosen_ship_type = ship_type_button.get_item_text(ship_type_button.selected)
	var model = GlobalEnums.ShipModelText.find_key(chosen_ship_type)
	var player_ship_wrapper = level.get_node("Entities/Player")
	player_ship_wrapper.chosen_model = model
	level_selection_ui.visible = false
	add_child(level)


func _on_level_restart_button_up() -> void:
	_restart_level()


func _restart_level() -> void:
	# TODO Look into get_tree().reload_current_scene()
	level.queue_free()
	var new_level = chosen_level_scene.instantiate()
	new_level.restart_button_up.connect(_on_level_restart_button_up)
	new_level.return_button_up.connect(_on_level_return_button_up)
	var model = GlobalEnums.ShipModelText.find_key(chosen_ship_type)
	var player_ship_wrapper = new_level.get_node("Entities/Player")
	player_ship_wrapper.chosen_model = model
	add_child(new_level)
	level = new_level


func _on_level_return_button_up() -> void:
	level.queue_free()
	level = null
	chosen_level_scene = null
	level_selection_ui.visible = true
