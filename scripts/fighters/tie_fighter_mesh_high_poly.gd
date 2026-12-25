extends EnemyFighterMesh

@onready var cockpit_hull := $Sketchfab_model/root/GLTF_SceneRootNode/Cockpit_0/Object_4
@onready var wings := $Sketchfab_model/root/GLTF_SceneRootNode/Wings_1/Object_6
@onready var struts := $Sketchfab_model/root/GLTF_SceneRootNode/Struts_XYZ_2/Object_8
@onready var struts_2 := $Sketchfab_model/root/GLTF_SceneRootNode/Struts_X_3/Object_10
@onready var cockpit_window := $Sketchfab_model/root/GLTF_SceneRootNode/CockpitWindow_4/Object_12
@onready var cockpit_lid := $Sketchfab_model/root/GLTF_SceneRootNode/CockpitLid_5/Object_14
@onready var wings_greeble := $Sketchfab_model/root/GLTF_SceneRootNode/WingsGreeble_6/Object_16


func get_mesh_instances() -> Array[MeshInstance3D]:
	return [
		cockpit_hull,
		wings,
		struts,
		struts_2,
		cockpit_window,
		cockpit_lid,
		wings_greeble,
	]


func get_cockpit_meshes() -> Array[MeshInstance3D]:
	return [
		cockpit_hull,
		cockpit_lid,
		cockpit_window,
	]
