extends Control

@onready var throttle_progress_bar := %ThrottleProgressBar
@onready var laser_overheat_progress_bar := %LaserOverheatProgressBar


func set_throttle(percentage_of_max_throttle : float) -> void:
	throttle_progress_bar.value = percentage_of_max_throttle


func set_laser_overheat(percentage_of_max_laser_overheat : float) -> void:
	laser_overheat_progress_bar.value = percentage_of_max_laser_overheat
