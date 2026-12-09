extends SceneTree

var frame = 0
var soldier = null
var sk = null
var r_attach = null
var gun_node = null

func _init() -> void:
	var res = load("res://demo/assets/models/player/Soldier.glb")
	soldier = res.instantiate()
	root.add_child(soldier)
	soldier.rotation_degrees.y = 0.0
	
	sk = soldier.find_child("Skeleton3D", true, false) as Skeleton3D
	
	r_attach = BoneAttachment3D.new()
	r_attach.name = "RightHandAttach"
	r_attach.bone_name = "mixamorig_RightHand"
	sk.add_child(r_attach)
	
	# Instantiate Carbine
	var carbine_res = load("res://demo/assets/models/weapons/carbine.glb")
	gun_node = carbine_res.instantiate()
	r_attach.add_child(gun_node)

func _process(delta: float) -> bool:
	frame += 1
	if frame == 1:
		print("Gun in attach scale: ", gun_node.global_transform.basis.get_scale())
		print("Gun in attach global pos: ", gun_node.global_position)
		print("Gun in attach global forward: ", -gun_node.global_transform.basis.z)
		quit(0)
		return true
	return false
