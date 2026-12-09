extends SceneTree

func _init() -> void:
	var soldier_res = load("res://demo/assets/models/player/Soldier.glb")
	var soldier = soldier_res.instantiate()
	root.add_child(soldier)
	var sk = soldier.find_child("Skeleton3D", true, false) as Skeleton3D
	for b_name in ["mixamorig_Hips", "mixamorig_Spine", "mixamorig_Head", "mixamorig_RightHand", "mixamorig_LeftHand"]:
		var idx = sk.find_bone(b_name)
		var rest = sk.get_bone_rest(idx)
		var g_rest = sk.get_bone_global_rest(idx)
		print(b_name, " global rest origin: ", g_rest.origin * 0.01)
	quit(0)

