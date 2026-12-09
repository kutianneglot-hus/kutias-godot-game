extends SceneTree

func _init() -> void:
	print("Checking AnimationPlayer vs set_bone_pose_rotation...")
	var soldier_res = load("res://demo/assets/models/player/Soldier.glb")
	var soldier = soldier_res.instantiate()
	root.add_child(soldier)
	
	var sk = soldier.find_child("Skeleton3D", true, false) as Skeleton3D
	var ap = soldier.find_child("AnimationPlayer", true, false) as AnimationPlayer
	
	var r_arm = sk.find_bone("mixamorig_RightArm")
	var test_q = Quaternion.from_euler(Vector3(1.0, 0.5, 0.2))
	
	ap.play("Walk")
	# Force process animation player for 0.1s
	ap.advance(0.1)
	print("Bone rot during Walk BEFORE override: ", sk.get_bone_pose_rotation(r_arm))
	
	sk.set_bone_pose_rotation(r_arm, test_q)
	print("Bone rot AFTER set_bone_pose_rotation: ", sk.get_bone_pose_rotation(r_arm))
	
	# Now advance animation player another frame
	ap.advance(0.1)
	print("Bone rot AFTER ap.advance(0.1): ", sk.get_bone_pose_rotation(r_arm))
	
	quit(0)

