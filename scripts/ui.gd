extends Control

@onready var throttle_progress_bar := %ThrottleProgressBar


func set_throttle(percentage_of_max_throttle : float) -> void:
	throttle_progress_bar.value = percentage_of_max_throttle
