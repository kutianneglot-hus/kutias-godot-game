extends Node
class_name ZombieGameManager

## Master Zombie Apocalypse Game Manager for New York City
## Manages:
## - 3rd Person Survivor Player & Camera
## - Procedural Zombie Horde Spawning (Walkers, Runners, Brutes)
## - Interactive Loot System (Medkits, Ammo Crates in Bodegas/Streets)
## - 3 Emergency Radio Beacons across Manhattan
## - Rooftop Helipad Final Stand (60s countdown)
## - Rescue Helicopter Evacuation & Victory Screen
## - Full Survival HUD (Health, Stamina, Ammo, Compass Radar, Hitmarkers)

@export var max_active_zombies: int = 12
@export var spawn_radius_min: float = 20.0
@export var spawn_radius_max: float = 48.0

const PlayerSurvivorScript = preload("res://demo/src/player_survivor.gd")
const ZombieSoundSynthScript = preload("res://demo/src/zombie_sound_synth.gd")
const ZombieEnemyScript = preload("res://demo/src/zombie_enemy.gd")

# References
var _player: CharacterBody3D = null
var _sound_synth: Node = null
var _sky3d: Node = null
var _city: Node3D = null

# Game State
enum GameState { EXPLORING_BEACONS, READY_FOR_ELEVATOR, ROOFTOP_STAND, HELI_ARRIVED, VICTORY, GAME_OVER }
var _game_state: GameState = GameState.EXPLORING_BEACONS

var _beacons_activated: int = 0
var _total_beacons: int = 3
var _rooftop_stand_timer: float = 60.0
var _zombies_killed: int = 0
var _headshots_count: int = 0
var _player_score: int = 0
var _game_time: float = 0.0

# Dynamic Object Arrays
var _active_zombies: Array = []
var _zombie_spawn_timer: float = 0.0
var _rooftop_spawn_timer: float = 0.0
var _loot_items: Array[Dictionary] = [] # pos, type, node, mesh
var _beacon_nodes: Array[Dictionary] = [] # pos, node, light, active
var _elevator_pos: Vector3 = Vector3.ZERO
var _rooftop_pos: Vector3 = Vector3.ZERO
var _helicopter_node: Node3D = null
var _heli_rotor: MeshInstance3D = null

# HUD Elements
var _hud_layer: CanvasLayer
var _hp_bar: ProgressBar
var _stamina_bar: ProgressBar
var _ammo_label: Label
var _weapon_label: Label
var _objective_label: Label
var _stats_label: Label
var _interaction_label: Label
var _hitmarker: Label
var _hitmarker_timer: float = 0.0
var _damage_overlay: ColorRect
var _damage_alpha: float = 0.0
var _prev_player_hp: float = 100.0
var _end_panel: PanelContainer
var _end_title: Label
var _end_stats: Label
var _radar_rect: Control
var _radar_dots: Array[Dictionary] = []

# Flight Camera Toggle
var _is_flight_mode: bool = false
var _flight_cam_manager: Node3D = null

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_find_scene_nodes()
	_setup_sound_synth()
	_spawn_player()
	_setup_beacons()
	_setup_loot_pickups()
	_setup_hud()

	# Start at dramatic NYC dusk/twilight (glowing billboards + crisp city & soldier visibility)
	if _sky3d and "current_time" in _sky3d:
		_sky3d.current_time = 19.05


func _physics_process(delta: float) -> void:
	match _game_state:
		GameState.EXPLORING_BEACONS, GameState.READY_FOR_ELEVATOR:
			_maintain_zombie_population(delta)
		GameState.ROOFTOP_STAND, GameState.HELI_ARRIVED:
			_maintain_rooftop_zombies(delta)


func _process(delta: float) -> void:
	_game_time += delta

	# Update hitmarker & damage flash
	if _hitmarker_timer > 0.0:
		_hitmarker_timer -= delta
		if _hitmarker_timer <= 0.0 and _hitmarker:
			_hitmarker.visible = false

	if _damage_alpha > 0.0:
		_damage_alpha = maxf(0.0, _damage_alpha - delta * 2.5)
		if _damage_overlay:
			_damage_overlay.color = Color(0.8, 0.05, 0.05, _damage_alpha)

	# Handle interactions (Press [E])
	_check_player_interactions()

	# Game State Machine
	match _game_state:
		GameState.EXPLORING_BEACONS:
			if _beacons_activated >= _total_beacons:
				_game_state = GameState.READY_FOR_ELEVATOR
				_update_objective_text()

		GameState.ROOFTOP_STAND:
			_rooftop_stand_timer = maxf(0.0, _rooftop_stand_timer - delta)
			_update_objective_text()
			if _rooftop_stand_timer <= 0.0:
				_spawn_rescue_helicopter()
				_game_state = GameState.HELI_ARRIVED
				_update_objective_text()

		GameState.HELI_ARRIVED:
			if _heli_rotor:
				_heli_rotor.rotation.y += delta * 25.0

	_update_radar()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_V:
			_toggle_flight_mode()
		elif event.keycode == KEY_E:
			_try_interact()
		elif event.keycode == KEY_R and (_game_state == GameState.GAME_OVER or _game_state == GameState.VICTORY):
			get_tree().reload_current_scene()


