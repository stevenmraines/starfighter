extends Node
# TODO A class like this may be nice for the player pitch, yaw, roll, and throttle tween stuff
class_name PCamNoiseManager

@export var player : PlayerShipController
@export var pcam : PhantomCamera3D
@export_category("Stop")
@export var stop_dur := 0.3
@export var stop_ease := Tween.EASE_IN_OUT
@export var stop_trans := Tween.TRANS_LINEAR
@export_category("Idle")
@export var idle_dur := 0.5
@export var idle_noise_amp := 2.0
@export var idle_noise_freq := 0.2
@export var idle_ease := Tween.EASE_OUT
@export var idle_trans := Tween.TRANS_LINEAR
@export_category("Boost")
@export var boost_dur := 0.2
@export var boost_noise_amp := 10.0
@export var boost_noise_freq := 2.0
@export var boost_ease := Tween.EASE_IN
@export var boost_trans := Tween.TRANS_EXPO
@export_category("Hit")
## The max damage that needs to be sustained before 100% of the noise is applied
@export var hit_max_dmg := 30.0
@export var hit_dur := 0.1
@export var hit_noise_amp := 30.0
@export var hit_noise_freq := 4.0
@export var hit_ease := Tween.EASE_OUT
@export var hit_trans := Tween.TRANS_LINEAR
@export_category("Kill")
## Destroying enemies at a greater distance from the player than this will not
## result in any noise being applied.
@export var kill_noise_dist := 30.0
@export var kill_dur := 0.1
@export var kill_noise_amp := 30.0
@export var kill_noise_freq := 4.0
@export var kill_ease := Tween.EASE_OUT
@export var kill_trans := Tween.TRANS_LINEAR

var amp_tween : Tween
var freq_tween : Tween


func _kill_and_recreate_active_tweens() -> void:
	if _is_tweening(amp_tween):
		_kill_tween(amp_tween)
	
	if _is_tweening(freq_tween):
		_kill_tween(freq_tween)
	
	amp_tween = create_tween()
	freq_tween = create_tween()


func _is_tweening(t : Tween) -> bool:
	return t and t.is_valid()


func _kill_tween(t : Tween) -> void:
	t.kill()
	t = null


func _stop() -> void:
	_kill_and_recreate_active_tweens()
	
	amp_tween.tween_property(pcam.noise, "amplitude", 0, stop_dur) \
		.set_ease(stop_ease) \
		.set_trans(stop_trans)
	
	freq_tween.tween_property(pcam.noise, "frequency", 0, stop_dur) \
		.set_ease(stop_ease) \
		.set_trans(stop_trans)


func _idle() -> void:
	_kill_and_recreate_active_tweens()
	
	amp_tween.tween_property(pcam.noise, "amplitude", idle_noise_amp, idle_dur) \
		.set_ease(idle_ease) \
		.set_trans(idle_trans)
	
	freq_tween.tween_property(pcam.noise, "frequency", idle_noise_freq, idle_dur) \
		.set_ease(idle_ease) \
		.set_trans(idle_trans)


func _boost() -> void:
	_kill_and_recreate_active_tweens()
	
	amp_tween.tween_property(pcam.noise, "amplitude", boost_noise_amp, boost_dur) \
		.set_ease(boost_ease) \
		.set_trans(boost_trans)
	
	freq_tween.tween_property(pcam.noise, "frequency", boost_noise_freq, boost_dur) \
		.set_ease(boost_ease) \
		.set_trans(boost_trans)


func change_speed(throttle : float, is_boosted := false) -> void:
	if throttle == 0:
		_stop()
	elif is_boosted:
		_boost()
	else:
		_idle()


func hit(damage : float) -> void:
	_kill_and_recreate_active_tweens()
	
	var percent_of_dmg = damage / hit_max_dmg
	var amplitude = percent_of_dmg * hit_noise_amp
	var frequency = percent_of_dmg * hit_noise_freq
	
	amp_tween.tween_property(pcam.noise, "amplitude", amplitude, hit_dur) \
		.set_ease(hit_ease) \
		.set_trans(hit_trans)
	
	freq_tween.tween_property(pcam.noise, "frequency", frequency, hit_dur) \
		.set_ease(hit_ease) \
		.set_trans(hit_trans)
	
	await amp_tween.finished
	pcam.noise.amplitude = 0
	pcam.noise.frequency = 0


func kill(enemy : Node3D) -> void:
	_kill_and_recreate_active_tweens()
	
	var dist_to_enemy = (enemy.global_position - player.global_position).length()
	var percent_of_dist = dist_to_enemy / kill_noise_dist
	var amplitude = kill_noise_amp * (1 - percent_of_dist)
	
	amp_tween.tween_property(pcam.noise, "amplitude", amplitude, kill_dur) \
		.set_ease(kill_ease) \
		.set_trans(kill_trans)
	
	freq_tween.tween_property(pcam.noise, "frequency", kill_noise_freq, kill_dur) \
		.set_ease(kill_ease) \
		.set_trans(kill_trans)
	
	await amp_tween.finished
	pcam.noise.amplitude = 0
	pcam.noise.frequency = 0
