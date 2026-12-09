extends SceneTree

func _init() -> void:
	var res = load("res://demo/assets/models/player/Soldier.glb")
	var node = res.instantiate()
	root.add_child(node)
	node.rotation_degrees.y = 0.0
	
	var sk = node.find_child("Skeleton3D", true, false) as Skeleton3D
	var char_node = node.find_child("Character", true, false) as Node3D
	
	var r_shoulder = sk.find_bone("mixamorig_RightShoulder")
	var r_arm = sk.find_bone("mixamorig_RightArm")
	var r_forearm = sk.find_bone("mixamorig_RightForeArm")
	var r_hand = sk.find_bone("mixamorig_RightHand")
	
	var l_shoulder = sk.find_bone("mixamorig_LeftShoulder")
	var l_arm = sk.find_bone("mixamorig_LeftArm")
	var l_forearm = sk.find_bone("mixamorig_LeftForeArm")
	var l_hand = sk.find_bone("mixamorig_LeftHand")
	
	# Let's inspect the local position of RightShoulder and LeftShoulder in Soldier space
	var r_sh_pos = char_node.transform * sk.get_bone_global_pose(r_shoulder).origin
	var l_sh_pos = char_node.transform * sk.get_bone_global_pose(l_shoulder).origin
	print("Right shoulder in soldier space: ", r_sh_pos)
	print("Left shoulder in soldier space: ", l_sh_pos)
	
	# Desired right hand position (weapon grip):
	# Gun anchor is at: (0.26, 1.22, -0.28)
	print("Target right hand (grip): (0.26, 1.22, -0.28)")
	print("Target left hand (fore-grip): (0.16, 1.20, -0.55)")
	
	quit(0)
