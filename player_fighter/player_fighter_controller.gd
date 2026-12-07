extends Node3D

signal throttle_changed(percentage_of_max_throttle : float)

@export var max_throttle := 1000.0
@export var throttle_increment := 10.0
@export var throttle_speed : Curve

@export_range(0.1, 10.0, 0.1) var mouse_sensitivity := 1.0
@export var invert_x := true
@export var invert_y := true

@onready var cam_look_target := $CamLookTarget

var mouse_movement := Vector2.ZERO
var throttle := 0.0


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_released("Close Game"):
		get_tree().quit()
	
	if event is InputEventMouseMotion:
		mouse_movement = event.relative
		
		if ! invert_x:
			mouse_movement.x = -mouse_movement.x
		
		if ! invert_y:
			mouse_movement.y = -mouse_movement.y
		
		cam_look_target.rotate_x(mouse_movement.y * mouse_sensitivity)
		cam_look_target.rotate_y(mouse_movement.x * mouse_sensitivity)


func _process(delta: float) -> void:
	var new_throttle = throttle
	
	if Input.is_action_pressed("Throttle Up"):
		new_throttle += delta * throttle_increment * throttle_speed.sample(new_throttle / max_throttle)
	
	if Input.is_action_pressed("Throttle Down"):
		new_throttle -= delta * throttle_increment * throttle_speed.sample(new_throttle / max_throttle)
	
	new_throttle = clampf(new_throttle, 0, max_throttle)
	
	if throttle != new_throttle:
		throttle_changed.emit((new_throttle / max_throttle) * 100)
	
	throttle = new_throttle
