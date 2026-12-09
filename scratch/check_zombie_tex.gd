extends SceneTree

func _init() -> void:
	var tex = load("res://demo/assets/models/zombie/zombie_MAT_baseColor.jpeg") as Texture2D
	if tex:
		print("Zombie texture loaded! Size: ", tex.get_size(), " format: ", tex.get_format())
	else:
		print("Failed to load zombie texture!")
	quit(0)
