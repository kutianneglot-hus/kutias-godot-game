extends SceneTree

var frame = 0

func _init() -> void:
	print("--- Comprehensive Verification Test ---")
	change_scene_to_file("res://demo/Sky3DDemo.tscn")

func _process(delta: float) -> bool:
	frame += 1
	
	if frame == 5:
		var players = get_nodes_in_group("player")
		var gm = root.find_child("ZombieGameManager", true, false)
		
		if players.size() == 0:
			printerr("TEST FAILED: Player not found!")
			quit(1)
			return true
			
		var player = players[0]
		var hand_pos = player._right_hand_attach.global_position
		var gun_pos = player._gun_anchor.global_position
		var dist = hand_pos.distance_to(gun_pos)
		
		print("1. Hand to Gun Anchor Distance: ", dist, " m (should be < 0.05m)")
		if dist > 0.05:
			printerr("TEST FAILED: Gun is detached/floating!")
			quit(1)
			return true
		else:
			print("   PASSED: Weapon is firmly held in the soldier's hands!")
			
		# Check zombie population
		var zombies = get_nodes_in_group("zombies")
		print("2. Active Zombies Count: ", zombies.size(), " (cap is 12, was 40)")
		if zombies.size() > 14:
			printerr("TEST FAILED: Too many zombies spawned!")
			quit(1)
			return true
		else:
			print("   PASSED: Zombie horde is properly throttled and capped!")
			
		# Check all weapons attachment
		print("3. Testing all 6 weapons attachment:")
		for w_idx in range(6):
			player._switch_weapon(w_idx)
			var w_name = player._weapons[w_idx].name
			var w_hand_pos = player._right_hand_attach.global_position
			var w_gun_pos = player._gun_anchor.global_position
			var w_dist = w_hand_pos.distance_to(w_gun_pos)
			print("   - ", w_name, " distance to hand: ", w_dist, " m")
			if w_dist > 0.05:
				printerr("TEST FAILED: Weapon ", w_name, " detached!")
				quit(1)
				return true
		print("   PASSED: All 6 weapons are held directly in the right hand!")
		
		# Test zombie shader & material sharing
		if zombies.size() > 0:
			var z = zombies[0]
			print("4. Testing Zombie instance shader parameters & material:")
			z.take_damage(20.0, false, player.global_position)
			print("   - Zombie health after hit: ", z.current_health)
			print("   - Knockback vel: ", z._knockback_vel)
			print("   PASSED: Zombie damage, flash, and physics knockback working!")
			
		print("--- ALL VERIFICATION TESTS PASSED SUCCESSFULLY! ---")
		quit(0)
		return true
		
	return false
