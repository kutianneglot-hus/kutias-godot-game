extends SceneTree

func _init() -> void:
	var res = load("res://demo/assets/models/player/Soldier.glb")
	var node = res.instantiate()
	root.add_child(node)
	var sk = node.find_child("Skeleton3D", true, false) as Skeleton3D
	
	var r_foot = sk.find_bone("mixamorig_RightFoot")
	var r_toe = sk.find_bone("mixamorig_RightToeBase")
	
	var foot_pos = sk.get_bone_global_pose(r_foot).origin * 0.01
	var toe_pos = sk.get_bone_global_pose(r_toe).origin * 0.01
	print("Right Foot pos in Skeleton space: ", foot_pos)
	print("Right Toe pos in Skeleton space: ", toe_pos)
	print("Toe minus foot (facing): ", (toe_pos - foot_pos))
	
	# Now let's transform to Soldier node space (via Character transform: rot=(-90,0,0), scale=0.01)
	var char_node = node.find_child("Character", true, false) as Node3D
	var foot_world = char_node.transform * (sk.get_bone_global_pose(r_foot).origin)
	var toe_world = char_node.transform * (sk.get_bone_global_pose(r_toe).origin)
	print("Right Foot in Soldier space: ", foot_world)
	print("Right Toe in Soldier space: ", toe_world)
	print("Toe minus foot in Soldier space: ", (toe_world - foot_world))
	quit(0)
