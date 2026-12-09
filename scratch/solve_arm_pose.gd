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
	
	var target := Vector3(0.24, 1.25, -0.28)
	var best_dist := 999.0
	var best_x := 0.0
	var best_y := 0.0
	var best_z := 0.0
	var best_elbow := 0.0
	
	# Test rotations in local bone space
	for rx in range(-70, -10, 15):
		for rz in range(10, 70, 15):
			for elbow in range(40, 100, 15):
				var q_arm := Quaternion.from_euler(Vector3(deg_to_rad(rx), 0.0, deg_to_rad(rz)))
				var q_fore := Quaternion.from_euler(Vector3(deg_to_rad(elbow), 0.0, 0.0))
				sk.set_bone_pose_rotation(r_arm, q_arm)
				sk.set_bone_pose_rotation(r_forearm, q_fore)
				
				# Compute global transform of hand manually from bone chain
				var t_shoulder = sk.get_bone_global_rest(r_shoulder)
				var t_arm = t_shoulder * Transform3D(Basis(q_arm), sk.get_bone_rest(r_arm).origin)
				var t_fore = t_arm * Transform3D(Basis(q_fore), sk.get_bone_rest(r_forearm).origin)
				var t_hand = t_fore * Transform3D(Basis(), sk.get_bone_rest(r_hand).origin)
				
				var world_hand = char_node.transform * t_hand.origin
				var d = world_hand.distance_to(target)
				if d < best_dist:
					best_dist = d
					best_x = rx
					best_z = rz
					best_elbow = elbow
	
	print("Best Right Hand pose:")
	print("  Arm rx=", best_x, " rz=", best_z, " elbow=", best_elbow, " dist=", best_dist)
	
	# Compute position for best
	var q_arm := Quaternion.from_euler(Vector3(deg_to_rad(best_x), 0.0, deg_to_rad(best_z)))
	var q_fore := Quaternion.from_euler(Vector3(deg_to_rad(best_elbow), 0.0, 0.0))
	var t_shoulder = sk.get_bone_global_rest(r_shoulder)
	var t_arm = t_shoulder * Transform3D(Basis(q_arm), sk.get_bone_rest(r_arm).origin)
	var t_fore = t_arm * Transform3D(Basis(q_fore), sk.get_bone_rest(r_forearm).origin)
	var t_hand = t_fore * Transform3D(Basis(), sk.get_bone_rest(r_hand).origin)
	print("  Resulting hand pos: ", char_node.transform * t_hand.origin)
	quit(0)
