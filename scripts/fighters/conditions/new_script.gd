@tool
extends ConditionLeaf
class_name HasTarget


func tick(actor: Node, _blackboard: Blackboard) -> int:
	return SUCCESS if actor.target else FAILURE