func _find_scene_nodes() -> void:
	_sky3d = get_node_or_null("../Sky3D")
	_city = get_node_or_null("../PrimitivesCity") as NewYorkCity
	_flight_cam_manager = get_node_or_null("../CameraManager")
	if _flight_cam_manager:
		# Disable original fly cam so our player survivor camera takes over
		_flight_cam_manager.visible = false
		_flight_cam_manager.set_process(false)
		_flight_cam_manager.set_physics_process(false)
		var fly_cam: Camera3D = _flight_cam_manager.get_node_or_null("Camera3D")
		if fly_cam:
			fly_cam.current = false


func _setup_sound_synth() -> void:
	_sound_synth = ZombieSoundSynthScript.new()
	_sound_synth.name = "ZombieSoundSynth"
	add_child(_sound_synth)


func _spawn_player() -> void:
	var player_scene: PackedScene = load("res://demo/src/PlayerSurvivor.tscn")
	_player = player_scene.instantiate()
	_player.name = "Survivor"
	# Spawn on Broadway / 42nd St intersection facing Times Square & glowing Google billboards
	_player.position = Vector3(-13.0, 0.35, -42.0)
	add_child(_player)
	_player.set_sound_synth(_sound_synth)

	# Connect signals
	_player.stats_changed.connect(_on_player_stats_changed)
	_player.ammo_changed.connect(_on_player_ammo_changed)
	_player.weapon_switched.connect(_on_weapon_switched)
	_player.hit_target.connect(_on_player_hit_target)
	_player.player_died.connect(_on_player_died)


func _setup_beacons() -> void:
	# 3 Iconic Manhattan Locations (all clear of building colliders!):
	var beacon_coords: Array[Vector3] = [
		Vector3(-13.0, 0.35, -55.0), # Times Square plaza under Google Pixel screen
		Vector3(-13.0, 0.35, -10.0), # Central Park central pathway crossway
		Vector3(36.0, 0.35, -44.0)   # 5th Avenue Subway Plaza
	]
	var beacon_names: Array[String] = [
		"Таймс-Сквер (под экраном Google Pixel)",
		"Центральный Парк (у аллеи)",
		"5-я Авеню (у входа в метро)"
	]

	for i in range(beacon_coords.size()):
		var b_pos: Vector3 = beacon_coords[i]
		var b_node: Node3D = Node3D.new()
		b_node.name = "Beacon_" + str(i + 1)
		b_node.position = b_pos
		add_child(b_node)

		# Antenna Mast
		var mast: MeshInstance3D = MeshInstance3D.new()
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = 0.08
		cyl.bottom_radius = 0.22
		cyl.height = 4.2
		cyl.radial_segments = 8
		cyl.rings = 1
		mast.mesh = cyl
		var m_mat := StandardMaterial3D.new()
		m_mat.albedo_color = Color(0.2, 0.22, 0.25)
		m_mat.metallic = 0.85
		mast.material_override = m_mat
		mast.position.y = 2.1
		b_node.add_child(mast)

		# Pulsing Blue/Cyan Beacon Sphere
		var sphere: MeshInstance3D = MeshInstance3D.new()
		var s_mesh := SphereMesh.new()
		s_mesh.radius = 0.35
		s_mesh.height = 0.70
		s_mesh.radial_segments = 10
		s_mesh.rings = 5
		sphere.mesh = s_mesh
		var s_mat := StandardMaterial3D.new()
		s_mat.albedo_color = Color(0.1, 0.6, 1.0)
		s_mat.emission_enabled = true
		s_mat.emission = Color(0.1, 0.6, 1.0)
		s_mat.emission_energy_multiplier = 8.0
		sphere.material_override = s_mat
		sphere.position.y = 4.2
		b_node.add_child(sphere)

		# Beacon OmniLight
		var b_light: OmniLight3D = OmniLight3D.new()
		b_light.light_color = Color(0.1, 0.6, 1.0)
		b_light.light_energy = 5.0
		b_light.omni_range = 14.0
		b_light.shadow_enabled = false
		b_light.position.y = 4.2
		b_node.add_child(b_light)

		_beacon_nodes.append({
			"pos": b_pos,
			"node": b_node,
			"sphere": sphere,
			"light": b_light,
			"mat": s_mat,
			"active": false,
			"name": beacon_names[i]
		})

	# Elevator location right at Empire State Tower Front Entrance (gx=1, gz=1)
	_elevator_pos = Vector3(-111.0, 0.35, -57.5)
	_rooftop_pos = Vector3(-111.0, 306.0, -82.0)

	_create_elevator_portal(_elevator_pos)


func _create_elevator_portal(pos: Vector3) -> void:
	var el_node: Node3D = Node3D.new()
	el_node.name = "EmpireStateElevator"
	el_node.position = pos
	add_child(el_node)

	# Portal Frame
	var frame: MeshInstance3D = MeshInstance3D.new()
	var f_box := BoxMesh.new()
	f_box.size = Vector3(3.6, 4.8, 1.2)
	frame.mesh = f_box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.70, 0.25) # Brass Art Deco
	mat.metallic = 0.95
	mat.roughness = 0.2
	frame.material_override = mat
	frame.position.y = 2.4
	el_node.add_child(frame)

	# Green Elevator Door / Light
	var door: MeshInstance3D = MeshInstance3D.new()
	var d_box := BoxMesh.new()
	d_box.size = Vector3(2.4, 3.8, 0.2)
	door.mesh = d_box
	var d_mat := StandardMaterial3D.new()
	d_mat.albedo_color = Color(0.1, 0.9, 0.3)
	d_mat.emission_enabled = true
	d_mat.emission = Color(0.1, 0.9, 0.3)
	d_mat.emission_energy_multiplier = 4.0
	door.material_override = d_mat
	door.position.y = 2.0
	el_node.add_child(door)


