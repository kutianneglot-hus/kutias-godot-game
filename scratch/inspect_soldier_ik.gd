extends SceneTree

func _init() -> void:
	var res = load("res://demo/assets/models/player/Soldier.glb")
	var soldier = res.instantiate()
	root.add_child(soldier)
	var sk := soldier.find_child("Skeleton3D", true, false) as Skeleton3D
	print("Skeleton child parent transform: ", sk.get_parent().transform)
	print("Skeleton transform: ", sk.transform)
	var bone_names := [
		"mixamorig_Hips", "mixamorig_Spine", "mixamorig_Spine1", "mixamorig_Spine2", "mixamorig_Neck", "mixamorig_Head",
		"mixamorig_RightShoulder", "mixamorig_RightArm", "mixamorig_RightForeArm", "mixamorig_RightHand",
		"mixamorig_LeftShoulder", "mixamorig_LeftArm", "mixamorig_LeftForeArm", "mixamorig_LeftHand"
	]
	print("\n--- REST POSES (inside Soldier local space) ---")
	for bn in bone_names:
		var idx := sk.find_bone(bn)
		var rp := sk.get_bone_global_rest(idx)
		var lrp := sk.get_bone_rest(idx)
		var g_pos: Vector3 = sk.get_parent().transform * sk.transform * rp.origin
		var g_basis: Basis = (sk.get_parent().transform.basis * sk.transform.basis * rp.basis).orthonormalized()
		print("%s (idx=%d, parent=%d): g_pos=%s | rest_local_rot=%s | g_axes: X=%s Y=%s Z=%s" % [
			bn, idx, sk.get_bone_parent(idx), g_pos, lrp.basis.get_euler(), g_basis.x, g_basis.y, g_basis.z
		])
	quit(0)
