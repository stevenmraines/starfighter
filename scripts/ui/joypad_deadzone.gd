extends Control

@onready var deadzone := %Deadzone


func set_deadzone(dz : float) -> void:
	deadzone.size = Vector2(dz * 100, dz * 100)
	deadzone.position = Vector2(size.x / 2 - deadzone.size.x / 2, size.y / 2 - deadzone.size.y / 2)
	deadzone.pivot_offset = Vector2(deadzone.size.x / 2, deadzone.size.y / 2)
