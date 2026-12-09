extends SceneTree

func _init() -> void:
	print("Checking hand coordinates in tactical pose...")
	var soldier_res = load("res://demo/assets/models/player/Soldier.glb")
	var soldier = soldier_res.instantiate()
	root.add_child(soldier)
	var sk = soldier.find_child("Skeleton3D", true, false) as Skeleton3D
	
	var r_arm = sk.find_bone("mixamorig_RightArm")
	var r_forearm = sk.find_bone("mixamorig_RightForeArm")
	var r_hand = sk.find_bone("mixamorig_RightHand")
	var l_arm = sk.find_bone("mixamorig_LeftArm")
	var l_forearm = sk.find_bone("mixamorig_LeftForeArm")
	var l_hand = sk.find_bone("mixamorig_LeftHand")
	
	# Current angles in player_survivor.gd:
	# Right arm forward and bent up:
	var r_arm_rot := Quaternion.from_euler(Vector3(deg_to_rad(-35.0), deg_to_rad(-45.0), deg_to_rad(30.0)))
	var r_forearm_rot := Quaternion.from_euler(Vector3(0.0, deg_to_rad(-85.0), 0.0))
	var l_arm_rot := Quaternion.from_euler(Vector3(deg_to_rad(40.0), deg_to_rad(45.0), deg_to_rad(-30.0)))
	var l_forearm_rot := Quaternion.from_euler(Vector3(0.0, deg_to_rad(85.0), 0.0))
	
	sk.set_bone_pose_rotation(r_arm, r_arm_rot)
	sk.set_bone_pose_rotation(r_forearm, r_forearm_rot)
	sk.set_bone_pose_rotation(l_arm, l_arm_rot)
	sk.set_bone_pose_rotation(l_forearm, l_forearm_rot)
	
	# Skeleton scale is 0.01 in Soldier.glb
	var r_pos = sk.get_bone_global_pose(r_hand).origin * 0.01
	var l_pos = sk.get_bone_global_pose(l_hand).origin * 0.01
	print("Right Hand global pos in soldier space: ", r_pos)
	print("Left Hand global pos in soldier space: ", l_pos)
	
	quit(0)

