extends SceneTree

func _init() -> void:
	print("Checking animation tracks in Soldier.glb...")
	var soldier_res = load("res://demo/assets/models/player/Soldier.glb")
	var soldier = soldier_res.instantiate()
	root.add_child(soldier)
	var ap = soldier.find_child("AnimationPlayer", true, false) as AnimationPlayer
	
	for anim_name in ap.get_animation_list():
		var anim = ap.get_animation(anim_name)
		print("Animation: ", anim_name, " tracks: ", anim.get_track_count())
		var arm_tracks = []
		for t in range(anim.get_track_count()):
			var path = str(anim.track_get_path(t))
			if "Arm" in path or "Hand" in path or "Shoulder" in path:
				arm_tracks.append(path)
		print("  Found ", arm_tracks.size(), " arm tracks.")
	
	quit(0)

