extends SceneTree

var frame = 0

func _init() -> void:
	change_scene_to_file("res://demo/Sky3DDemo.tscn")

func _process(delta: float) -> bool:
	frame += 1
	if frame == 4:
		var players = get_nodes_in_group("player")
		if players.size() > 0:
			var p = players[0]
			# Change soldier rotation to 0.0
			p._soldier_node.rotation_degrees.y = 0.0
			print("Player global pos: ", p.global_position)
			print("Soldier node rot degrees: ", p._soldier_node.rotation_degrees)
			print("Right Hand Attach global pos: ", p._right_hand_attach.global_position)
			print("Right Hand Attach relative to player: ", p._right_hand_attach.global_position - p.global_position)
			print("Gun Anchor global pos: ", p._gun_anchor.global_position)
			print("Gun Anchor relative to player: ", p._gun_anchor.global_position - p.global_position)
		quit(0)
		return true
	return false
