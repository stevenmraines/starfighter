@tool
extends ConditionLeaf
class_name IsWithinTargetFlyByDist


func tick(actor: Node, _blackboard: Blackboard) -> int:
	if ! actor.target:
		return FAILURE
	
	var dist_to_target = (actor.target.global_position \
		- actor.global_position).length()
	
	return SUCCESS if dist_to_target <= actor.target_begin_fly_by_dist \
		else FAILURE
