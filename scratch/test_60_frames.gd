extends SceneTree

var frame = 0

func _init() -> void:
	change_scene_to_file("res://demo/Sky3DDemo.tscn")

func _process(delta: float) -> bool:
	frame += 1
	if frame % 20 == 0:
		var zombies = get_nodes_in_group("zombies")
		print("Frame ", frame, ": Active zombies = ", zombies.size())
	if frame >= 80:
		var zombies = get_nodes_in_group("zombies")
		print("Final Active zombies count = ", zombies.size())
		quit(0)
		return true
	return false
