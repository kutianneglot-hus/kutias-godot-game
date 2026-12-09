extends SceneTree

func _init() -> void:
	var res = load("res://demo/assets/models/player/Soldier.glb")
	var node = res.instantiate()
	root.add_child(node)
	node.rotation_degrees.y = 0.0
	
	var sk = node.find_child("Skeleton3D", true, false) as Skeleton3D
	var char_node = node.find_child("Character", true, false) as Node3D
	
	var r_arm = sk.find_bone("mixamorig_RightArm")
	var r_forearm = sk.find_bone("mixamorig_RightForeArm")
	var r_hand = sk.find_bone("mixamorig_RightHand")
	
	# Let's inspect the global pose with NO overrides during Idle
	var ap = node.find_child("AnimationPlayer", true, false) as AnimationPlayer
	ap.play("Idle")
	ap.advance(0.1)
	
	var default_h = char_node.transform * sk.get_bone_global_pose(r_hand).origin
	print("Natural Idle RHand pos: ", default_h)
	
	# Now let's test a very gentle rotation:
	# RightArm: raise up and forward:
	# In Mixamo: RightArm local +X is down, -X is up. Local +Z is forward.
	var q_arm = Quaternion.from_euler(Vector3(deg_to_rad(-40.0), deg_to_rad(-10.0), deg_to_rad(30.0)))
	var q_fore = Quaternion.from_euler(Vector3(deg_to_rad(65.0), deg_to_rad(0.0), deg_to_rad(0.0)))
	
	sk.set_bone_pose_rotation(r_arm, q_arm)
	sk.set_bone_pose_rotation(r_forearm, q_fore)
	
	# Advance and check
	var h_posed = char_node.transform * sk.get_bone_global_pose(r_hand).origin
	print("Posed RHand pos: ", h_posed)
	quit(0)
