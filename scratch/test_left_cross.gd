extends SceneTree

var frame = 0
var soldier = null
var sk: Skeleton3D = null
var r_attach: BoneAttachment3D = null
var l_attach: BoneAttachment3D = null
var r_arm = -1
var r_forearm = -1
var l_arm = -1
var l_forearm = -1

func _init() -> void:
	var res = load("res://demo/assets/models/player/Soldier.glb")
	soldier = res.instantiate()
	root.add_child(soldier)
	soldier.rotation_degrees.y = 0.0
	
	sk = soldier.find_child("Skeleton3D", true, false) as Skeleton3D
	r_arm = sk.find_bone("mixamorig_RightArm")
	r_forearm = sk.find_bone("mixamorig_RightForeArm")
	l_arm = sk.find_bone("mixamorig_LeftArm")
	l_forearm = sk.find_bone("mixamorig_LeftForeArm")
	
	r_attach = BoneAttachment3D.new()
	r_attach.bone_name = "mixamorig_RightHand"
	sk.add_child(r_attach)
	
	l_attach = BoneAttachment3D.new()
	l_attach.bone_name = "mixamorig_LeftHand"
	sk.add_child(l_attach)

func _process(delta: float) -> bool:
	frame += 1
	
	var left_poses = [
		# Try rotating l_arm and l_forearm
		{"l_arm": Vector3(-40, 20, 45), "l_fore": Vector3(0, -30, 95)},
		{"l_arm": Vector3(-50, 30, 40), "l_fore": Vector3(0, -45, 100)},
		{"l_arm": Vector3(-55, 45, 35), "l_fore": Vector3(10, -60, 110)},
		{"l_arm": Vector3(-45, 40, 30), "l_fore": Vector3(0, -50, 105)},
		{"l_arm": Vector3(-35, 50, 25), "l_fore": Vector3(-10, -70, 115)}
	]
	
	if frame <= left_poses.size():
		var p = left_poses[frame - 1]
		sk.set_bone_pose_rotation(r_arm, Quaternion.from_euler(Vector3(deg_to_rad(-25), deg_to_rad(15), deg_to_rad(45))))
		sk.set_bone_pose_rotation(r_forearm, Quaternion.from_euler(Vector3(0, deg_to_rad(10), deg_to_rad(85))))
		
		sk.set_bone_pose_rotation(l_arm, Quaternion.from_euler(Vector3(deg_to_rad(p.l_arm.x), deg_to_rad(p.l_arm.y), deg_to_rad(p.l_arm.z))))
		sk.set_bone_pose_rotation(l_forearm, Quaternion.from_euler(Vector3(deg_to_rad(p.l_fore.x), deg_to_rad(p.l_fore.y), deg_to_rad(p.l_fore.z))))
	elif frame > left_poses.size() + 1:
		quit(0)
		return true
		
	if frame >= 2 and frame <= left_poses.size() + 1:
		var p = left_poses[frame - 2]
		print("L Pose ", frame - 2, " (", p.l_arm, ", ", p.l_fore, "):")
		print("  L Hand Pos: ", l_attach.global_position)
		
	return false
