extends Node3D
class_name PlayerShipWrapper

signal direction_changed(direction_vector : Vector2)
signal throttle_changed(percentage_of_max_throttle : float)
signal laser_overheat_changed(percentage_of_max_laser_overheat : float)
signal laser_fired(laser_bolt : LaserBolt, origin : Node3D, default_target : Vector3, firer : Node3D)
signal targeting_button_pressed
signal targeting_button_released
signal target_cleared
signal damage_taken(health : float, damage : float)

@export var chosen_model := GlobalEnums.ShipModel.X_WING
@export var x_wing_scene : PackedScene
@export var tie_fighter_scene : PackedScene
@export var virago_scene : PackedScene

var player_ship : PlayerShipController


func _ready() -> void:
	_initialize_player_ship()
	_connect_signals()


func _initialize_player_ship() -> void:
	var chosen_ship_scene = x_wing_scene
	if chosen_model == GlobalEnums.ShipModel.TIE_FIGHTER:
		chosen_ship_scene = tie_fighter_scene
	if chosen_model == GlobalEnums.ShipModel.VIRAGO:
		chosen_ship_scene = virago_scene
	player_ship = chosen_ship_scene.instantiate()
	add_child(player_ship)


func _connect_signals() -> void:
	player_ship.direction_changed.connect(func (d): direction_changed.emit(d))
	player_ship.throttle_changed.connect(func (p): throttle_changed.emit(p))
	player_ship.laser_overheat_changed.connect(func (p): laser_overheat_changed.emit(p))
	player_ship.laser_fired.connect(func (l,o,t,f): laser_fired.emit(l,o,t,f))
	# FIXME Put this back I guess
	#player_ship.targeting_button_pressed.connect(func (): targeting_button_pressed.emit())
	player_ship.targeting_button_released.connect(func (): targeting_button_released.emit())
	player_ship.target_cleared.connect(func (): target_cleared.emit())
	player_ship.damage_taken.connect(func (h,d): damage_taken.emit(h,d))
