extends SceneTree
func _init() -> void:
	var s = load("res://demo/assets/models/player/Soldier.glb").instantiate()
	root.add_child(s)
	var sk := s.find_child("Skeleton3D", true, false) as Skeleton3D
	for i in sk.get_bone_count():
		var bn := sk.get_bone_name(i)
		if "Hand" in bn or "Thumb" in bn or "Index" in bn or "Middle" in bn or "Ring" in bn or "Pinky" in bn:
			print(i, ": ", bn, " rest_rot=", sk.get_bone_rest(i).basis.get_euler())
	quit(0)
