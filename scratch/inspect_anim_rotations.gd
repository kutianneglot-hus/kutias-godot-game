extends SceneTree

func _init() -> void:
	var res = load("res://demo/assets/models/player/Soldier.glb")
	var node = res.instantiate()
	var ap = node.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var sk = node.find_child("Skeleton3D", true, false) as Skeleton3D
	
	for anim_name in ["Idle", "Walk", "Run"]:
		var anim = ap.get_animation(anim_name)
		print("\n--- Animation: ", anim_name, " ---")
		for t in range(anim.get_track_count()):
			var path = str(anim.track_get_path(t))
			if "Arm" in path or "Hand" in path:
				var key_count = anim.track_get_key_count(t)
				if key_count > 0:
					var val0 = anim.track_get_key_value(t, 0)
					print("  Track ", path, " keys: ", key_count, " val0: ", val0)
	quit(0)
