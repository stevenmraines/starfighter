@abstract class_name EnemyFighterMesh
extends Node3D


func _ready() -> void:
	_make_materials_unique()


func _make_materials_unique() -> void:
	# Make materials unique so that targeted
	# shader only gets applied to the targeted enemy
	for mesh in get_mesh_instances():
		for i in mesh.mesh.get_surface_count():
			var unique_mat = mesh.get_active_material(i).duplicate()
			mesh.set_surface_override_material(i, unique_mat)


@abstract func get_mesh_instances() -> Array[MeshInstance3D]


func apply_material(mat : Material) -> void:
	for mi in get_mesh_instances():
		mi.get_active_material(0).next_pass = mat


func clear_material() -> void:
	for mi in get_mesh_instances():
		mi.get_active_material(0).next_pass = null
