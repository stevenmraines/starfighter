extends Node3D

@onready var player_fighter := $Cockpit
@onready var ui := $UI/Main


func _ready() -> void:
	player_fighter.connect("throttle_changed", _update_ui_throttle)


func _update_ui_throttle(percentage_of_max_throttle : float) -> void:
	ui.set_throttle(percentage_of_max_throttle)
