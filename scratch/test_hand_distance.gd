extends SceneTree

var frame = 0

func _init() -> void:
	var soldier_res = load("res://demo/assets/models/player/Soldier.glb")
	var soldier = soldier_res.instantiate()
	root.add_child(soldier)
	var sk = soldier.find_child("Skeleton3D", true, false) as Skeleton3D
	var ap = soldier.find_child("AnimationPlayer", true, false) as AnimationPlayer
	
	# Strip tracks
	for anim_name in ap.get_animation_list():
		var anim = ap.get_animation(anim_name).duplicate()
		for t in range(anim.get_track_count() - 1, -1, -1):
			var path := str(anim.track_get_path(t))
			if "Arm" in path or "Hand" in path or "Shoulder" in path or "Spine1" in path:
				anim.remove_track(t)
		var anim_lib = ap.get_animation_library("")
		anim_lib.add_animation(anim_name, anim)
		anim.loop_mode = Animation.LOOP_LINEAR
	
	var r_arm = sk.find_bone("mixamorig_RightArm")
	var r_forearm = sk.find_bone("mixamorig_RightForeArm")
	var r_hand = sk.find_bone("mixamorig_RightHand")
	var l_arm = sk.find_bone("mixamorig_LeftArm")
	var l_forearm = sk.find_bone("mixamorig_LeftForeArm")
	var l_hand = sk.find_bone("mixamorig_LeftHand")
	
	# Right arm held forward at chest/shoulder level holding weapon
	var r_arm_rot := Quaternion.from_euler(Vector3(deg_to_rad(-35.0), deg_to_rad(-45.0), deg_to_rad(30.0)))
	var r_forearm_rot := Quaternion.from_euler(Vector3(0.0, deg_to_rad(-85.0), 0.0))
	var l_arm_rot := Quaternion.from_euler(Vector3(deg_to_rad(40.0), deg_to_rad(45.0), deg_to_rad(-30.0)))
	var l_forearm_rot := Quaternion.from_euler(Vector3(0.0, deg_to_rad(85.0), 0.0))
	
	sk.set_bone_pose_rotation(r_arm, r_arm_rot)
	sk.set_bone_pose_rotation(r_forearm, r_forearm_rot)
	sk.set_bone_pose_rotation(l_arm, l_arm_rot)
	sk.set_bone_pose_rotation(l_forearm, l_forearm_rot)
	
	ap.play("Walk")
	ap.advance(0.1)
	
	# In world space of soldier:
	var r_attach = BoneAttachment3D.new()
	r_attach.bone_name = "mixamorig_RightHand"
	sk.add_child(r_attach)
	
	var l_attach = BoneAttachment3D.new()
	l_attach.bone_name = "mixamorig_LeftHand"
	sk.add_child(l_attach)
	
	ap.advance(0.1)
	print("Right Hand global position: ", r_attach.global_position)
	print("Left Hand global position: ", l_attach.global_position)
	print("Distance between hands: ", r_attach.global_position.distance_to(l_attach.global_position))
	quit(0)

