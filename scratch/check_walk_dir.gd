extends SceneTree

func _init() -> void:
	var res = load("res://demo/assets/models/player/Soldier.glb")
	var node = res.instantiate()
	root.add_child(node)
	var ap = node.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var sk = node.find_child("Skeleton3D", true, false) as Skeleton3D
	var char_node = node.find_child("Character", true, false) as Node3D
	
	var hips = sk.find_bone("mixamorig_Hips")
	ap.play("Walk")
	
	ap.seek(0.0, true)
	var h0 = char_node.transform * sk.get_bone_global_pose(hips).origin
	
	ap.seek(0.5, true)
	var h1 = char_node.transform * sk.get_bone_global_pose(hips).origin
	
	print("Hips at t=0.0: ", h0)
	print("Hips at t=0.5: ", h1)
	print("Displacement: ", h1 - h0)
	quit(0)