func _setup_loot_pickups() -> void:
	# Spawn Medkits, Standard Ammo, and Heavy Super Weapon Crates
	var loot_data: Array[Dictionary] = [
		{"pos": Vector3(14.0, 0.3, 10.0), "type": "medkit"},
		{"pos": Vector3(-22.0, 0.3, 24.0), "type": "ammo"},
		{"pos": Vector3(5.0, 0.3, -8.0), "type": "heavy_ammo"},     # Times Square heavy crate
		{"pos": Vector3(32.0, 0.3, -15.0), "type": "ammo"},
		{"pos": Vector3(-45.0, 0.3, -35.0), "type": "medkit"},
		{"pos": Vector3(-20.0, 0.3, -20.0), "type": "heavy_ammo"},   # Midtown heavy crate
		{"pos": Vector3(55.0, 0.3, 25.0), "type": "ammo"},
		{"pos": Vector3(-75.0, 0.3, 40.0), "type": "medkit"},
		{"pos": Vector3(0.0, 0.3, -40.0), "type": "ammo"},
		{"pos": Vector3(-85.0, 0.3, -50.0), "type": "heavy_ammo"}    # Near Empire State heavy crate
	]

	for item in loot_data:
		_spawn_loot_pickup(item["pos"], item["type"])


func _spawn_loot_pickup(pos: Vector3, type: String) -> void:
	var item_node: Node3D = Node3D.new()
	item_node.position = pos
	add_child(item_node)

	var box := MeshInstance3D.new()
	var b_mesh := BoxMesh.new()
	b_mesh.size = Vector3(0.75, 0.45, 0.55)
	box.mesh = b_mesh

	var mat := StandardMaterial3D.new()
	if type == "medkit":
		mat.albedo_color = Color(0.95, 0.95, 0.95)
		mat.emission_enabled = true
		mat.emission = Color(0.1, 0.9, 0.2) # Glowing green cross
		mat.emission_energy_multiplier = 2.5
	elif type == "heavy_ammo":
		mat.albedo_color = Color(0.15, 0.18, 0.25)
		mat.emission_enabled = true
		mat.emission = Color(0.8, 0.2, 1.0) # Violet plasma / rocket glow
		mat.emission_energy_multiplier = 3.5
	else:
		mat.albedo_color = Color(0.25, 0.38, 0.18) # Olive drab ammo box
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.75, 0.1) # Amber ammo glow
		mat.emission_energy_multiplier = 2.5
	box.material_override = mat
	box.position.y = 0.25
	item_node.add_child(box)

	_loot_items.append({
		"pos": pos,
		"type": type,
		"node": item_node,
		"box": box,
		"collected": false
	})


# ---------------------------------------------------------------------------
# Zombie Spawning & Horde Management
# ---------------------------------------------------------------------------

func _maintain_zombie_population(delta: float) -> void:
	if not is_instance_valid(_player):
		return

	var player_pos: Vector3 = _player.global_position

	# Clean dead zombies and cull distant ones (> 72m away) to preserve high FPS
	for i in range(_active_zombies.size() - 1, -1, -1):
		var z = _active_zombies[i]
		if not is_instance_valid(z) or z.is_dead:
			_active_zombies.remove_at(i)
		elif z.global_position.distance_to(player_pos) > 72.0:
			z.queue_free()
			_active_zombies.remove_at(i)

	# Controlled spawning with interval cooldown timer (smooth pacing, zero frame drops)
	_zombie_spawn_timer = maxf(0.0, _zombie_spawn_timer - delta)
	if _active_zombies.size() < max_active_zombies and _zombie_spawn_timer <= 0.0:
		_spawn_random_zombie()
		_zombie_spawn_timer = 2.4 # 2.4s interval between new zombie arrivals


func _spawn_random_zombie() -> void:
	var spawn_pos: Vector3 = _player.global_position
	var world_3d := _player.get_world_3d()
	var space_state := world_3d.direct_space_state if world_3d else null

	var found_clear := false
	for attempt in range(8):
		var angle: float = _rng.randf() * TAU
		var dist: float = _rng.randf_range(spawn_radius_min, spawn_radius_max)
		var cand: Vector3 = _player.global_position + Vector3(cos(angle) * dist, 0.35, sin(angle) * dist)
		cand.y = 0.35
		if space_state:
			var pt_q := PhysicsPointQueryParameters3D.new()
			pt_q.position = cand + Vector3(0.0, 1.2, 0.0)
			pt_q.collision_mask = 1
			if space_state.intersect_point(pt_q, 1).is_empty():
				spawn_pos = cand
				found_clear = true
				break
		else:
			spawn_pos = cand
			found_clear = true
			break

	if not found_clear:
		return

	# Determine type: 65% Walker, 25% Runner, 10% Brute
	var r: float = _rng.randf()
	var z_type: int = ZombieEnemyScript.Type.WALKER
	if r < 0.25:
		z_type = ZombieEnemyScript.Type.RUNNER
	elif r < 0.35:
		z_type = ZombieEnemyScript.Type.BRUTE

	var zombie = ZombieEnemyScript.new()
	zombie.position = spawn_pos
	add_child(zombie)
	zombie.setup(z_type, _player, _sound_synth)
	zombie.zombie_killed.connect(_on_zombie_killed)
	zombie.add_to_group("zombies")
	_active_zombies.append(zombie)


