extends SceneTree

func _init() -> void:
	var res = load("res://demo/assets/models/player/Soldier.glb")
	var node = res.instantiate()
	var ap = node.find_child("AnimationPlayer", true, false) as AnimationPlayer
	
	var idle = ap.get_animation("Idle")
	for b in ["mixamorig_RightArm", "mixamorig_RightForeArm", "mixamorig_RightHand", "mixamorig_LeftArm", "mixamorig_LeftForeArm", "mixamorig_LeftHand"]:
		for t in range(idle.get_track_count()):
			var p = str(idle.track_get_path(t))
			if (p.ends_with(":" + b) or p.ends_with("/" + b)) and idle.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				var q: Quaternion = idle.track_get_key_value(t, 0)
				print(b, " ROT_KEY_0: ", q, " euler_deg: ", q.get_euler() * (180.0 / PI))
	quit(0)
