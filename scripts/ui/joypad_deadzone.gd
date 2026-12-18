extends Control

@onready var deadzone := %Deadzone

# TODO Allow separate x and y deadzones
var value := 0.1


func set_deadzone(dz : float) -> void:
	value = dz
	deadzone.size = Vector2(dz * 100, dz * 100)
	deadzone.position = Vector2(size.x / 2 - deadzone.size.x / 2, size.y / 2 - deadzone.size.y / 2)
	deadzone.pivot_offset = Vector2(deadzone.size.x / 2, deadzone.size.y / 2)