func _maintain_rooftop_zombies(delta: float) -> void:
	for i in range(_active_zombies.size() - 1, -1, -1):
		var z = _active_zombies[i]
		if not is_instance_valid(z) or z.is_dead:
			_active_zombies.remove_at(i)

	_rooftop_spawn_timer = maxf(0.0, _rooftop_spawn_timer - delta)
	if _active_zombies.size() < 8 and _rooftop_spawn_timer <= 0.0 and is_instance_valid(_player):
		var angle: float = _rng.randf() * TAU
		var dist: float = _rng.randf_range(16.0, 30.0)
		var spawn_pos: Vector3 = _rooftop_pos + Vector3(cos(angle) * dist, 0.3, sin(angle) * dist)

		var zombie = ZombieEnemyScript.new()
		zombie.position = spawn_pos
		add_child(zombie)
		var z_type: int = ZombieEnemyScript.Type.RUNNER if _rng.randf() > 0.4 else ZombieEnemyScript.Type.WALKER
		zombie.setup(z_type, _player, _sound_synth)
		zombie.zombie_killed.connect(_on_zombie_killed)
		zombie.add_to_group("zombies")
		_active_zombies.append(zombie)
		_rooftop_spawn_timer = 2.0


func _spawn_rescue_helicopter() -> void:
	if _sound_synth:
		_sound_synth.play_beacon_activate()

	_helicopter_node = Node3D.new()
	_helicopter_node.name = "RescueHelicopter"
	_helicopter_node.position = _rooftop_pos + Vector3(0.0, 1.2, 0.0)
	add_child(_helicopter_node)

	# Fuselage
	var body := MeshInstance3D.new()
	var b_box := BoxMesh.new()
	b_box.size = Vector3(2.8, 2.6, 9.5)
	body.mesh = b_box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.18, 0.22, 0.16) # Military Olive Drab
	mat.metallic = 0.8
	mat.roughness = 0.3
	body.material_override = mat
	body.position.y = 1.6
	_helicopter_node.add_child(body)

	# Rotating Main Rotor Blades
	_heli_rotor = MeshInstance3D.new()
	var r_box := BoxMesh.new()
	r_box.size = Vector3(14.0, 0.08, 0.45)
	_heli_rotor.mesh = r_box
	var r_mat := StandardMaterial3D.new()
	r_mat.albedo_color = Color(0.1, 0.1, 0.1)
	_heli_rotor.material_override = r_mat
	_heli_rotor.position.y = 3.2
	_helicopter_node.add_child(_heli_rotor)

	# High-Power Searchlight Illuminating Helipad
	var searchlight := SpotLight3D.new()
	searchlight.spot_range = 45.0
	searchlight.spot_angle = 45.0
	searchlight.light_energy = 8.0
	searchlight.light_color = Color(1.0, 0.98, 0.9)
	searchlight.shadow_enabled = false
	searchlight.rotation_degrees.x = -80.0
	searchlight.position.y = 2.8
	_helicopter_node.add_child(searchlight)


# ---------------------------------------------------------------------------
# Interactions & Quest Handling
# ---------------------------------------------------------------------------

func _check_player_interactions() -> void:
	if not is_instance_valid(_player) or _player.is_dead:
		if _interaction_label:
			_interaction_label.visible = false
		return

	var p_pos: Vector3 = _player.global_position
	var found_prompt: String = ""

	# Check Beacons
	if _game_state == GameState.EXPLORING_BEACONS:
		for b in _beacon_nodes:
			if not b["active"]:
				var dist: float = p_pos.distance_to(b["pos"])
				if dist < 3.2:
					found_prompt = "Нажмите [E] — Активировать радиомаяк (" + b["name"] + ")"
					break

	# Check Elevator to Helipad
	if _game_state == GameState.READY_FOR_ELEVATOR:
		var dist: float = p_pos.distance_to(_elevator_pos)
		if dist < 4.0:
			found_prompt = "Нажмите [E] — Подняться на крышу Эмпайр-стейт (Вертолётная площадка)"

	# Check Helicopter Boarding
	if _game_state == GameState.HELI_ARRIVED:
		var dist: float = p_pos.distance_to(_rooftop_pos)
		if dist < 6.5:
			found_prompt = "Нажмите [E] — СЕСТЬ В ЭВАКУАЦИОННЫЙ ВЕРТОЛЁТ И СПАСТИСЬ!"

	# Check Loot Crates
	if found_prompt == "":
		for item in _loot_items:
			if not item["collected"]:
				var dist: float = p_pos.distance_to(item["pos"])
				if dist < 2.5:
					if item["type"] == "medkit":
						found_prompt = "Нажмите [E] — Взять аптечку (+40 HP)"
					else:
						found_prompt = "Нажмите [E] — Взять ящик с патронами (+60 патронов)"
					break

	if _interaction_label:
		if found_prompt != "":
			_interaction_label.text = "⚡ " + found_prompt
			_interaction_label.visible = true
		else:
			_interaction_label.visible = false


