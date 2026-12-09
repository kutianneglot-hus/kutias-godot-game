extends SceneTree
var _f := 0
func _init() -> void:
	change_scene_to_file("res://demo/Sky3DDemo.tscn")
func _process(d: float) -> bool:
	_f += 1
	if _f == 5:
		quit(0)
		return true
	return false
