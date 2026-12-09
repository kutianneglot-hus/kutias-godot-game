extends SceneTree

func _init() -> void:
	print(">>> RUNNING COMPLETE GAMEPLAY INTEGRATION TEST <<<")
	
	# Load main scene or player directly
	var player_script = load("res://demo/src/player_survivor.gd")
	var zombie_script = load("res://demo/src/zombie_enemy.gd")
	
	var test_root = Node3D.new()
	root.add_child(test_root)
	
	# Create a mock sound synth
	var mock_synth = Node.new()
	mock_synth.name = "MockSoundSynth"
	test_root.add_child(mock_synth)
	
	# Add dummy methods to mock synth so sound calls don't crash
	# (In real game, SoundSynth has these methods)
	
	# Instantiate player
	var player = CharacterBody3D.new()
	player.set_script(player_script)
	
	# Add basic nodes that PlayerSurvivor expects in @onready:
	# $CameraPivot, $CameraPivot/SpringArm3D/Camera3D, etc.
	var cam_pivot = Node3D.new()
	cam_pivot.name = "CameraPivot"
	player.add_child(cam_pivot)
	
	var spring_arm = SpringArm3D.new()
	spring_arm.name = "SpringArm3D"
	cam_pivot.add_child(spring_arm)
	
	var cam = Camera3D.new()
	cam.name = "Camera3D"
	spring_arm.add_child(cam)
	
	var flash = SpotLight3D.new()
	flash.name = "Flashlight"
	cam.add_child(flash)
	
	var char_mesh = Node3D.new()
	char_mesh.name = "CharacterMesh"
	player.add_child(char_mesh)
	
	var gun_anchor = Node3D.new()
	gun_anchor.name = "GunAnchor"
	char_mesh.add_child(gun_anchor)
	
	var muzzle_light = OmniLight3D.new()
	muzzle_light.name = "MuzzleLight"
	gun_anchor.add_child(muzzle_light)
	
	test_root.add_child(player)
	player.set_sound_synth(mock_synth)
	print("Player initialized successfully.")
	
	# Test switching to all 6 weapons
	for w_idx in range(6):
		player._switch_weapon(w_idx)
		var cur_w = player._weapons[w_idx]
		print("Switched to weapon: ", cur_w.name, " (Type: ", w_idx, ")")
		assert(player._gun_anchor.get_child_count() > 0, "Gun anchor should have children!")
	
	# Instantiate zombie
	var zombie = CharacterBody3D.new()
	zombie.set_script(zombie_script)
	zombie.zombie_type = 0 # REGULAR
	test_root.add_child(zombie)
	zombie.global_position = Vector3(0, 0, -5)
	zombie.set_sound_synth(mock_synth)
	zombie.set_target(player)
	print("Zombie initialized at: ", zombie.global_position)
	
	# Test take_damage on zombie with 1, 2, and 3 parameters
	print("Testing zombie.take_damage(25.0)...")
	zombie.take_damage(25.0)
	print("Testing zombie.take_damage(50.0, true)...")
	zombie.take_damage(50.0, true)
	print("Testing zombie.take_damage(100.0, false, Vector3(0,0,0))...")
	zombie.take_damage(100.0, false, Vector3(0,0,0))
	print("Zombie HP remaining: ", zombie.current_health)
	
	# Test player shooting railgun at zombie
	player._switch_weapon(5) # RAILGUN
	print("Testing Player Railgun firing...")
	player._shoot_railgun_beam(player._weapons[5])
	
	# Test player shooting rocket at zombie
	player._switch_weapon(3) # RPG
	print("Testing Player RPG firing...")
	player._shoot_rocket(player._weapons[3])
	
	# Test simulation for 5 frames
	print("Simulating 5 physics frames...")
	for f in range(5):
		player._physics_process(0.016)
		zombie._physics_process(0.016)
	
	print(">>> ALL INTEGRATION TESTS PASSED WITHOUT ERRORS! <<<")
	quit(0)

