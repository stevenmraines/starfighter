@tool
extends ActionLeaf
class_name FaceTarget

#@export var tween_duration := 0.5


func tick(actor: Node, _blackboard: Blackboard) -> int:
	if ! actor.target:
		return FAILURE
	
	#actor.tween_look_at_3d(actor, destination, tween_duration)
	actor.look_at(actor.target.global_position, actor.global_basis.y)
	
	return SUCCESS
