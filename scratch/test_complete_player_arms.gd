extends SceneTree

var frame = 0
var player = null

func _init() -> void:
	change_scene_to_file("res://demo/Sky3DDemo.tscn")

func _process(delta: float) -> bool:
	frame += 1
	if frame == 4:
		var players = get_nodes_in_group("player")
		if players.size() > 0:
			player = players[0]
			var hand_pos = player._right_hand_attach.global_position
			var gun_pos = player._gun_anchor.global_position
			var dist = hand_pos.distance_to(gun_pos)
			print("CURRENT STATE: Hand pos: ", hand_pos, " Gun pos: ", gun_pos, " Dist: ", dist)
		quit(0)
		return true
	return false