func _try_interact() -> void:
	if not is_instance_valid(_player) or _player.is_dead:
		return

	var p_pos: Vector3 = _player.global_position

	# 1. Beacons
	if _game_state == GameState.EXPLORING_BEACONS:
		for b in _beacon_nodes:
			if not b["active"] and p_pos.distance_to(b["pos"]) < 3.2:
				b["active"] = true
				_beacons_activated += 1
				b["mat"].emission = Color(0.1, 1.0, 0.4) # Turn Green
				b["light"].light_color = Color(0.1, 1.0, 0.4)
				if _sound_synth:
					_sound_synth.play_beacon_activate()

				_player_score += 500
				_update_objective_text()

				# Summon mini-wave of runners
				_summon_alert_wave(6)
				return

	# 2. Elevator to Helipad
	if _game_state == GameState.READY_FOR_ELEVATOR and p_pos.distance_to(_elevator_pos) < 4.0:
		_teleport_to_rooftop()
		return

	# 3. Helicopter Boarding -> VICTORY!
	if _game_state == GameState.HELI_ARRIVED and p_pos.distance_to(_rooftop_pos) < 6.5:
		_trigger_victory()
		return

	# 4. Loot Crates
	for item in _loot_items:
		if not item["collected"] and p_pos.distance_to(item["pos"]) < 2.5:
			item["collected"] = true
			if item["node"]:
				item["node"].queue_free()

			if item["type"] == "medkit":
				_player.heal(45.0)
			elif item["type"] == "heavy_ammo":
				_player.add_ammo(PlayerSurvivorScript.WeaponType.RPG, 4)
				_player.add_ammo(PlayerSurvivorScript.WeaponType.MINIGUN, 200)
				_player.add_ammo(PlayerSurvivorScript.WeaponType.RAILGUN, 10)
			else:
				_player.add_ammo(PlayerSurvivorScript.WeaponType.RIFLE, 60)
				_player.add_ammo(PlayerSurvivorScript.WeaponType.SHOTGUN, 16)
				_player.add_ammo(PlayerSurvivorScript.WeaponType.RPG, 2)
				_player.add_ammo(PlayerSurvivorScript.WeaponType.MINIGUN, 100)
				_player.add_ammo(PlayerSurvivorScript.WeaponType.RAILGUN, 5)
			return


func _teleport_to_rooftop() -> void:
	_game_state = GameState.ROOFTOP_STAND
	_player.global_position = _rooftop_pos + Vector3(0.0, 1.5, 5.0)

	# Build Helipad platform on rooftop WITH StaticBody3D collision
	var helipad := MeshInstance3D.new()
	var h_mesh := BoxMesh.new()
	h_mesh.size = Vector3(45.0, 1.2, 45.0)
	helipad.mesh = h_mesh
	var h_mat := StandardMaterial3D.new()
	h_mat.albedo_color = Color(0.20, 0.22, 0.24)
	helipad.material_override = h_mat
	helipad.position = _rooftop_pos
	add_child(helipad)

	var sb := StaticBody3D.new()
	sb.name = "HelipadCollision"
	var col := CollisionShape3D.new()
	var cbox := BoxShape3D.new()
	cbox.size = Vector3(45.0, 1.2, 45.0)
	col.shape = cbox
	sb.position = _rooftop_pos
	sb.add_child(col)
	add_child(sb)

	# Clear street zombies and start rooftop siege
	for z in _active_zombies:
		if is_instance_valid(z):
			z.queue_free()
	_active_zombies.clear()

	_update_objective_text()


func _summon_alert_wave(count: int) -> void:
	for i in range(count):
		var angle: float = _rng.randf() * TAU
		var dist: float = _rng.randf_range(20.0, 35.0)
		var spawn_pos: Vector3 = _player.global_position + Vector3(cos(angle) * dist, 0.3, sin(angle) * dist)

		var zombie = ZombieEnemyScript.new()
		zombie.position = spawn_pos
		add_child(zombie)
		zombie.setup(ZombieEnemyScript.Type.RUNNER, _player, _sound_synth)
		zombie.zombie_killed.connect(_on_zombie_killed)
		zombie.add_to_group("zombies")
		_active_zombies.append(zombie)


# ---------------------------------------------------------------------------
# Player & Combat Callbacks
# ---------------------------------------------------------------------------

func _on_player_stats_changed(hp: float, m_hp: float, st: float, m_st: float) -> void:
	if _hp_bar:
		_hp_bar.value = (hp / m_hp) * 100.0
	if _stamina_bar:
		_stamina_bar.value = (st / m_st) * 100.0

	# Damage flash ONLY when HP actually decreased
	if hp < _prev_player_hp and hp > 0.0:
		_damage_alpha = 0.55
	_prev_player_hp = hp


func _on_player_ammo_changed(w_name: String, clip: int, max_clip: int, reserve: int) -> void:
	if _ammo_label:
		_ammo_label.text = "%d / %d  [%s]" % [clip, max_clip, ("∞" if reserve > 900 else str(reserve))]
	if _weapon_label:
		_weapon_label.text = "ОРУЖИЕ: " + w_name


func _on_weapon_switched(w_name: String) -> void:
	if _weapon_label:
		_weapon_label.text = "ОРУЖИЕ: " + w_name


func _on_player_hit_target(is_headshot: bool) -> void:
	_hitmarker_timer = 0.12
	if _hitmarker:
		_hitmarker.visible = true
		_hitmarker.text = "💥 HEADSHOT!" if is_headshot else "✕"
		_hitmarker.add_theme_color_override("font_color", Color(1.0, 0.1, 0.1) if is_headshot else Color(1.0, 1.0, 1.0))


