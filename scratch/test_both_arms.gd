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
	
	# Mixamo bones symmetry:
	# RightArm rest: pointing +X
	# LeftArm rest: pointing -X
	# For LeftArm, rotating in Z bends arm down/up.
	# Let's test left arm rotations to bring left hand forward and to the center:
	var left_tests = [
		{"l_arm": Vector3(-40, -25, -25), "l_fore": Vector3(0, 0, -70)},
		{"l_arm": Vector3(-45, -35, -15), "l_fore": Vector3(0, 20, -75)},
		{"l_arm": Vector3(-30, -30, -30), "l_fore": Vector3(10, 10, -85)},
		{"l_arm": Vector3(-50, -40, -10), "l_fore": Vector3(0, 30, -80)},
		{"l_arm": Vector3(-20, -10, 45), "l_fore": Vector3(0, 0, 90)}, # same as right
	]
	
	if frame <= left_tests.size():
		var p = left_tests[frame - 1]
		# Fixed right arm at good pose
		sk.set_bone_pose_rotation(r_arm, Quaternion.from_euler(Vector3(deg_to_rad(-25), deg_to_rad(15), deg_to_rad(45))))
		sk.set_bone_pose_rotation(r_forearm, Quaternion.from_euler(Vector3(0, deg_to_rad(10), deg_to_rad(85))))
		
		sk.set_bone_pose_rotation(l_arm, Quaternion.from_euler(Vector3(deg_to_rad(p.l_arm.x), deg_to_rad(p.l_arm.y), deg_to_rad(p.l_arm.z))))
		sk.set_bone_pose_rotation(l_forearm, Quaternion.from_euler(Vector3(deg_to_rad(p.l_fore.x), deg_to_rad(p.l_fore.y), deg_to_rad(p.l_fore.z))))
	elif frame > left_tests.size() + 1:
		quit(0)
		return true
		
	if frame >= 2 and frame <= left_tests.size() + 1:
		var p = left_tests[frame - 2]
		print("Test ", frame - 2, ":")
		print("  R Hand Pos: ", r_attach.global_position)
		print("  L Hand Pos: ", l_attach.global_position)
		
	return false
