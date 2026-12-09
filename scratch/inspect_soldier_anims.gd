extends SceneTree

func _init() -> void:
	var res = load("res://demo/assets/models/player/Soldier.glb")
	var node = res.instantiate()
	var ap = node.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap:
		print("Animations in Soldier.glb:")
		for anim_name in ap.get_animation_list():
			var anim = ap.get_animation(anim_name)
			print(" - ", anim_name, " (length: ", anim.length, "s, loop: ", anim.loop_mode, ", tracks: ", anim.get_track_count(), ")")
	quit(0)
