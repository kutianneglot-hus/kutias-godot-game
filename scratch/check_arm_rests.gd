extends SceneTree

func _init() -> void:
	var res = load("res://demo/assets/models/player/Soldier.glb")
	var node = res.instantiate()
	root.add_child(node)
	var sk = node.find_child("Skeleton3D", true, false) as Skeleton3D
	for b in ["mixamorig_RightShoulder", "mixamorig_RightArm", "mixamorig_RightForeArm", "mixamorig_RightHand", "mixamorig_LeftShoulder", "mixamorig_LeftArm", "mixamorig_LeftForeArm", "mixamorig_LeftHand"]:
		var idx = sk.find_bone(b)
		var rest = sk.get_bone_rest(idx)
		print(b, " (rest Euler): ", rest.basis.get_euler())
	quit(0)
