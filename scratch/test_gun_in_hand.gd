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
			# Test setting gun anchor to right hand attach
			p._gun_anchor.global_position = p._right_hand_attach.global_position
			var hand_pos = p._right_hand_attach.global_position
			var gun_pos = p._gun_anchor.global_position
			print("Right Hand Attach pos: ", hand_pos)
			print("Gun Anchor pos: ", gun_pos)
			print("Distance between hand and gun: ", hand_pos.distance_to(gun_pos))
		quit(0)
		return true
	return false
