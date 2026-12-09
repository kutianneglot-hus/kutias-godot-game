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
	
	print("--- Bone Hierarchy ---")
	print("RightShoulder parent: ", sk.get_bone_parent(r_shoulder))
	print("RightArm parent: ", sk.get_bone_parent(r_arm))
	print("RightForeArm parent: ", sk.get_bone_parent(r_forearm))
	print("RightHand parent: ", sk.get_bone_parent(r_hand))
	
	# Let's inspect the rest transform of RightShoulder and RightArm
	print("RightShoulder rest: ", sk.get_bone_rest(r_shoulder))
	print("RightArm rest: ", sk.get_bone_rest(r_arm))
	print("RightForeArm rest: ", sk.get_bone_rest(r_forearm))
	print("RightHand rest: ", sk.get_bone_rest(r_hand))
	
	quit(0)