func _on_zombie_killed(zombie: Node3D, is_headshot: bool, points: int) -> void:
	_zombies_killed += 1
	if is_headshot:
		_headshots_count += 1
	_player_score += points
	_update_stats_label()


func _on_player_died() -> void:
	_game_state = GameState.GAME_OVER
	if _end_panel:
		_end_panel.visible = true
		_end_title.text = "☠️ ВЫ ПОГИБЛИ В МАНХЭТТЕНЕ"
		_end_title.add_theme_color_override("font_color", Color(1.0, 0.15, 0.15))
		_end_stats.text = "Убито зомби: %d\nХедшотов: %d\nИтоговый счёт: %d очков\nВремя выживания: %02d:%02d\n\nНажмите [R] для перезапуска" % [
			_zombies_killed, _headshots_count, _player_score, int(_game_time / 60.0), int(fmod(_game_time, 60.0))
		]
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _trigger_victory() -> void:
	_game_state = GameState.VICTORY
	_player_score += 5000
	if _end_panel:
		_end_panel.visible = true
		_end_title.text = "🏆 ВЫ УСПЕШНО ЭВАКУИРОВАНЫ ИЗ НЬЮ-ЙОРКА!"
		_end_title.add_theme_color_override("font_color", Color(0.2, 1.0, 0.4))
		_end_stats.text = "Спасательный вертолёт доставил вас в безопасную зону!\n\nУбито зомби: %d\nХедшотов: %d\nИтоговый счёт: %d очков\nВремя операции: %02d:%02d\n\nНажмите [R] чтобы сыграть снова" % [
			_zombies_killed, _headshots_count, _player_score, int(_game_time / 60.0), int(fmod(_game_time, 60.0))
		]
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _toggle_flight_mode() -> void:
	_is_flight_mode = not _is_flight_mode
	if _is_flight_mode:
		# Enable fly cam
		if _flight_cam_manager:
			_flight_cam_manager.visible = true
			_flight_cam_manager.set_process(true)
			_flight_cam_manager.set_physics_process(true)
			_flight_cam_manager.global_position = _player.global_position + Vector3(0.0, 15.0, 20.0)
			var fly_cam: Camera3D = _flight_cam_manager.get_node_or_null("Camera3D")
			if fly_cam:
				fly_cam.current = true
	else:
		# Return to player survivor
		if _flight_cam_manager:
			_flight_cam_manager.visible = false
			_flight_cam_manager.set_process(false)
			_flight_cam_manager.set_physics_process(false)
			var fly_cam: Camera3D = _flight_cam_manager.get_node_or_null("Camera3D")
			if fly_cam:
				fly_cam.current = false
		if _player:
			var cam: Camera3D = _player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D")
			if cam:
				cam.current = true


# ---------------------------------------------------------------------------
# Radar & Compass System
# ---------------------------------------------------------------------------

func _update_radar() -> void:
	if not _radar_rect or not is_instance_valid(_player):
		return

	# Redraw radar in custom draw or update children
	_radar_rect.queue_redraw()


func _draw_radar_canvas(canvas: Control) -> void:
	if not is_instance_valid(_player):
		return

	var center := canvas.size * 0.5
	var radar_radius: float = center.x - 4.0
	var scan_range: float = 65.0

	# Radar background circle
	canvas.draw_circle(center, radar_radius, Color(0.04, 0.08, 0.06, 0.82))
	canvas.draw_arc(center, radar_radius, 0.0, TAU, 32, Color(0.1, 0.7, 0.3, 0.8), 2.0)
	canvas.draw_arc(center, radar_radius * 0.5, 0.0, TAU, 24, Color(0.1, 0.7, 0.3, 0.4), 1.0)
	canvas.draw_line(center - Vector2(radar_radius, 0), center + Vector2(radar_radius, 0), Color(0.1, 0.7, 0.3, 0.3), 1.0)
	canvas.draw_line(center - Vector2(0, radar_radius), center + Vector2(0, radar_radius), Color(0.1, 0.7, 0.3, 0.3), 1.0)

	var p_pos: Vector3 = _player.global_position
	var p_yaw: float = _player.rotation.y

	# Draw Zombies as Red Dots
	for z in _active_zombies:
		if is_instance_valid(z) and not z.is_dead:
			var offset: Vector3 = z.global_position - p_pos
			var dist: float = Vector2(offset.x, offset.z).length()
			if dist <= scan_range:
				var local_x: float = offset.x * cos(p_yaw) - offset.z * sin(p_yaw)
				var local_z: float = offset.x * sin(p_yaw) + offset.z * cos(p_yaw)
				var screen_pos: Vector2 = center + Vector2(local_x, local_z) * (radar_radius / scan_range)
				canvas.draw_circle(screen_pos, 3.5, Color(1.0, 0.15, 0.15))

	# Draw Objective / Beacons as Gold Stars
	var target_obj_pos: Vector3 = Vector3.ZERO
	if _game_state == GameState.EXPLORING_BEACONS:
		for b in _beacon_nodes:
			if not b["active"]:
				target_obj_pos = b["pos"]
				break
	elif _game_state == GameState.READY_FOR_ELEVATOR:
		target_obj_pos = _elevator_pos
	elif _game_state == GameState.HELI_ARRIVED:
		target_obj_pos = _rooftop_pos

	if target_obj_pos != Vector3.ZERO:
		var offset: Vector3 = target_obj_pos - p_pos
		var dist: float = Vector2(offset.x, offset.z).length()
		var local_x: float = offset.x * cos(p_yaw) - offset.z * sin(p_yaw)
		var local_z: float = offset.x * sin(p_yaw) + offset.z * cos(p_yaw)
		var dir_vec: Vector2 = Vector2(local_x, local_z).normalized()
		var screen_pos: Vector2 = center + dir_vec * minf(radar_radius - 6.0, dist * (radar_radius / scan_range))
		canvas.draw_circle(screen_pos, 5.5, Color(1.0, 0.85, 0.1))

	# Player Arrow in Center
	canvas.draw_circle(center, 4.0, Color(0.2, 0.9, 1.0))


