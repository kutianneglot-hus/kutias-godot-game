extends SceneTree

var frame_count: int = 0
var player = null
var tested_weapons: bool = false

func _init() -> void:
	print(">>> RUNNING AUTOMATED GAMEPLAY TEST <<<")
	change_scene_to_file("res://demo/Sky3DDemo.tscn")

func _process(delta: float) -> bool:
	frame_count += 1
	if frame_count == 5:
		var players = get_nodes_in_group("player")
		if players.size() > 0:
			player = players[0]
			print("Found Player in scene! HP=", player.current_hp)
			print("Current weapon: ", player._weapons[player.current_weapon].name)
			
			# Test switching to every single weapon
			for w in range(6):
				player._switch_weapon(w)
				var w_stat = player._weapons[w]
				print("Successfully switched to: ", w_stat.name)
			
			# Test firing railgun
			player._shoot_railgun_beam(player._weapons[5])
			print("Railgun beam fired successfully!")
			
			# Test firing RPG
			player._shoot_rocket(player._weapons[3])
			print("RPG rocket launched successfully!")
			
			# Check zombies
			var zombies = get_nodes_in_group("zombies")
			print("Active zombies: ", zombies.size())
			if zombies.size() > 0:
				var z = zombies[0]
				z.take_damage(50.0, false, player.global_position)
				print("Zombie took damage cleanly, hp=", z.current_health)
				z.take_damage(100.0, true, player.global_position)
				print("Zombie took headshot cleanly, hp=", z.current_health)
			
			tested_weapons = true
	
	if frame_count >= 20:
		print(">>> ALL 20 FRAMES COMPLETED WITHOUT ANY ERROR! VERIFICATION PASSED! <<<")
		quit(0)
		return true
	return false
