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
	
	for r_arm_x in [-25.0, -45.0, -65.0]:
		var q_r_arm := Quaternion.from_euler(Vector3(deg_to_rad(r_arm_x), 0.0, deg_to_rad(30.0)))
		var q_r_fore := Quaternion.from_euler(Vector3(deg_to_rad(75.0), deg_to_rad(15.0), 0.0))
		sk.set_bone_pose_rotation(r_arm, q_r_arm)
		sk.set_bone_pose_rotation(r_forearm, q_r_fore)
		sk.force_update_bone_child_transform(r_shoulder)
		
		var h_pos = char_node.transform * sk.get_bone_global_pose(r_hand).origin
		print("r_arm_x=", r_arm_x, " -> RHand pos: ", h_pos)
	
	quit(0)
