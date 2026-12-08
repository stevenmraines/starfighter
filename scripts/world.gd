extends Node3D

@onready var player_fighter := $Cockpit
@onready var laser_bolts_container := $LaserBoltsContainer
@onready var ui := $UI/Main


func _ready() -> void:
	player_fighter.connect("throttle_changed", _update_ui_throttle)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_released("Free Mouse"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _update_ui_throttle(percentage_of_max_throttle : float) -> void:
	ui.set_throttle(percentage_of_max_throttle)


func _on_cockpit_laser_fired(laser_bolt: LaserBolt, origin: Node3D, target: Node3D) -> void:
	laser_bolts_container.add_child(laser_bolt)
	laser_bolt.global_position = origin.global_position
	laser_bolt.fire(target)


func _on_cockpit_laser_overheat_changed(percentage_of_max_laser_overheat: float) -> void:
	ui.set_laser_overheat(percentage_of_max_laser_overheat)
