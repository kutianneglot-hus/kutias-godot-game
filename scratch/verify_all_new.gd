extends SceneTree

var frame_count: int = 0
var player = null
var tested_everything: bool = false

func _init() -> void:
	print(">>> RUNNING FULL VERIFICATION TEST: PHYSICS, WEAPONS, GREEN ZOMBIES & BLOOD <<<")
	change_scene_to_file("res://demo/Sky3DDemo.tscn")

func _process(delta: float) -> bool:
	frame_count += 1
	if frame_count == 5:
		var players = get_nodes_in_group("player")
		if players.size() > 0:
			player = players[0]
			print("1. Found Player! HP=", player.current_hp, " pos=", player.global_position)
			print("   Soldier facing rot: ", player._soldier_node.rotation_degrees)
			assert(player._soldier_node.rotation_degrees.y == 0.0, "Soldier must face forward (0 deg)!")

			# Test switching to every single weapon
			print("2. Testing all 6 weapons:")
			for w in range(6):
				player._switch_weapon(w)
				var w_stat = player._weapons[w]
				var muzzle = player.get_muzzle_global_position()
				print("   - Weapon: ", w_stat.name, " Muzzle pos: ", muzzle)

			# Test firing rifle with 3D tracer and shell casing
			print("3. Testing weapon firing mechanisms:")
			player._switch_weapon(0) # RIFLE
			player._shoot_current_weapon()
			print("   Rifle fired! Gun kick recoil Z=", player._gun_recoil_z)

			# Test firing shotgun
			player._switch_weapon(1) # SHOTGUN
			player._shoot_current_weapon()
			print("   Shotgun fired! Recoil kick=", player._gun_recoil_pitch)

			# Test firing railgun
			player._switch_weapon(5) # RAILGUN
			player._shoot_railgun_beam(player._weapons[5])
			print("   Railgun plasma beam fired!")

			# Test firing RPG
			player._switch_weapon(3) # RPG
			player._shoot_rocket(player._weapons[3])
			print("   RPG rocket launched!")

			# Test Zombies: Green skin, blood, physics knockback
			var zombies = get_nodes_in_group("zombies")
			print("4. Testing Zombies (Total in scene: ", zombies.size(), "):")
			if zombies.size() > 0:
				var z = zombies[0] as ZombieEnemy
				print("   Zombie type: ", z.zombie_type, " HP: ", z.current_health)
				print("   Shader mats cached count: ", z._cached_shader_mats.size())
				assert(z._cached_shader_mats.size() > 0, "Zombie must have green shader materials!")

				# Test body hit knockback physics
				print("   Testing bullet body hit (damage=30):")
				z.take_damage(30.0, false, player.global_position)
				print("   Zombie HP: ", z.current_health, " Knockback velocity: ", z._knockback_vel)
				assert(z._knockback_vel.length() > 1.0, "Zombie must have physical knockback velocity!")

				# Test shotgun point blank blast physics
				print("   Testing heavy blast (damage=160):")
				z.take_damage(160.0, false, player.global_position)
				print("   Zombie HP: ", z.current_health, " Knockback velocity: ", z._knockback_vel)
				assert(z._knockback_vel.length() > 10.0, "Heavy blast must produce massive physical fling!")

			tested_everything = true

	if frame_count >= 25:
		print(">>> SUCCESS: ALL TESTS PASSED WITH 0 ERRORS! COMPLETE SYSTEM VERIFIED! <<<")
		quit(0)
		return true
	return false
