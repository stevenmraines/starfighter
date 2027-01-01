@tool
extends ActionLeaf
class_name FaceTargetFlyByDest


func tick(actor: Node, _blackboard: Blackboard) -> int:
	if ! actor.target_fly_by_dest:
		return FAILURE
	
	actor.look_at(actor.target_fly_by_dest, actor.global_basis.y)
	
	return SUCCESS
