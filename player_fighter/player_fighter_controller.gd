extends Node3D

@onready var cam_look_target := $CamLookTarget

var input := Vector2.ZERO


func _ready() -> void:
	pass


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		input = event.relative


func _process(delta: float) -> void:
	if Input.is_action_just_released("Close Game"):
		get_tree().quit()
