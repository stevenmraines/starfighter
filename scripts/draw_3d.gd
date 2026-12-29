extends Node

var last_mesh_instance : MeshInstance3D


func point(pos : Vector3, rad := 1.0, color := Color.WHITE, ttl := 1.0, \
		parent : Node3D = null) -> void:
	if ! get_tree().debug_collisions_hint:
		return
	
	var mi = MeshInstance3D.new()
	last_mesh_instance = mi
	var mesh = SphereMesh.new()
	mesh.radius = rad
	mesh.height = rad * 2
	mi.mesh = mesh
	
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.set_surface_override_material(0, mat)
	
	if ! parent:
		parent = get_tree().current_scene
	
	parent.add_child(mi)
	mi.global_position = pos
	
	if ttl == -1:
		return
	
	if ttl == 0:
		await get_tree().process_frame
		mi.queue_free()
	
	await get_tree().create_timer(ttl).timeout
	mi.queue_free()


func line(a : Vector3, b : Vector3, rad := 0.2, color := Color.WHITE, \
		ttl := 1.0, parent : Node3D = null):
	if ! get_tree().debug_collisions_hint:
		return
	
	var a_to_b = b - a
	var mi = MeshInstance3D.new()
	last_mesh_instance = mi
	var mesh = CylinderMesh.new()
	mesh.top_radius = rad
	mesh.bottom_radius = rad
	mesh.height = a_to_b.length()
	mesh.rings = 0
	mesh.radial_segments = 8
	mi.mesh = mesh
	
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.set_surface_override_material(0, mat)
	
	if ! parent:
		parent = get_tree().current_scene
	
	parent.add_child(mi)
	
	# CylinderMesh points long-ways along the Y axis,
	# so we want to rotate it so that it points forwards
	var rot := Quaternion(Vector3.UP, a_to_b.normalized())
	mi.global_transform = Transform3D(Basis(rot), lerp(a, b, 0.5))
	
	if ttl == -1:
		return
	
	if ttl == 0:
		await get_tree().process_frame
		mi.queue_free()
	
	await get_tree().create_timer(ttl).timeout
	mi.queue_free()