# ---------------------------------------------------------------------------
# HUD Setup
# ---------------------------------------------------------------------------

func _setup_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "ZombieSurvivalHUD"
	add_child(_hud_layer)

	# 1. Fullscreen Damage Vignette
	_damage_overlay = ColorRect.new()
	_damage_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_damage_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_damage_overlay.color = Color(1.0, 0.0, 0.0, 0.0)
	_hud_layer.add_child(_damage_overlay)

	# 2. Main Margin Container
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	_hud_layer.add_child(margin)

	# Top Left Box: HP & Stamina & Ammo
	var topleft_vbox := VBoxContainer.new()
	topleft_vbox.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	topleft_vbox.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	topleft_vbox.add_theme_constant_override("separation", 6)
	margin.add_child(topleft_vbox)

	var hp_label := Label.new()
	hp_label.text = "❤️ ЗДОРОВЬЕ"
	hp_label.add_theme_font_size_override("font_size", 14)
	topleft_vbox.add_child(hp_label)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(220, 16)
	_hp_bar.value = 100.0
	_hp_bar.show_percentage = false
	var hp_style := StyleBoxFlat.new()
	hp_style.bg_color = Color(0.85, 0.15, 0.15)
	hp_style.corner_radius_top_left = 4
	hp_style.corner_radius_top_right = 4
	hp_style.corner_radius_bottom_left = 4
	hp_style.corner_radius_bottom_right = 4
	_hp_bar.add_theme_stylebox_override("fill", hp_style)
	topleft_vbox.add_child(_hp_bar)

	var st_label := Label.new()
	st_label.text = "⚡ ВЫНОСЛИВОСТЬ (SHIFT)"
	st_label.add_theme_font_size_override("font_size", 13)
	topleft_vbox.add_child(st_label)

	_stamina_bar = ProgressBar.new()
	_stamina_bar.custom_minimum_size = Vector2(220, 12)
	_stamina_bar.value = 100.0
	_stamina_bar.show_percentage = false
	var st_style := StyleBoxFlat.new()
	st_style.bg_color = Color(0.15, 0.75, 0.90)
	st_style.corner_radius_top_left = 3
	st_style.corner_radius_top_right = 3
	st_style.corner_radius_bottom_left = 3
	st_style.corner_radius_bottom_right = 3
	_stamina_bar.add_theme_stylebox_override("fill", st_style)
	topleft_vbox.add_child(_stamina_bar)

	_weapon_label = Label.new()
	_weapon_label.text = "ОРУЖИЕ: M4A1 РАЙФЛ"
	_weapon_label.add_theme_font_size_override("font_size", 16)
	_weapon_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	topleft_vbox.add_child(_weapon_label)

	_ammo_label = Label.new()
	_ammo_label.text = "30 / 30  [180]"
	_ammo_label.add_theme_font_size_override("font_size", 22)
	topleft_vbox.add_child(_ammo_label)

	var wep_bar := Label.new()
	wep_bar.name = "WeaponsBar"
	wep_bar.text = "[1] M4A1  [2] Дробовик  [3] Glock\n[4] РПГ-7  [5] Миниган  [6] Рельсотрон"
	wep_bar.add_theme_font_size_override("font_size", 12)
	wep_bar.add_theme_color_override("font_color", Color(0.72, 0.85, 0.95))
	topleft_vbox.add_child(wep_bar)

	# Top Center: Mission Objective Box
	var center_vbox := VBoxContainer.new()
	center_vbox.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	center_vbox.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	margin.add_child(center_vbox)

	var obj_panel := PanelContainer.new()
	var obj_style := StyleBoxFlat.new()
	obj_style.bg_color = Color(0.05, 0.08, 0.10, 0.85)
	obj_style.border_color = Color(0.2, 0.6, 0.9, 0.8)
	obj_style.set_border_width_all(2)
	obj_style.corner_radius_top_left = 6
	obj_style.corner_radius_top_right = 6
	obj_style.corner_radius_bottom_left = 6
	obj_style.corner_radius_bottom_right = 6
	obj_panel.add_theme_stylebox_override("panel", obj_style)
	center_vbox.add_child(obj_panel)

	var obj_margin := MarginContainer.new()
	obj_margin.add_theme_constant_override("margin_left", 16)
	obj_margin.add_theme_constant_override("margin_top", 8)
	obj_margin.add_theme_constant_override("margin_right", 16)
	obj_margin.add_theme_constant_override("margin_bottom", 8)
	obj_panel.add_child(obj_margin)

	_objective_label = Label.new()
	_objective_label.text = "📍 ЗАДАНИЕ: Активируйте 3 аварийных радиомаяка в Манхэттене (0/3)"
	_objective_label.add_theme_font_size_override("font_size", 15)
	_objective_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.6))
	obj_margin.add_child(_objective_label)

	# Top Right: Radar
	var topright_vbox := VBoxContainer.new()
	topright_vbox.size_flags_horizontal = Control.SIZE_SHRINK_END
	topright_vbox.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	margin.add_child(topright_vbox)

	var radar_title := Label.new()
	radar_title.text = "РАДАР МАНХЭТТЕНА"
	radar_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	radar_title.add_theme_font_size_override("font_size", 13)
	topright_vbox.add_child(radar_title)

	_radar_rect = Control.new()
	_radar_rect.custom_minimum_size = Vector2(140, 140)
	_radar_rect.draw.connect(_draw_radar_canvas.bind(_radar_rect))
	topright_vbox.add_child(_radar_rect)

	# Center Crosshair & Hitmarker & Interaction
	var center_hud := CenterContainer.new()
	center_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	center_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(center_hud)

	var cross_box := VBoxContainer.new()
	cross_box.alignment = BoxContainer.ALIGNMENT_CENTER
	center_hud.add_child(cross_box)

	_hitmarker = Label.new()
	_hitmarker.text = "✕"
	_hitmarker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hitmarker.add_theme_font_size_override("font_size", 24)
	_hitmarker.visible = false
	cross_box.add_child(_hitmarker)

	var crosshair := Label.new()
	crosshair.text = "┼"
	crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crosshair.add_theme_font_size_override("font_size", 20)
	crosshair.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.75))
	cross_box.add_child(crosshair)

	_interaction_label = Label.new()
	_interaction_label.text = "⚡ Нажмите [E] для взаимодействия"
	_interaction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interaction_label.add_theme_font_size_override("font_size", 16)
	_interaction_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	_interaction_label.visible = false
	cross_box.add_child(_interaction_label)

	# Bottom Right Stats
	var botright_vbox := VBoxContainer.new()
	botright_vbox.size_flags_horizontal = Control.SIZE_SHRINK_END
	botright_vbox.size_flags_vertical = Control.SIZE_SHRINK_END
	margin.add_child(botright_vbox)

	_stats_label = Label.new()
	_stats_label.text = "Убито зомби: 0 | Счёт: 0\n[1-3] Смена оружия | [R] Перезарядка | [V] Полёт | [F] Фонарик"
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stats_label.add_theme_font_size_override("font_size", 13)
	botright_vbox.add_child(_stats_label)

	# End Screen (Victory / Game Over)
	_end_panel = PanelContainer.new()
	_end_panel.set_anchors_preset(Control.PRESET_CENTER)
	_end_panel.visible = false
	var end_style := StyleBoxFlat.new()
	end_style.bg_color = Color(0.04, 0.05, 0.06, 0.95)
	end_style.border_color = Color(0.3, 0.5, 0.8)
	end_style.set_border_width_all(3)
	end_style.corner_radius_top_left = 12
	end_style.corner_radius_top_right = 12
	end_style.corner_radius_bottom_left = 12
	end_style.corner_radius_bottom_right = 12
	_end_panel.add_theme_stylebox_override("panel", end_style)
	_hud_layer.add_child(_end_panel)

	var ep_margin := MarginContainer.new()
	ep_margin.add_theme_constant_override("margin_left", 36)
	ep_margin.add_theme_constant_override("margin_top", 28)
	ep_margin.add_theme_constant_override("margin_right", 36)
	ep_margin.add_theme_constant_override("margin_bottom", 28)
	_end_panel.add_child(ep_margin)

	var ep_vbox := VBoxContainer.new()
	ep_vbox.add_theme_constant_override("separation", 14)
	ep_margin.add_child(ep_vbox)

	_end_title = Label.new()
	_end_title.text = "РЕЗУЛЬТАТ МИССИИ"
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_font_size_override("font_size", 24)
	ep_vbox.add_child(_end_title)

	_end_stats = Label.new()
	_end_stats.text = "Статистика..."
	_end_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_stats.add_theme_font_size_override("font_size", 16)
	ep_vbox.add_child(_end_stats)


