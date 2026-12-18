extends Control

@export var position_max := 25.0
@export_enum("Left", "Right") var stick_name := "Left"

@onready var stick_area := %StickArea
@onready var x_label := %XLabel
@onready var y_label := %YLabel

var label_update_timer : Timer

func _ready() -> void:
	label_update_timer = Timer.new()
	label_update_timer.wait_time = 0.1
	label_update_timer.one_shot = true
	add_child(label_update_timer)


func _process(_delta: float) -> void:
	var left_input = Input.get_vector("Roll Port", "Roll Starboard", "Throttle Up", "Throttle Down")
	var right_input = Input.get_vector("Yaw Port", "Yaw Starboard", "Pitch Down", "Pitch Up")
	var input = left_input if stick_name == "Left" else right_input
	stick_area.position.x = input.x * position_max
	stick_area.position.y = input.y * position_max
	if label_update_timer.time_left == 0:
		x_label.text = "%.1f" % roundf(input.x)
		y_label.text = "%.1f" % roundf(input.y)
		label_update_timer.start()
