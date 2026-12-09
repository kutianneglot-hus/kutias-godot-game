extends SceneTree

var frame = 0

func _init() -> void:
	change_scene_to_file("res://demo/Sky3DDemo.tscn")

func _process(delta: float) -> bool:
	frame += 1
	if frame == 3:
		var players = get_nodes_in_group("player")
		if players.size() > 0:
			var p = players[0]
			var attach = p._right_hand_attach
			var gun = p._gun_anchor
			print("Player pos: ", p.global_position)
			print("Right Hand Attach global pos: ", attach.global_position)
			print("Gun Anchor global pos: ", gun.global_position)
			print("Gun Anchor rotation degrees: ", gun.rotation_degrees)
			print("Gun Anchor child count: ", gun.get_child_count())
			for c in gun.get_children():
				print("  Child: ", c.name, " (", c.get_class(), ") pos=", c.position, " rot=", c.rotation_degrees, " scale=", c.scale)
		quit(0)
		return true
	return false