func _update_objective_text() -> void:
	if not _objective_label:
		return

	match _game_state:
		GameState.EXPLORING_BEACONS:
			_objective_label.text = "📍 ЗАДАНИЕ: Активируйте 3 аварийных радиомаяка в Манхэттене (%d/3)" % _beacons_activated
		GameState.READY_FOR_ELEVATOR:
			_objective_label.text = "🚨 ВСЕ МАЯКИ АКТИВНЫ! Идите к лифту Эмпайр-стейт (жёлтая метка на радаре)"
		GameState.ROOFTOP_STAND:
			var mins: int = int(_rooftop_stand_timer / 60.0)
			var secs: int = int(fmod(_rooftop_stand_timer, 60.0))
			_objective_label.text = "🚁 ВЫЖИВАЙТЕ НА КРЫШЕ! Вертолёт прибудет через: %02d:%02d" % [mins, secs]
		GameState.HELI_ARRIVED:
			_objective_label.text = "🏆 ВЕРТОЛЁТ СЕЛ! Нажмите [E] чтобы сесть в вертолёт!"


func _update_stats_label() -> void:
	if _stats_label:
		_stats_label.text = "Убито зомби: %d | Хедшоты: %d | Счёт: %d\n[1-3] Смена оружия | [R] Перезарядка | [V] Полёт | [F] Фонарик" % [
			_zombies_killed, _headshots_count, _player_score
		]
