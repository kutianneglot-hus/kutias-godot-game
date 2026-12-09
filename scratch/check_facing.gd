extends SceneTree

func _init() -> void:
	var res = load("res://demo/assets/models/player/Soldier.glb")
	var node = res.instantiate()
	root.add_child(node)
	var sk = node.find_child("Skeleton3D", true, false) as Skeleton3D
	
	# Mixamorig_Hips position:
	var hips = sk.find_bone("mixamorig_Hips")
	var head = sk.find_bone("mixamorig_Head")
	var nose_or_face = sk.get_bone_global_pose(head).origin * 0.01
	var hips_pos = sk.get_bone_global_pose(hips).origin * 0.01
	print("Hips pos: ", hips_pos)
	print("Head pos: ", nose_or_face)
	
	# In Character node:
	var char_node = node.find_child("Character", true, false) as Node3D
	print("Character rot degrees: ", char_node.rotation_degrees)
	print("Character scale: ", char_node.scale)
	
	# In world coordinates with node.rotation_degrees.y = 0 vs 180:
	var head_node = node.find_child("mixamorig_Head", true, false) as Node3D
	if head_node:
		print("mixamorig_Head node pos in Soldier local space: ", head_node.position)
	
	quit(0)
