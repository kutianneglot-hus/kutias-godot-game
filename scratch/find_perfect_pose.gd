extends SceneTree

var frame = 0
var soldier = null
var sk: Skeleton3D = null
var r_attach: BoneAttachment3D = null
var l_attach: BoneAttachment3D = null
var r_arm = -1
var r_forearm = -1
var r_hand = -1
var l_arm = -1
var l_forearm = -1
var l_hand = -1

func _init() -> void:
	var res = load("res://demo/assets/models/player/Soldier.glb")
	soldier = res.instantiate()
	root.add_child(soldier)
	soldier.rotation_degrees.y = 0.0
	
	sk = soldier.find_child("Skeleton3D", true, false) as Skeleton3D
	r_arm = sk.find_bone("mixamorig_RightArm")
	r_forearm = sk.find_bone("mixamorig_RightForeArm")
	r_hand = sk.find_bone("mixamorig_RightHand")
	l_arm = sk.find_bone("mixamorig_LeftArm")
	l_forearm = sk.find_bone("mixamorig_LeftForeArm")
	l_hand = sk.find_bone("mixamorig_LeftHand")
	
	r_attach = BoneAttachment3D.new()
	r_attach.bone_name = "mixamorig_RightHand"
	sk.add_child(r_attach)
	
	l_attach = BoneAttachment3D.new()
	l_attach.bone_name = "mixamorig_LeftHand"
	sk.add_child(l_attach)

func _process(delta: float) -> bool:
	frame += 1
	
	# In Mixamo skeleton rest pose:
	# Arms extend out horizontally along X axis (T-pose).
	# For right arm:
	# Local axes in Mixamo T-pose:
	# Pitch (forward/back) / Yaw / Roll
	# Let's test rotating RightArm down from T-pose to side (-60 to -70 deg Z), and forward (-Z direction in world)
	var test_poses = [
		{
			"desc": "Tactical Stance A (Right Arm lowered and bent forward, Left Arm support)",
			"r_arm": Vector3(deg_to_rad(-15), deg_to_rad(15), deg_to_rad(-55)),
			"r_fore": Vector3(deg_to_rad(0), deg_to_rad(45), deg_to_rad(65)),
			"l_arm": Vector3(deg_to_rad(15), deg_to_rad(-15), deg_to_rad(55)),
			"l_fore": Vector3(deg_to_rad(0), deg_to_rad(-45), deg_to_rad(-65))
		},
		{
			"desc": "Tactical Stance B (Right Hand in front of chest)",
			"r_arm": Vector3(deg_to_rad(-30), deg_to_rad(20), deg_to_rad(-45)),
			"r_fore": Vector3(deg_to_rad(10), deg_to_rad(50), deg_to_rad(75)),
			"l_arm": Vector3(deg_to_rad(30), deg_to_rad(-20), deg_to_rad(45)),
			"l_fore": Vector3(deg_to_rad(-10), deg_to_rad(-50), deg_to_rad(-75))
		},
		{
			"desc": "Tactical Stance C (Natural rifle stance)",
			"r_arm": Vector3(deg_to_rad(-25), deg_to_rad(10), deg_to_rad(-50)),
			"r_fore": Vector3(deg_to_rad(15), deg_to_rad(40), deg_to_rad(70)),
			"l_arm": Vector3(deg_to_rad(35), deg_to_rad(10), deg_to_rad(40)),
			"l_fore": Vector3(deg_to_rad(-20), deg_to_rad(-60), deg_to_rad(-80))
		}
	]
	
	if frame <= test_poses.size():
		var p = test_poses[frame - 1]
		sk.set_bone_pose_rotation(r_arm, Quaternion.from_euler(p.r_arm))
		sk.set_bone_pose_rotation(r_forearm, Quaternion.from_euler(p.r_fore))
		sk.set_bone_pose_rotation(l_arm, Quaternion.from_euler(p.l_arm))
		sk.set_bone_pose_rotation(l_forearm, Quaternion.from_euler(p.l_fore))
	elif frame > test_poses.size() + 1:
		quit(0)
		return true
		
	if frame >= 2 and frame <= test_poses.size() + 1:
		var p = test_poses[frame - 2]
		print("--- " + p.desc + " ---")
		print("  R Hand Pos: ", r_attach.global_position)
		print("  L Hand Pos: ", l_attach.global_position)
		
	return false
