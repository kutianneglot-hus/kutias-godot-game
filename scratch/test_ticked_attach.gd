extends SceneTree

var frame = 0
var node = null
var sk = null
var r_attach = null
var l_attach = null
var r_arm = -1
var r_forearm = -1
var l_arm = -1
var l_forearm = -1

func _init() -> void:
	var res = load("res://demo/assets/models/player/Soldier.glb")
	node = res.instantiate()
	root.add_child(node)
	node.rotation_degrees.y = 0.0
	
	sk = node.find_child("Skeleton3D", true, false) as Skeleton3D
	r_attach = BoneAttachment3D.new()
	r_attach.bone_name = "mixamorig_RightHand"
	sk.add_child(r_attach)
	
	l_attach = BoneAttachment3D.new()
	l_attach.bone_name = "mixamorig_LeftHand"
	sk.add_child(l_attach)
	
	r_arm = sk.find_bone("mixamorig_RightArm")
	r_forearm = sk.find_bone("mixamorig_RightForeArm")
	l_arm = sk.find_bone("mixamorig_LeftArm")
	l_forearm = sk.find_bone("mixamorig_LeftForeArm")

func _process(delta: float) -> bool:
	frame += 1
	if frame == 1:
		print("Frame 1 default RightHand attach pos: ", r_attach.global_position)
		print("Frame 1 default LeftHand attach pos: ", l_attach.global_position)
		
		# Test:
		# Let's test arm rotations that bring right hand to (0.22, 1.25, -0.28)
		# and left hand to (0.12, 1.22, -0.42)
	elif frame == 2:
		# Try rotation A
		var q_r_arm := Quaternion.from_euler(Vector3(deg_to_rad(-45.0), deg_to_rad(35.0), deg_to_rad(25.0)))
		var q_r_fore := Quaternion.from_euler(Vector3(deg_to_rad(80.0), 0.0, 0.0))
		sk.set_bone_pose_rotation(r_arm, q_r_arm)
		sk.set_bone_pose_rotation(r_forearm, q_r_fore)
		
		var q_l_arm := Quaternion.from_euler(Vector3(deg_to_rad(-45.0), deg_to_rad(-35.0), deg_to_rad(-25.0)))
		var q_l_fore := Quaternion.from_euler(Vector3(deg_to_rad(-80.0), 0.0, 0.0))
		sk.set_bone_pose_rotation(l_arm, q_l_arm)
		sk.set_bone_pose_rotation(l_forearm, q_l_fore)
	elif frame == 3:
		print("Frame 3 Posed RightHand attach pos: ", r_attach.global_position)
		print("Frame 3 Posed LeftHand attach pos: ", l_attach.global_position)
		quit(0)
		return true
	return false
