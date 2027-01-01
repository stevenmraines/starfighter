@tool
extends ConditionLeaf
class_name HasHealth


func tick(actor: Node, _blackboard: Blackboard) -> int:
	return SUCCESS if actor.health > 0 else FAILURE
