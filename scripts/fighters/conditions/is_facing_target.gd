@tool
extends ConditionLeaf
class_name IsFacingTarget

@export var target_reticle_threshold := 0.98


func tick(actor: Node, _blackboard: Blackboard) -> int:
	if ! actor.target:
		return FAILURE
	
	var to_target = (actor.target.global_position - actor.global_position).normalized()
	return SUCCESS if -actor.global_basis.z.dot(to_target) \
		>= target_reticle_threshold else FAILURE
