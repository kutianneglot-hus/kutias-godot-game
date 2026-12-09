extends SceneTree

func _init() -> void:
	print("Testing track removal from animations...")
	var soldier_res = load("res://demo/assets/models/player/Soldier.glb")
	var soldier = soldier_res.instantiate()
	root.add_child(soldier)
	var sk = soldier.find_child("Skeleton3D", true, false) as Skeleton3D
	var ap = soldier.find_child("AnimationPlayer", true, false) as AnimationPlayer
	
	var r_arm = sk.find_bone("mixamorig_RightArm")
	
	for anim_name in ap.get_animation_list():
		var anim = ap.get_animation(anim_name).duplicate()
		# Remove arm tracks in reverse order so indices don't shift
		for t in range(anim.get_track_count() - 1, -1, -1):
			var path = str(anim.track_get_path(t))
			if "Arm" in path or "Hand" in path or "Shoulder" in path or "Spine1" in path:
				anim.remove_track(t)
		# Replace with duplicated stripped animation
		var anim_lib = ap.get_animation_library("")
		anim_lib.add_animation(anim_name, anim)
	
	var test_q = Quaternion.from_euler(Vector3(1.0, 0.5, 0.2))
	sk.set_bone_pose_rotation(r_arm, test_q)
	
	ap.play("Walk")
	ap.advance(0.1)
	print("Bone rot during Walk after strip: ", sk.get_bone_pose_rotation(r_arm))
	ap.advance(0.5)
	print("Bone rot during Walk after 0.5s: ", sk.get_bone_pose_rotation(r_arm))
	
	if sk.get_bone_pose_rotation(r_arm) == test_q:
		print("SUCCESS: Upper body posing is preserved perfectly during walking & running!")
	else:
		print("FAILURE: Bone was still overwritten: ", sk.get_bone_pose_rotation(r_arm))
	
	quit(0)

