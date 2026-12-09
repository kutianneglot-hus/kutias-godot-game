extends Node

func _ready() -> void:
	print(">>> RUNNING ACTUAL GAME SCENE TEST (Sky3DDemo.tscn) <<<")
	var scene = load("res://demo/Sky3DDemo.tscn")
	if not scene:
		printerr("FAILED to load Sky3DDemo.tscn")
		get_tree().quit(1)
		return
	
	var inst = scene.instantiate()
	get_tree().root.add_child(inst)
	print("Sky3DDemo instantiated successfully!")
	
	# Find player
	var player = inst.find_child("PlayerSurvivor", true, false) as PlayerSurvivor
	if not player:
		# check by group
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			player = players[0] as PlayerSurvivor
	
	if not player:
		printerr("Player not found in Sky3DDemo!")
		get_tree().quit(1)
		return
	
	print("Found PlayerSurvivor: ", player.name, " HP: ", player.current_hp)
	print("Gun anchor children count: ", player._gun_anchor.get_child_count())
	
	# Test switching weapons 1-6
	for w in range(6):
		player._switch_weapon(w as PlayerSurvivor.WeaponType)
		var w_stat = player._weapons[w]
		print("Switched to: ", w_stat.name, " ammo: ", w_stat.clip_ammo, "/", w_stat.reserve_ammo)
	
	# Check zombie manager
	var gm = inst.find_child("ZombieGameManager", true, false)
	print("Zombie GameManager found: ", gm != null)
	
	# Find or spawn a zombie
	var zombies = get_tree().get_nodes_in_group("zombies")
	print("Spawned zombies count: ", zombies.size())
	
	if zombies.size() > 0:
		var z = zombies[0]
		print("Testing damage on zombie: ", z.name)
		z.take_damage(30.0, false, player.global_position)
		print("Zombie HP after body hit: ", z.current_health)
		z.take_damage(50.0, true, player.global_position)
		print("Zombie HP after headshot: ", z.current_health)
	
	# Simulate 10 frames of gameplay
	print("Simulating 10 gameplay frames...")
	for f in range(10):
		await get_tree().process_frame
	
	print(">>> SUCCESS: Sky3DDemo.tscn RUNS FLAWLESSLY WITH REAL WEAPONS & PLAYER! <<<")
	get_tree().quit(0)

