@tool
extends ActionLeaf
class_name ChaseTarget


func tick(actor: Node, _blackboard: Blackboard) -> int:
	if ! actor.target:
		return FAILURE
	
	actor.velocity = -actor.global_basis.z * actor.speed
	
	return SUCCESS
