@tool
extends ActionLeaf
class_name FireLasers

@export var fire_rate_per_sec := 7
@export var burst_fire_shot_count := 2
## How long of a delay in seconds between bursts of shots
@export var burst_fire_delay_sec := 0.3

var time_since_last_shot := 0.0
var time_since_last_burst := 0.0
var burst_shots_fired := 0


func tick(actor: Node, _blackboard: Blackboard) -> int:
	# If a burst has been completed
	if burst_shots_fired == burst_fire_shot_count:
		time_since_last_burst += get_physics_process_delta_time()
		
		if time_since_last_burst < burst_fire_delay_sec:
			return FAILURE
		else:
			burst_shots_fired = 0
			time_since_last_burst = 0.0
	
	var single_shot_wait_time = 1.0 / fire_rate_per_sec
	time_since_last_shot += get_physics_process_delta_time()
	
	if time_since_last_shot < single_shot_wait_time:
		return FAILURE
	
	_fire_laser(actor)
	
	time_since_last_shot = 0
	burst_shots_fired += 1
	
	return SUCCESS


func _fire_laser(actor : Node) -> void:
	if actor.laser_bolts.size() == 0:
		actor.spawn_in_laser_bolts()
	
	var laser_bolt = actor.laser_bolts.pop_back() as LaserBolt
	actor.current_laser_index += 1
	
	if actor.current_laser_index >= actor.laser_indices.size():
		actor.current_laser_index = 0
	
	actor.laser_fired.emit( \
		laser_bolt, \
		actor.laser_indices[actor.current_laser_index], \
		actor.target.global_position if actor.target \
			else actor.laser_default_target.global_position, \
		actor \
	)
	
	actor.laser_bolt_sfx_player.play()
	
	if actor.laser_bolts.size() == 0:
		actor.spawn_in_laser_bolts()
