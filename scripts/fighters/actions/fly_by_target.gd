@tool
extends ActionLeaf
class_name FlyByTarget


func tick(actor: Node, _blackboard: Blackboard) -> int:
	if ! actor.target:
		return FAILURE
	
	var dist_to_target = (actor.target.global_position \
		- actor.global_position).length()
	
	if dist_to_target > actor.target_begin_fly_by_dist:
		return SUCCESS
	
	actor.velocity = -actor.global_basis.z * actor.speed
	
	return RUNNING
