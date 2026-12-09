extends SceneTree

func _init() -> void:
	var res = load("res://demo/assets/models/player/Soldier.glb")
	var node = res.instantiate()
	root.add_child(node)
	var ap = node.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var sk = node.find_child("Skeleton3D", true, false) as Skeleton3D
	
	var r_hand = sk.find_bone("mixamorig_RightHand")
	
	for anim_name in ["Idle", "Walk", "Run"]:
		ap.play(anim_name)
		for t in [0.0, 0.25, 0.5, 0.75]:
			ap.seek(t, true)
			var g_pose = sk.get_bone_global_pose(r_hand)
			print(anim_name, " t=", t, " RHand pos=", g_pose.origin * 0.01, " rot=", g_pose.basis.get_euler())
	quit(0)
