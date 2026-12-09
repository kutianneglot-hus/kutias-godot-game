extends SceneTree

var frame = 0
var soldier = null
var sk = null
var r_attach = null
var l_attach = null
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
	# Test combinations of arm posing
	var poses = [
		# Pose 1: Right arm forward, elbow bent 90 deg inward
		{"r_arm": Vector3(-30, 20, 20), "r_fore": Vector3(0, 0, 75), "l_arm": Vector3(30, -20, -20), "l_fore": Vector3(0, 0, -75)},
		# Pose 2: Right arm raised forward (-Z), elbow bent towards chest
		{"r_arm": Vector3(-45, 15, 35), "r_fore": Vector3(0, 0, 85), "l_arm": Vector3(45, -15, -35), "l_fore": Vector3(0, 0, -85)},
		# Pose 3: Right arm slightly lower, tighter hold
		{"r_arm": Vector3(-20, 10, 45), "r_fore": Vector3(0, 0, 90), "l_arm": Vector3(20, -10, -45), "l_fore": Vector3(0, 0, -90)},
		# Pose 4: Right arm aiming forward
		{"r_arm": Vector3(-50, 0, 30), "r_fore": Vector3(0, 0, 70), "l_arm": Vector3(50, 0, -30), "l_fore": Vector3(0, 0, -70)}
	]
	
	if frame <= poses.size():
		var p = poses[frame - 1]
		sk.set_bone_pose_rotation(r_arm, Quaternion.from_euler(Vector3(deg_to_rad(p.r_arm.x), deg_to_rad(p.r_arm.y), deg_to_rad(p.r_arm.z))))
		sk.set_bone_pose_rotation(r_forearm, Quaternion.from_euler(Vector3(deg_to_rad(p.r_fore.x), deg_to_rad(p.r_fore.y), deg_to_rad(p.r_fore.z))))
		sk.set_bone_pose_rotation(l_arm, Quaternion.from_euler(Vector3(deg_to_rad(p.l_arm.x), deg_to_rad(p.l_arm.y), deg_to_rad(p.l_arm.z))))
		sk.set_bone_pose_rotation(l_forearm, Quaternion.from_euler(Vector3(deg_to_rad(p.l_fore.x), deg_to_rad(p.l_fore.y), deg_to_rad(p.l_fore.z))))
	elif frame > poses.size() + 1:
		quit(0)
		return true

	if frame >= 2 and frame <= poses.size() + 1:
		print("Pose ", frame - 1, ":")
		print("  RHand pos: ", r_attach.global_position, " forward: ", -r_attach.global_transform.basis.z)
		print("  LHand pos: ", l_attach.global_position, " forward: ", -l_attach.global_transform.basis.z)
	return false
