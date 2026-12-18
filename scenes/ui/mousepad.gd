extends Control

@export var position_max := 40.0

@onready var mouse := %Mouse
@onready var x_label := %XLabel
@onready var y_label := %YLabel

var input := Vector2.ZERO
var label_update_timer : Timer


func _ready() -> void:
	label_update_timer = Timer.new()
	label_update_timer.wait_time = 0.1
	label_update_timer.one_shot = true
	add_child(label_update_timer)


func _input(event : InputEvent) -> void:
	if event is InputEventMouseMotion:
		input += event.relative


func _process(_delta : float) -> void:
	if input != Vector2.ZERO:
		mouse.position.x = clampf(input.x, -1.0, 1.0) * position_max
		mouse.position.y = clampf(input.y, -1.0, 1.0) * position_max
		if label_update_timer.time_left == 0:
			x_label.text = "%.1f" % roundf(clampf(input.x, -1.0, 1.0))
			y_label.text = "%.1f" % roundf(clampf(input.y, -1.0, 1.0))
			label_update_timer.start()
		input = Vector2.ZERO
