extends SceneTree

var frame = 0
var node = null
var sk = null
var r_attach = null
var r_arm = -1
var r_forearm = -1

func _init() -> void:
	var res = load("res://demo/assets/models/player/Soldier.glb")
	node = res.instantiate()
	root.add_child(node)
	node.rotation_degrees.y = 0.0
	
	sk = node.find_child("Skeleton3D", true, false) as Skeleton3D
	r_attach = BoneAttachment3D.new()
	r_attach.bone_name = "mixamorig_RightHand"
	sk.add_child(r_attach)
	
	r_arm = sk.find_bone("mixamorig_RightArm")
	r_forearm = sk.find_bone("mixamorig_RightForeArm")

func _process(delta: float) -> bool:
	frame += 1
	var arm_q = Quaternion.from_euler(Vector3(deg_to_rad(-45.0), deg_to_rad(30.0), deg_to_rad(20.0)))
	sk.set_bone_pose_rotation(r_arm, arm_q)
	
	if frame == 1:
		sk.set_bone_pose_rotation(r_forearm, Quaternion.from_euler(Vector3(deg_to_rad(80.0), 0, 0)))
	elif frame == 2:
		sk.set_bone_pose_rotation(r_forearm, Quaternion.from_euler(Vector3(0, deg_to_rad(80.0), 0)))
	elif frame == 3:
		sk.set_bone_pose_rotation(r_forearm, Quaternion.from_euler(Vector3(0, 0, deg_to_rad(80.0))))
	elif frame > 4:
		quit(0)
		return true
		
	if frame >= 2:
		var mode = ["X=80", "Y=80", "Z=80"][frame - 2]
		print("Forearm axis ", mode, " -> RHand pos: ", r_attach.global_position)
	return false
