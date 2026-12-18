extends Node
class_name ZombieGameManager

## Master Zombie Apocalypse Game Manager
## Manages:
## - Level Selection Menu & 4 Difficulty Presets (Easy, Hard, Insane, Impossible)
## - Real Physical Elevators & Furnished Building Interiors
## - Climbing Zombie Hordes & Rooftop Helicopter Evacuation (real 3D helicopter.glb)
## - Kill Health Regeneration with HUD Feedback
## - Full Tactical HUD (Health, Stamina, Ammo, Reload Progress, Radar, Boundary Warning)

const PlayerSurvivorScript = preload("res://demo/src/player_survivor.gd")
const ZombieSoundSynthScript = preload("res://demo/src/zombie_sound_synth.gd")
const ZombieEnemyScript = preload("res://demo/src/zombie_enemy.gd")

enum GameState { MENU, EXPLORING_BEACONS, READY_FOR_ELEVATOR, ROOFTOP_STAND, HELI_ARRIVED, VICTORY, GAME_OVER }

var _game_state: GameState = GameState.MENU
var _prev_active_state: GameState = GameState.EXPLORING_BEACONS
var _is_paused: bool = false

# Scene References
var _player: CharacterBody3D = null
var _sound_synth: Node = null
var _sky3d: Node = null
var _city: NewYorkCity = null
var _flight_cam_manager: Node3D = null
var _menu_cam: Camera3D = null

# Active Level & Difficulty
var _level_data: Dictionary = {}
var _diff_data: Dictionary = {}
var _built_level_id: int = -1

# Mission Progress
var _beacons_activated: int = 0
var _total_beacons: int = 3
var _rooftop_stand_timer: float = 60.0
var _zombies_killed: int = 0
var _headshots_count: int = 0
var _player_score: int = 0
var _game_time: float = 0.0

# World & Dynamic Objects
var _active_zombies: Array = []
var _zombie_spawn_timer: float = 0.0
var _rooftop_spawn_timer: float = 0.0
var _loot_items: Array[Dictionary] = []
var _beacon_nodes: Array[Dictionary] = []
var _elevators: Array[PhysicalElevator] = []
var _target_tower_info: Dictionary = {}
var _elevator_pos: Vector3 = Vector3.ZERO
var _rooftop_pos: Vector3 = Vector3.ZERO
var _world_bounds: Rect2 = Rect2(-268.0, -198.0, 510.0, 376.0)

# Helicopter
var _helicopter_node: Node3D = null
var _heli_main_rotor: Node3D = null
var _heli_tail_rotor: Node3D = null
var _heli_landing_progress: float = 0.0
var _heli_landed: bool = false

# HUD Elements
var _hud_layer: CanvasLayer
var _hp_bar: ProgressBar
var _stamina_bar: ProgressBar
var _ammo_label: Label
var _weapon_label: Label
var _diff_badge_label: Label
var _objective_label: Label
var _stats_label: Label
var _interaction_label: Label
var _boundary_label: Label
var _heal_toast_label: Label
var _heal_toast_timer: float = 0.0
var _reload_box: VBoxContainer
var _reload_bar: ProgressBar
var _reload_label: Label
var _hitmarker: Label
var _hitmarker_timer: float = 0.0
var _damage_overlay: ColorRect
var _damage_alpha: float = 0.0
var _heal_overlay: ColorRect
var _heal_alpha: float = 0.0
var _prev_player_hp: float = 100.0
var _end_panel: PanelContainer
var _end_title: Label
var _end_stats: Label
var _radar_rect: Control

# Main / Pause / Level & Difficulty Menu UI
var _menu_layer: CanvasLayer
var _menu_panel: PanelContainer
var _menu_title_label: Label
var _level_buttons: Array[Button] = []
var _diff_buttons: Array[Button] = []
var _diff_desc_label: Label
var _level_desc_label: Label
var _start_btn: Button
var _resume_btn: Button
var _menu_orbit_angle: float = 0.0

var _is_flight_mode: bool = false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_level_data = GameConfig.get_level_data()
	_diff_data = GameConfig.get_difficulty_data()
	_built_level_id = int(_level_data["id"])

	_find_scene_nodes()
	_setup_sound_synth()
	if is_instance_valid(_city):
		_city.ensure_built(_level_data, _sound_synth)
	_apply_environment_for_level(_level_data)
	_sync_city_references()
	_spawn_player()
	_setup_beacons()
	_setup_loot_pickups()
	_setup_hud()
	_setup_menu_ui()

	if GameConfig.show_menu_on_load:
		_open_main_menu(false)
	else:
		_start_gameplay_session()


func _find_scene_nodes() -> void:
	_sky3d = get_node_or_null("../Sky3D")
	_city = get_node_or_null("../PrimitivesCity") as NewYorkCity
	_flight_cam_manager = get_node_or_null("../CameraManager")
	if _flight_cam_manager:
		_flight_cam_manager.visible = false
		_flight_cam_manager.set_process(false)
		_flight_cam_manager.set_physics_process(false)
		var fly_cam := _flight_cam_manager.get_node_or_null("Camera3D") as Camera3D
		if fly_cam:
			fly_cam.current = false

	_menu_cam = Camera3D.new()
	_menu_cam.name = "MenuOverviewCamera"
	_menu_cam.far = 2000.0
	_menu_cam.fov = 65.0
	add_child(_menu_cam)


func _setup_sound_synth() -> void:
	_sound_synth = ZombieSoundSynthScript.new()
	_sound_synth.name = "ZombieSoundSynth"
	add_child(_sound_synth)


func _apply_environment_for_level(lvl: Dictionary) -> void:
	if _sky3d and "current_time" in _sky3d:
		_sky3d.current_time = float(lvl.get("time_of_day", 19.05))
	if _sky3d and _sky3d is WorldEnvironment:
		var env: Environment = (_sky3d as WorldEnvironment).environment
		if env:
			env.fog_enabled = bool(lvl.get("fog_enabled", false))
			env.fog_density = float(lvl.get("fog_density", 0.002))
			env.fog_light_color = lvl.get("fog_color", Color(0.2, 0.25, 0.35))
			# Keep night playable with visible skylight ambient
			if str(lvl.get("theme", "")) == "night_downtown":
				env.ambient_light_sky_contribution = 0.55
				env.ambient_light_energy = 1.25
			else:
				env.ambient_light_sky_contribution = 0.72
				env.ambient_light_energy = 1.0


func _sync_city_references() -> void:
	if not is_instance_valid(_city):
		return
	_world_bounds = _city.get_world_bounds()
	_target_tower_info = _city.get_target_tower_info()
	_elevators = _city.get_elevators()
	_elevator_pos = _target_tower_info.get("elevator_pos", Vector3(-111.0, 0.35, -57.5))
	_rooftop_pos = _target_tower_info.get("rooftop_pos", Vector3(-111.0, 84.0, -82.0))

	for el in _elevators:
		if is_instance_valid(el) and not el.arrived_at_floor.is_connected(_on_elevator_arrived):
			el.arrived_at_floor.connect(_on_elevator_arrived.bind(el))


func _spawn_player() -> void:
	if is_instance_valid(_player):
		_player.queue_free()
	var player_scene: PackedScene = load("res://demo/src/PlayerSurvivor.tscn")
	_player = player_scene.instantiate()
	_player.name = "Survivor"
	_player.position = _level_data.get("spawn_pos", Vector3(-13.0, 0.35, -42.0))
	add_child(_player)
	_player.set_sound_synth(_sound_synth)
	_player.set_world_bounds(_world_bounds)
	_player.apply_difficulty(_diff_data)
	_prev_player_hp = _player.current_hp

	_player.stats_changed.connect(_on_player_stats_changed)
	_player.ammo_changed.connect(_on_player_ammo_changed)
	_player.weapon_switched.connect(_on_weapon_switched)
	_player.hit_target.connect(_on_player_hit_target)
	_player.player_died.connect(_on_player_died)
	_player.reload_progress_changed.connect(_on_reload_progress_changed)
	_player.healed_on_kill.connect(_on_player_healed_on_kill)
	_player.near_world_boundary.connect(_on_player_near_boundary)


func _clear_dynamic_world_items() -> void:
	for z in _active_zombies:
		if is_instance_valid(z):
			z.queue_free()
	_active_zombies.clear()

	for b in _beacon_nodes:
		if is_instance_valid(b.get("node")):
			(b["node"] as Node).queue_free()
	_beacon_nodes.clear()

	for item in _loot_items:
		if is_instance_valid(item.get("node")):
			(item["node"] as Node).queue_free()
	_loot_items.clear()

	if is_instance_valid(_helicopter_node):
		_helicopter_node.queue_free()
	_helicopter_node = null
	_heli_main_rotor = null
	_heli_tail_rotor = null
	_heli_landed = false
	_heli_landing_progress = 0.0


func _snap_pos_to_ground(pos: Vector3) -> Vector3:
	if is_instance_valid(_player) and _player.get_world_3d():
		var ss := _player.get_world_3d().direct_space_state
		if ss:
			var q := PhysicsRayQueryParameters3D.create(pos + Vector3(0.0, 2.5, 0.0), pos + Vector3(0.0, -2.5, 0.0))
			q.collision_mask = 1
			q.exclude = [_player]
			var hit := ss.intersect_ray(q)
			if hit:
				return Vector3(pos.x, (hit["position"] as Vector3).y + 0.02, pos.z)
	return pos


func _setup_beacons() -> void:
	for b in _beacon_nodes:
		if is_instance_valid(b.get("node")):
			(b["node"] as Node).queue_free()
	_beacon_nodes.clear()
	_beacons_activated = 0

	var all_coords: Array[Vector3] = [
		Vector3(-13.0, 0.06, -55.0),
		Vector3(-13.0, 0.22, -10.0),
		Vector3(36.0, 0.06, -44.0),
		Vector3(-62.0, 0.06, 26.0),
	]
	var all_names: Array[String] = [
		"Таймс-Сквер (под экраном Google Pixel)",
		"Центральный Парк (главная аллея)",
		"5-я Авеню (у входа в метро)",
		"Южный Перекрёсток (у особняков)",
	]

	_total_beacons = mini(all_coords.size(), int(_level_data.get("beacons_count", 3)))
	for i in range(_total_beacons):
		var b_pos: Vector3 = _snap_pos_to_ground(all_coords[i])
		var b_node := Node3D.new()
		b_node.name = "Beacon_" + str(i + 1)
		b_node.position = b_pos
		add_child(b_node)

		var mast := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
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

		var sphere := MeshInstance3D.new()
		var s_mesh := SphereMesh.new()
		s_mesh.radius = 0.36
		s_mesh.height = 0.72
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

		var b_light := OmniLight3D.new()
		b_light.light_color = Color(0.1, 0.6, 1.0)
		b_light.light_energy = 5.0
		b_light.omni_range = 14.0
		b_light.shadow_enabled = false
		b_light.distance_fade_enabled = true
		b_light.distance_fade_begin = 55.0
		b_light.position.y = 4.2
		b_node.add_child(b_light)

		_beacon_nodes.append({
			"pos": b_pos,
			"node": b_node,
			"sphere": sphere,
			"light": b_light,
			"mat": s_mat,
			"active": false,
			"name": all_names[i]
		})


func _setup_loot_pickups() -> void:
	for item in _loot_items:
		if is_instance_valid(item.get("node")):
			(item["node"] as Node).queue_free()
	_loot_items.clear()

	var loot_data: Array[Dictionary] = [
		{"pos": Vector3(14.0, 0.21, 10.0), "type": "medkit"},
		{"pos": Vector3(-22.0, 0.06, 24.0), "type": "ammo"},
		{"pos": Vector3(5.0, 0.21, -8.0), "type": "heavy_ammo"},
		{"pos": Vector3(32.0, 0.06, -15.0), "type": "ammo"},
		{"pos": Vector3(-45.0, 0.17, -35.0), "type": "medkit"},
		{"pos": Vector3(-20.0, 0.21, -20.0), "type": "heavy_ammo"},
		{"pos": Vector3(55.0, 0.06, 25.0), "type": "ammo"},
		{"pos": Vector3(-75.0, 0.17, 40.0), "type": "medkit"},
		{"pos": Vector3(0.0, 0.06, -40.0), "type": "ammo"},
		{"pos": Vector3(-85.0, 0.06, -50.0), "type": "heavy_ammo"},
		{"pos": _rooftop_pos + Vector3(10.0, 0.05, 8.0), "type": "medkit"},
		{"pos": _rooftop_pos + Vector3(-10.0, 0.05, 8.0), "type": "heavy_ammo"},
	]

	if is_instance_valid(_city):
		for interior_item in _city.get_interior_loot_spots():
			loot_data.append(interior_item)

	for item in loot_data:
		_spawn_loot_pickup(_snap_pos_to_ground(item["pos"]), item["type"])


func _spawn_loot_pickup(pos: Vector3, type: String) -> void:
	var item_node := Node3D.new()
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
		mat.emission = Color(0.1, 0.9, 0.2)
		mat.emission_energy_multiplier = 2.5
	elif type == "heavy_ammo":
		mat.albedo_color = Color(0.15, 0.18, 0.25)
		mat.emission_enabled = true
		mat.emission = Color(0.8, 0.2, 1.0)
		mat.emission_energy_multiplier = 3.5
	else:
		mat.albedo_color = Color(0.25, 0.38, 0.18)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.75, 0.1)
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
# Process & State Machine
# ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _is_paused or _game_state == GameState.MENU:
		return

	match _game_state:
		GameState.EXPLORING_BEACONS, GameState.READY_FOR_ELEVATOR:
			_maintain_zombie_population(delta)
		GameState.ROOFTOP_STAND, GameState.HELI_ARRIVED:
			_maintain_rooftop_zombies(delta)


func _process(delta: float) -> void:
	# Menu live city flyover camera
	if _game_state == GameState.MENU or _is_paused:
		if _game_state == GameState.MENU and is_instance_valid(_menu_cam):
			_menu_orbit_angle += delta * 0.12
			var rad: float = 95.0
			_menu_cam.global_position = Vector3(-13.0 + cos(_menu_orbit_angle) * rad, 52.0, -45.0 + sin(_menu_orbit_angle) * rad)
			_menu_cam.look_at(Vector3(-13.0, 20.0, -45.0), Vector3.UP)
		return

	_game_time += delta

	if _hitmarker_timer > 0.0:
		_hitmarker_timer -= delta
		if _hitmarker_timer <= 0.0 and _hitmarker:
			_hitmarker.visible = false

	if _heal_toast_timer > 0.0:
		_heal_toast_timer -= delta
		if _heal_toast_timer <= 0.0 and _heal_toast_label:
			_heal_toast_label.visible = false

	if _damage_alpha > 0.0:
		_damage_alpha = maxf(0.0, _damage_alpha - delta * 2.5)
		if _damage_overlay:
			_damage_overlay.color = Color(0.8, 0.05, 0.05, _damage_alpha)

	if _heal_alpha > 0.0:
		_heal_alpha = maxf(0.0, _heal_alpha - delta * 2.4)
		if _heal_overlay:
			_heal_overlay.color = Color(0.1, 0.85, 0.3, _heal_alpha)

	_check_player_interactions()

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
			if is_instance_valid(_helicopter_node):
				if not _heli_landed:
					_heli_landing_progress = minf(1.0, _heli_landing_progress + delta * 0.25)
					var eased: float = 1.0 - pow(1.0 - _heli_landing_progress, 3.0)
					var start_p := _rooftop_pos + Vector3(38.0, 42.0, -35.0)
					var end_p := _rooftop_pos + Vector3(0.0, 2.35, 0.0)
					_helicopter_node.global_position = start_p.lerp(end_p, eased)
					if _heli_landing_progress >= 1.0:
						_heli_landed = true
				if is_instance_valid(_heli_main_rotor):
					_heli_main_rotor.rotate_y(delta * 22.0)
				if is_instance_valid(_heli_tail_rotor):
					_heli_tail_rotor.rotate_x(delta * 30.0)

	_update_radar()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: Key = event.keycode
		var pkc: Key = event.physical_keycode
		if kc == KEY_ESCAPE or kc == KEY_TAB or pkc == KEY_ESCAPE or pkc == KEY_TAB:
			if _game_state in [GameState.EXPLORING_BEACONS, GameState.READY_FOR_ELEVATOR, GameState.ROOFTOP_STAND, GameState.HELI_ARRIVED]:
				_toggle_pause_menu()
				get_viewport().set_input_as_handled()
				return

		if _is_paused or _game_state == GameState.MENU:
			return

		if kc == KEY_V or pkc == KEY_V:
			_toggle_flight_mode()
		elif kc == KEY_E or pkc == KEY_E:
			_try_interact()
		elif (kc == KEY_R or pkc == KEY_R) and (_game_state == GameState.GAME_OVER or _game_state == GameState.VICTORY):
			GameConfig.show_menu_on_load = false
			get_tree().reload_current_scene()
		elif (kc == KEY_M or pkc == KEY_M) and (_game_state == GameState.GAME_OVER or _game_state == GameState.VICTORY):
			GameConfig.show_menu_on_load = true
			get_tree().reload_current_scene()


# ---------------------------------------------------------------------------
# Zombie Spawning (Street + Tower Wall Climbers!)
# ---------------------------------------------------------------------------

func _maintain_zombie_population(delta: float) -> void:
	if not is_instance_valid(_player):
		return
	var player_pos: Vector3 = _player.global_position

	for i in range(_active_zombies.size() - 1, -1, -1):
		var z = _active_zombies[i]
		if not is_instance_valid(z) or z.is_dead:
			_active_zombies.remove_at(i)
		elif z.global_position.distance_to(player_pos) > 85.0:
			z.queue_free()
			_active_zombies.remove_at(i)

	var max_z: int = int(_diff_data.get("max_zombies", 15))
	var spawn_cd: float = float(_diff_data.get("spawn_interval", 2.0))
	_zombie_spawn_timer = maxf(0.0, _zombie_spawn_timer - delta)
	if _active_zombies.size() < max_z and _zombie_spawn_timer <= 0.0:
		_spawn_random_zombie()
		_zombie_spawn_timer = spawn_cd


func _pick_zombie_type() -> int:
	var r: float = _rng.randf()
	var runner_ch: float = float(_diff_data.get("runner_chance", 0.28))
	var brute_ch: float = float(_diff_data.get("brute_chance", 0.12))
	if r < runner_ch:
		return ZombieEnemyScript.Type.RUNNER
	elif r < runner_ch + brute_ch:
		return ZombieEnemyScript.Type.BRUTE
	return ZombieEnemyScript.Type.WALKER


func _spawn_random_zombie() -> void:
	var spawn_pos: Vector3 = _player.global_position
	var world_3d := _player.get_world_3d()
	var space_state := world_3d.direct_space_state if world_3d else null

	var found_clear := false
	for attempt in range(8):
		var angle: float = _rng.randf() * TAU
		var dist: float = _rng.randf_range(20.0, 48.0)
		var cx: float = clampf(_player.global_position.x + cos(angle) * dist, _world_bounds.position.x + 4.0, _world_bounds.end.x - 4.0)
		var cz: float = clampf(_player.global_position.z + sin(angle) * dist, _world_bounds.position.y + 4.0, _world_bounds.end.y - 4.0)
		var cand := Vector3(cx, 0.35, cz)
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

	var z_type: int = _pick_zombie_type()
	var zombie = ZombieEnemyScript.new()
	zombie.position = spawn_pos
	add_child(zombie)
	zombie.setup(z_type, _player, _sound_synth, _diff_data, _world_bounds)
	zombie.zombie_killed.connect(_on_zombie_killed)
	zombie.add_to_group("zombies")
	_active_zombies.append(zombie)


func _maintain_rooftop_zombies(delta: float) -> void:
	for i in range(_active_zombies.size() - 1, -1, -1):
		var z = _active_zombies[i]
		if not is_instance_valid(z) or z.is_dead:
			_active_zombies.remove_at(i)

	var max_r: int = int(_diff_data.get("rooftop_max_zombies", 9))
	var spawn_cd: float = float(_diff_data.get("rooftop_spawn_interval", 2.0))
	_rooftop_spawn_timer = maxf(0.0, _rooftop_spawn_timer - delta)

	if _active_zombies.size() < max_r and _rooftop_spawn_timer <= 0.0 and is_instance_valid(_player):
		# Spawn zombies ACTUALLY CLIMBING UP THE EXTERIOR TOWER WALLS toward the roof!
		var t_center: Vector3 = _target_tower_info.get("tower_center", Vector3(-111.0, 0.0, -82.0))
		var t_size: Vector3 = _target_tower_info.get("tower_size", Vector3(63.0, 84.0, 45.0))
		var roof_y: float = float(_target_tower_info.get("rooftop_y", 84.0))
		var hx: float = t_size.x * 0.5
		var hz: float = t_size.z * 0.5

		# Pick West (-X), East (+X), or South (+Z) exterior walls (away from crown on -Z)
		var wall_side: int = _rng.randi_range(0, 2)
		var spawn_pos := Vector3.ZERO
		var wall_normal := Vector3.FORWARD
		var climb_drop: float = _rng.randf_range(7.0, 15.0)
		var spawn_y: float = maxf(2.0, roof_y - climb_drop)

		match wall_side:
			0:
				# West Wall (-X)
				spawn_pos = Vector3(t_center.x - hx - 0.55, spawn_y, t_center.z + _rng.randf_range(-hz * 0.65, hz * 0.65))
				wall_normal = Vector3(-1.0, 0.0, 0.0)
			1:
				# East Wall (+X)
				spawn_pos = Vector3(t_center.x + hx + 0.55, spawn_y, t_center.z + _rng.randf_range(-hz * 0.65, hz * 0.65))
				wall_normal = Vector3(1.0, 0.0, 0.0)
			_:
				# South Front Wall (+Z) avoiding elevator center gap
				var rx: float = _rng.randf_range(5.5, hx * 0.75) * (1.0 if _rng.randf() > 0.5 else -1.0)
				spawn_pos = Vector3(t_center.x + rx, spawn_y, t_center.z + hz + 0.55)
				wall_normal = Vector3(0.0, 0.0, 1.0)

		var zombie = ZombieEnemyScript.new()
		zombie.position = spawn_pos
		add_child(zombie)
		var z_type: int = ZombieEnemyScript.Type.RUNNER if _rng.randf() > 0.45 else _pick_zombie_type()
		zombie.setup(z_type, _player, _sound_synth, _diff_data, _world_bounds)
		zombie.start_wall_climb(wall_normal)
		zombie.zombie_killed.connect(_on_zombie_killed)
		zombie.add_to_group("zombies")
		_active_zombies.append(zombie)
		_rooftop_spawn_timer = spawn_cd


# ---------------------------------------------------------------------------
# Realistic Downloaded 3D AW101 Rescue Helicopter
# ---------------------------------------------------------------------------

func _spawn_rescue_helicopter() -> void:
	if _sound_synth:
		_sound_synth.play_beacon_activate()

	_helicopter_node = Node3D.new()
	_helicopter_node.name = "RescueHelicopter"
	_helicopter_node.position = _rooftop_pos + Vector3(38.0, 42.0, -35.0)
	_helicopter_node.rotation_degrees.y = -25.0
	add_child(_helicopter_node)

	var heli_ps: PackedScene = load("res://demo/assets/models/downloaded/helicopter.glb")
	if heli_ps:
		var model := heli_ps.instantiate() as Node3D
		model.scale = Vector3(0.76, 0.76, 0.76)
		_helicopter_node.add_child(model)
		_heli_main_rotor = model.find_child("AW101_propellar", true, false) as Node3D
		_heli_tail_rotor = model.find_child("AW101_backrotor", true, false) as Node3D
	else:
		# Safe fallback if asset missing
		var body := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.8, 2.4, 9.0)
		body.mesh = bm
		_helicopter_node.add_child(body)

	var searchlight := SpotLight3D.new()
	searchlight.spot_range = 55.0
	searchlight.spot_angle = 48.0
	searchlight.light_energy = 9.0
	searchlight.light_color = Color(1.0, 0.96, 0.85)
	searchlight.shadow_enabled = false
	searchlight.rotation_degrees.x = -82.0
	searchlight.position.y = 0.0
	_helicopter_node.add_child(searchlight)


# ---------------------------------------------------------------------------
# Interactions & Physical Elevators
# ---------------------------------------------------------------------------

func _check_player_interactions() -> void:
	if not is_instance_valid(_player) or _player.is_dead:
		if _interaction_label:
			_interaction_label.visible = false
		return

	var p_pos: Vector3 = _player.global_position
	var found_prompt: String = ""

	# 1. Check Physical Elevators first (both call buttons and cabin controls)
	for el in _elevators:
		if is_instance_valid(el):
			var el_prompt: String = el.get_interaction_prompt(p_pos)
			if el_prompt != "":
				found_prompt = el_prompt
				break

	# 2. Beacons
	if found_prompt == "" and _game_state == GameState.EXPLORING_BEACONS:
		for b in _beacon_nodes:
			if not b["active"] and p_pos.distance_to(b["pos"]) < 3.4:
				found_prompt = "Нажмите [E] — Активировать радиомаяк (" + b["name"] + ")"
				break

	# 3. Helicopter Boarding
	if _game_state == GameState.HELI_ARRIVED and _heli_landed:
		if p_pos.distance_to(_rooftop_pos) < 10.5:
			found_prompt = "Нажмите [E] — СЕСТЬ В ЭВАКУАЦИОННЫЙ ВЕРТОЛЁТ И СПАСТИСЬ!"

	# 4. Loot Crates
	if found_prompt == "":
		for item in _loot_items:
			if not item["collected"] and p_pos.distance_to(item["pos"]) < 2.6:
				if item["type"] == "medkit":
					found_prompt = "Нажмите [E] — Взять аптечку (+45 HP)"
				elif item["type"] == "heavy_ammo":
					found_prompt = "Нажмите [E] — Взять ящик тяжёлого оружия"
				else:
					found_prompt = "Нажмите [E] — Взять ящик с патронами"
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

	# 1. Helicopter Boarding -> VICTORY
	if _game_state == GameState.HELI_ARRIVED and _heli_landed and p_pos.distance_to(_rooftop_pos) < 10.5:
		_trigger_victory()
		return

	# 2. Physical Elevators
	for el in _elevators:
		if is_instance_valid(el) and el.try_interact(p_pos):
			return

	# 3. Beacons
	if _game_state == GameState.EXPLORING_BEACONS:
		for b in _beacon_nodes:
			if not b["active"] and p_pos.distance_to(b["pos"]) < 3.4:
				b["active"] = true
				_beacons_activated += 1
				b["mat"].emission = Color(0.1, 1.0, 0.4)
				b["light"].light_color = Color(0.1, 1.0, 0.4)
				if _sound_synth:
					_sound_synth.play_beacon_activate()
				_player_score += 500
				_update_objective_text()
				_summon_alert_wave(5)
				return

	# 4. Loot Crates
	for item in _loot_items:
		if not item["collected"] and p_pos.distance_to(item["pos"]) < 2.6:
			item["collected"] = true
			if is_instance_valid(item["node"]):
				(item["node"] as Node).queue_free()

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


func _on_elevator_arrived(floor_idx: int, _floor_y: float, el: PhysicalElevator) -> void:
	if not el.is_mission_elevator:
		return
	if floor_idx == 1 and _game_state == GameState.READY_FOR_ELEVATOR:
		_game_state = GameState.ROOFTOP_STAND
		_rooftop_stand_timer = float(_diff_data.get("stand_duration", 60.0))
		# Clear street zombies so rooftop siege spawns fresh wall-climbers!
		for z in _active_zombies:
			if is_instance_valid(z):
				z.queue_free()
		_active_zombies.clear()
		_rooftop_spawn_timer = 0.8
		_update_objective_text()


func _summon_alert_wave(count: int) -> void:
	if not is_instance_valid(_player):
		return
	var world_3d := _player.get_world_3d()
	var space_state := world_3d.direct_space_state if world_3d else null
	for i in range(count):
		var spawn_pos := Vector3.ZERO
		var found := false
		for attempt in range(8):
			var angle: float = _rng.randf() * TAU
			var dist: float = _rng.randf_range(22.0, 36.0)
			var cx: float = clampf(_player.global_position.x + cos(angle) * dist, _world_bounds.position.x + 4.0, _world_bounds.end.x - 4.0)
			var cz: float = clampf(_player.global_position.z + sin(angle) * dist, _world_bounds.position.y + 4.0, _world_bounds.end.y - 4.0)
			var cand := Vector3(cx, 0.35, cz)
			if space_state:
				var pt_q := PhysicsPointQueryParameters3D.new()
				pt_q.position = cand + Vector3(0.0, 1.2, 0.0)
				pt_q.collision_mask = 1
				if space_state.intersect_point(pt_q, 1).is_empty():
					spawn_pos = cand
					found = true
					break
			else:
				spawn_pos = cand
				found = true
				break
		if not found:
			continue
		var zombie = ZombieEnemyScript.new()
		zombie.position = spawn_pos
		add_child(zombie)
		zombie.setup(ZombieEnemyScript.Type.RUNNER, _player, _sound_synth, _diff_data, _world_bounds)
		zombie.zombie_killed.connect(_on_zombie_killed)
		zombie.add_to_group("zombies")
		_active_zombies.append(zombie)


# ---------------------------------------------------------------------------
# Player & Combat Callbacks (incl. Kill Health Regeneration)
# ---------------------------------------------------------------------------

func _on_player_stats_changed(hp: float, m_hp: float, st: float, m_st: float) -> void:
	if _hp_bar:
		_hp_bar.value = (hp / maxf(1.0, m_hp)) * 100.0
	if _stamina_bar:
		_stamina_bar.value = (st / maxf(1.0, m_st)) * 100.0

	if hp < _prev_player_hp and hp > 0.0:
		_damage_alpha = 0.55
	_prev_player_hp = hp


func _on_player_healed_on_kill(amount: float) -> void:
	_heal_alpha = 0.25
	if _heal_toast_label:
		_heal_toast_label.text = "+%d HP 💚" % int(round(amount))
		_heal_toast_label.visible = true
		_heal_toast_timer = 1.15


func _on_player_near_boundary(is_near: bool) -> void:
	if _boundary_label:
		_boundary_label.visible = is_near


func _on_reload_progress_changed(reloading: bool, progress: float, stage_text: String) -> void:
	if _reload_box:
		_reload_box.visible = reloading
	if _reload_bar:
		_reload_bar.value = progress * 100.0
	if _reload_label:
		_reload_label.text = stage_text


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

	# Kill Health Regeneration scaled by difficulty & headshot / brute
	if is_instance_valid(_player) and not _player.is_dead and _player.has_method("heal_on_kill"):
		var heal_amt: float = float(_diff_data.get("kill_heal_headshot", 12.0) if is_headshot else _diff_data.get("kill_heal_base", 8.0))
		if zombie is ZombieEnemy and (zombie as ZombieEnemy).zombie_type == ZombieEnemyScript.Type.BRUTE:
			heal_amt *= 1.5
		_player.heal_on_kill(heal_amt)


func _on_player_died() -> void:
	_game_state = GameState.GAME_OVER
	if _end_panel:
		_end_panel.visible = true
		_end_title.text = "☠️ ВЫ ПОГИБЛИ"
		_end_title.add_theme_color_override("font_color", Color(1.0, 0.15, 0.15))
		_end_stats.text = "Уровень: %s | Сложность: %s\nУбито зомби: %d | Хедшотов: %d\nИтоговый счёт: %d очков\nВремя выживания: %02d:%02d\n\n[R] — Заново   |   [M] — Меню уровней" % [
			_level_data["name"], _diff_data["name"], _zombies_killed, _headshots_count, _player_score, int(_game_time / 60.0), int(fmod(_game_time, 60.0))
		]
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _trigger_victory() -> void:
	_game_state = GameState.VICTORY
	_player_score += 5000
	if _end_panel:
		_end_panel.visible = true
		_end_title.text = "🏆 ВЫ УСПЕШНО ЭВАКУИРОВАНЫ!"
		_end_title.add_theme_color_override("font_color", Color(0.2, 1.0, 0.4))
		_end_stats.text = "Спасательный вертолёт AW101 доставил вас в безопасную зону!\n\nУровень: %s | Сложность: %s\nУбито зомби: %d | Хедшотов: %d\nИтоговый счёт: %d очков\nВремя операции: %02d:%02d\n\n[R] — Сыграть снова   |   [M] — Меню уровней" % [
			_level_data["name"], _diff_data["name"], _zombies_killed, _headshots_count, _player_score, int(_game_time / 60.0), int(fmod(_game_time, 60.0))
		]
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _toggle_flight_mode() -> void:
	_is_flight_mode = not _is_flight_mode
	if _is_flight_mode:
		if _flight_cam_manager:
			_flight_cam_manager.visible = true
			_flight_cam_manager.set_process(true)
			_flight_cam_manager.set_physics_process(true)
			_flight_cam_manager.global_position = _player.global_position + Vector3(0.0, 15.0, 20.0)
			var fly_cam := _flight_cam_manager.get_node_or_null("Camera3D") as Camera3D
			if fly_cam:
				fly_cam.current = true
	else:
		if _flight_cam_manager:
			_flight_cam_manager.visible = false
			_flight_cam_manager.set_process(false)
			_flight_cam_manager.set_physics_process(false)
			var fly_cam := _flight_cam_manager.get_node_or_null("Camera3D") as Camera3D
			if fly_cam:
				fly_cam.current = false
		if _player:
			var cam := _player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
			if cam:
				cam.current = true


# ---------------------------------------------------------------------------
# Main Menu, Level Selection & Difficulty Menu
# ---------------------------------------------------------------------------

func _setup_menu_ui() -> void:
	_menu_layer = CanvasLayer.new()
	_menu_layer.name = "LevelAndDifficultyMenu"
	_menu_layer.layer = 10
	add_child(_menu_layer)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.03, 0.06, 0.62)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_menu_layer.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_layer.add_child(center)

	_menu_panel = PanelContainer.new()
	_menu_panel.custom_minimum_size = Vector2(780, 540)
	var p_style := StyleBoxFlat.new()
	p_style.bg_color = Color(0.05, 0.07, 0.11, 0.94)
	p_style.border_color = Color(0.24, 0.62, 0.96, 0.9)
	p_style.set_border_width_all(2)
	p_style.set_corner_radius_all(12)
	_menu_panel.add_theme_stylebox_override("panel", p_style)
	center.add_child(_menu_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_bottom", 22)
	_menu_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	margin.add_child(vbox)

	_menu_title_label = Label.new()
	_menu_title_label.text = "🗽 NEW YORK ZOMBIE SURVIVAL"
	_menu_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu_title_label.add_theme_font_size_override("font_size", 26)
	_menu_title_label.add_theme_color_override("font_color", Color(0.95, 0.85, 0.35))
	vbox.add_child(_menu_title_label)

	# 1. Level Selection Header & Grid
	var lvl_hdr := Label.new()
	lvl_hdr.text = "ВЫБЕРИТЕ УРОВЕНЬ:"
	lvl_hdr.add_theme_font_size_override("font_size", 15)
	lvl_hdr.add_theme_color_override("font_color", Color(0.6, 0.85, 1.0))
	vbox.add_child(lvl_hdr)

	var lvl_grid := GridContainer.new()
	lvl_grid.columns = 2
	lvl_grid.add_theme_constant_override("h_separation", 12)
	lvl_grid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(lvl_grid)

	_level_buttons.clear()
	for lvl in GameConfig.get_all_levels():
		var btn := Button.new()
		btn.text = lvl["name"]
		btn.custom_minimum_size = Vector2(345, 44)
		btn.add_theme_font_size_override("font_size", 15)
		btn.pressed.connect(_on_select_level.bind(int(lvl["id"])))
		lvl_grid.add_child(btn)
		_level_buttons.append(btn)

	_level_desc_label = Label.new()
	_level_desc_label.add_theme_font_size_override("font_size", 13)
	_level_desc_label.add_theme_color_override("font_color", Color(0.82, 0.88, 0.95))
	vbox.add_child(_level_desc_label)

	# 2. Difficulty Selection Header & Row
	var diff_hdr := Label.new()
	diff_hdr.text = "СЛОЖНОСТЬ:"
	diff_hdr.add_theme_font_size_override("font_size", 15)
	diff_hdr.add_theme_color_override("font_color", Color(1.0, 0.65, 0.35))
	vbox.add_child(diff_hdr)

	var diff_hbox := HBoxContainer.new()
	diff_hbox.add_theme_constant_override("separation", 10)
	vbox.add_child(diff_hbox)

	_diff_buttons.clear()
	for d in GameConfig.get_all_difficulties():
		var dbtn := Button.new()
		dbtn.text = d["name"]
		dbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dbtn.custom_minimum_size = Vector2(150, 44)
		dbtn.add_theme_font_size_override("font_size", 15)
		dbtn.pressed.connect(_on_select_difficulty.bind(int(d["id"])))
		diff_hbox.add_child(dbtn)
		_diff_buttons.append(dbtn)

	_diff_desc_label = Label.new()
	_diff_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_diff_desc_label.add_theme_font_size_override("font_size", 13)
	vbox.add_child(_diff_desc_label)

	# 3. Controls info
	var controls_lbl := Label.new()
	controls_lbl.text = "Управление: [WASD] Ходьба • [ЛКМ/ПКМ] Стрельба/Прицел • [R] Перезарядка • [E] Лифт/Маяки/Лут • [1-6] Оружие • [ESC] Пауза"
	controls_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls_lbl.add_theme_font_size_override("font_size", 12)
	controls_lbl.add_theme_color_override("font_color", Color(0.65, 0.72, 0.80))
	vbox.add_child(controls_lbl)

	# 4. Action Buttons
	var act_hbox := HBoxContainer.new()
	act_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	act_hbox.add_theme_constant_override("separation", 16)
	vbox.add_child(act_hbox)

	_resume_btn = Button.new()
	_resume_btn.text = "▶ ПРОДОЛЖИТЬ ИГРУ"
	_resume_btn.custom_minimum_size = Vector2(220, 48)
	_resume_btn.add_theme_font_size_override("font_size", 16)
	_resume_btn.visible = false
	_resume_btn.pressed.connect(_on_resume_pressed)
	act_hbox.add_child(_resume_btn)

	_start_btn = Button.new()
	_start_btn.text = "🚀 НАЧАТЬ ВЫЖИВАНИЕ"
	_start_btn.custom_minimum_size = Vector2(260, 48)
	_start_btn.add_theme_font_size_override("font_size", 17)
	_start_btn.pressed.connect(_on_start_pressed)
	act_hbox.add_child(_start_btn)

	_refresh_menu_highlights()


func _refresh_menu_highlights() -> void:
	var levels := GameConfig.get_all_levels()
	for i in range(_level_buttons.size()):
		var selected: bool = (i == GameConfig.selected_level)
		var b := _level_buttons[i]
		b.text = ("✅ " if selected else "") + levels[i]["name"]
		b.modulate = Color(0.75, 0.95, 1.0) if selected else Color(0.78, 0.78, 0.82)

	var sel_lvl := GameConfig.get_level_data()
	if _level_desc_label:
		_level_desc_label.text = "📍 " + sel_lvl["subtitle"] + " | Точка эвакуации: " + sel_lvl["tower_name"]

	var diffs := GameConfig.get_all_difficulties()
	for i in range(_diff_buttons.size()):
		var selected: bool = (i == GameConfig.selected_difficulty)
		var b := _diff_buttons[i]
		b.text = ("★ " if selected else "") + diffs[i]["name"]
		b.modulate = (diffs[i]["color"] as Color) if selected else Color(0.72, 0.72, 0.76)

	var sel_diff := GameConfig.get_difficulty_data()
	if _diff_desc_label:
		_diff_desc_label.add_theme_color_override("font_color", sel_diff["color"])
		_diff_desc_label.text = "⚔ %s — %s  |  ХП игрока: %d  •  Хил за убийство: +%d / +%d (хедшот)" % [
			sel_diff["name"], sel_diff["desc"], int(sel_diff["player_max_hp"]), int(sel_diff["kill_heal_base"]), int(sel_diff["kill_heal_headshot"])
		]


func _on_select_level(lvl_id: int) -> void:
	GameConfig.selected_level = lvl_id
	_refresh_menu_highlights()


func _on_select_difficulty(diff_id: int) -> void:
	GameConfig.selected_difficulty = diff_id
	_refresh_menu_highlights()


func _open_main_menu(is_pause: bool) -> void:
	_is_paused = true
	if is_instance_valid(_player):
		_player.set_gameplay_paused(true)
	if _menu_layer:
		_menu_layer.visible = true
	if _hud_layer:
		_hud_layer.visible = false
	if _resume_btn:
		_resume_btn.visible = is_pause
	if _start_btn:
		_start_btn.text = "🔄 ЗАПУСТИТЬ С ВЫБРАННЫМИ" if is_pause else "🚀 НАЧАТЬ ВЫЖИВАНИЕ"
	if _menu_title_label:
		_menu_title_label.text = "⏸ ПАУЗА — ВЫБОР УРОВНЯ И СЛОЖНОСТИ" if is_pause else "🗽 NEW YORK ZOMBIE SURVIVAL"
	if not is_pause:
		_game_state = GameState.MENU
		if is_instance_valid(_menu_cam):
			_menu_cam.current = true
	_refresh_menu_highlights()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _toggle_pause_menu() -> void:
	if _is_paused:
		_on_resume_pressed()
	else:
		_prev_active_state = _game_state
		_open_main_menu(true)


func _on_resume_pressed() -> void:
	_is_paused = false
	if _menu_layer:
		_menu_layer.visible = false
	if _hud_layer:
		_hud_layer.visible = true
	if is_instance_valid(_player):
		_player.set_gameplay_paused(false)
		var cam := _player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
		if cam:
			cam.current = true
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _on_start_pressed() -> void:
	var new_lvl_id: int = GameConfig.selected_level
	_level_data = GameConfig.get_level_data(new_lvl_id)
	_diff_data = GameConfig.get_difficulty_data(GameConfig.selected_difficulty)

	if new_lvl_id != _built_level_id or _game_state != GameState.MENU:
		_clear_dynamic_world_items()
		if is_instance_valid(_city):
			_city.rebuild_for_level(_level_data, _sound_synth)
			_built_level_id = new_lvl_id
			_sync_city_references()
		_apply_environment_for_level(_level_data)
		_spawn_player()
		_setup_beacons()
		_setup_loot_pickups()
	else:
		_sync_city_references()
		_player.apply_difficulty(_diff_data)

	_start_gameplay_session()


func _start_gameplay_session() -> void:
	_is_paused = false
	_zombies_killed = 0
	_headshots_count = 0
	_player_score = 0
	_game_time = 0.0
	_rooftop_stand_timer = float(_diff_data.get("stand_duration", 60.0))
	_game_state = GameState.EXPLORING_BEACONS

	if _menu_layer:
		_menu_layer.visible = false
	if _hud_layer:
		_hud_layer.visible = true
	if _end_panel:
		_end_panel.visible = false
	if is_instance_valid(_player):
		_player.set_gameplay_paused(false)
		var cam := _player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
		if cam:
			cam.current = true

	if _diff_badge_label:
		_diff_badge_label.text = "%s  •  Сложность: %s" % [_level_data["name"], _diff_data["name"]]
		_diff_badge_label.add_theme_color_override("font_color", _diff_data["color"])

	_update_objective_text()
	_update_stats_label()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


# ---------------------------------------------------------------------------
# Radar & HUD Setup
# ---------------------------------------------------------------------------

func _update_radar() -> void:
	if _radar_rect and is_instance_valid(_player):
		_radar_rect.queue_redraw()


func _draw_radar_canvas(canvas: Control) -> void:
	if not is_instance_valid(_player):
		return

	var center := canvas.size * 0.5
	var radar_radius: float = center.x - 4.0
	var scan_range: float = 65.0

	canvas.draw_circle(center, radar_radius, Color(0.04, 0.08, 0.06, 0.82))
	canvas.draw_arc(center, radar_radius, 0.0, TAU, 32, Color(0.1, 0.7, 0.3, 0.8), 2.0)
	canvas.draw_arc(center, radar_radius * 0.5, 0.0, TAU, 24, Color(0.1, 0.7, 0.3, 0.4), 1.0)
	canvas.draw_line(center - Vector2(radar_radius, 0), center + Vector2(radar_radius, 0), Color(0.1, 0.7, 0.3, 0.3), 1.0)
	canvas.draw_line(center - Vector2(0, radar_radius), center + Vector2(0, radar_radius), Color(0.1, 0.7, 0.3, 0.3), 1.0)

	var p_pos: Vector3 = _player.global_position
	var p_yaw: float = _player.rotation.y

	for z in _active_zombies:
		if is_instance_valid(z) and not z.is_dead:
			var offset: Vector3 = z.global_position - p_pos
			var dist: float = Vector2(offset.x, offset.z).length()
			if dist <= scan_range:
				var local_x: float = offset.x * cos(p_yaw) - offset.z * sin(p_yaw)
				var local_z: float = offset.x * sin(p_yaw) + offset.z * cos(p_yaw)
				var screen_pos: Vector2 = center + Vector2(local_x, local_z) * (radar_radius / scan_range)
				canvas.draw_circle(screen_pos, 3.5, Color(1.0, 0.15, 0.15))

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
		var dir_vec: Vector2 = Vector2(local_x, local_z).normalized() if (absf(local_x) + absf(local_z)) > 0.01 else Vector2.ZERO
		var screen_pos: Vector2 = center + dir_vec * minf(radar_radius - 6.0, dist * (radar_radius / scan_range))
		canvas.draw_circle(screen_pos, 5.5, Color(1.0, 0.85, 0.1))

	canvas.draw_circle(center, 4.0, Color(0.2, 0.9, 1.0))


func _setup_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "ZombieSurvivalHUD"
	add_child(_hud_layer)

	_damage_overlay = ColorRect.new()
	_damage_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_damage_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_damage_overlay.color = Color(1.0, 0.0, 0.0, 0.0)
	_hud_layer.add_child(_damage_overlay)

	_heal_overlay = ColorRect.new()
	_heal_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_heal_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heal_overlay.color = Color(0.1, 0.9, 0.3, 0.0)
	_hud_layer.add_child(_heal_overlay)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	_hud_layer.add_child(margin)

	# Top Left
	var topleft_vbox := VBoxContainer.new()
	topleft_vbox.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	topleft_vbox.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	topleft_vbox.add_theme_constant_override("separation", 6)
	margin.add_child(topleft_vbox)

	_diff_badge_label = Label.new()
	_diff_badge_label.text = "Манхэттен — Сумерки  •  Сложность: СЛОЖНО"
	_diff_badge_label.add_theme_font_size_override("font_size", 13)
	topleft_vbox.add_child(_diff_badge_label)

	var hp_row := HBoxContainer.new()
	hp_row.add_theme_constant_override("separation", 10)
	topleft_vbox.add_child(hp_row)

	var hp_label := Label.new()
	hp_label.text = "❤️ ЗДОРОВЬЕ"
	hp_label.add_theme_font_size_override("font_size", 14)
	hp_row.add_child(hp_label)

	_heal_toast_label = Label.new()
	_heal_toast_label.text = "+10 HP 💚"
	_heal_toast_label.add_theme_font_size_override("font_size", 14)
	_heal_toast_label.add_theme_color_override("font_color", Color(0.25, 1.0, 0.45))
	_heal_toast_label.visible = false
	hp_row.add_child(_heal_toast_label)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(220, 16)
	_hp_bar.value = 100.0
	_hp_bar.show_percentage = false
	var hp_style := StyleBoxFlat.new()
	hp_style.bg_color = Color(0.85, 0.15, 0.15)
	hp_style.set_corner_radius_all(4)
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
	st_style.set_corner_radius_all(3)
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
	wep_bar.text = "[1] M4A1  [2] Дробовик  [3] Glock\n[4] РПГ-7  [5] Миниган  [6] Рельсотрон"
	wep_bar.add_theme_font_size_override("font_size", 12)
	wep_bar.add_theme_color_override("font_color", Color(0.72, 0.85, 0.95))
	topleft_vbox.add_child(wep_bar)

	# Top Center Objective + Boundary Warning
	var center_vbox := VBoxContainer.new()
	center_vbox.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	center_vbox.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	center_vbox.add_theme_constant_override("separation", 8)
	margin.add_child(center_vbox)

	var obj_panel := PanelContainer.new()
	var obj_style := StyleBoxFlat.new()
	obj_style.bg_color = Color(0.05, 0.08, 0.10, 0.85)
	obj_style.border_color = Color(0.2, 0.6, 0.9, 0.8)
	obj_style.set_border_width_all(2)
	obj_style.set_corner_radius_all(6)
	obj_panel.add_theme_stylebox_override("panel", obj_style)
	center_vbox.add_child(obj_panel)

	var obj_margin := MarginContainer.new()
	obj_margin.add_theme_constant_override("margin_left", 16)
	obj_margin.add_theme_constant_override("margin_top", 8)
	obj_margin.add_theme_constant_override("margin_right", 16)
	obj_margin.add_theme_constant_override("margin_bottom", 8)
	obj_panel.add_child(obj_margin)

	_objective_label = Label.new()
	_objective_label.text = "📍 ЗАДАНИЕ: Активируйте радиомаяки"
	_objective_label.add_theme_font_size_override("font_size", 15)
	_objective_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.6))
	obj_margin.add_child(_objective_label)

	_boundary_label = Label.new()
	_boundary_label.text = "⚠️ ВЫ НА ГРАНИЦЕ КАРАНТИННОЙ ЗОНЫ! ПУТЬ ЗАКРЫТ БАРРИКАДАМИ"
	_boundary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boundary_label.add_theme_font_size_override("font_size", 14)
	_boundary_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.25))
	_boundary_label.visible = false
	center_vbox.add_child(_boundary_label)

	# Top Right Radar
	var topright_vbox := VBoxContainer.new()
	topright_vbox.size_flags_horizontal = Control.SIZE_SHRINK_END
	topright_vbox.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	margin.add_child(topright_vbox)

	var radar_title := Label.new()
	radar_title.text = "РАДАР"
	radar_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	radar_title.add_theme_font_size_override("font_size", 13)
	topright_vbox.add_child(radar_title)

	_radar_rect = Control.new()
	_radar_rect.custom_minimum_size = Vector2(140, 140)
	_radar_rect.draw.connect(_draw_radar_canvas.bind(_radar_rect))
	topright_vbox.add_child(_radar_rect)

	# Center Crosshair, Reload Bar & Interaction
	var center_hud := CenterContainer.new()
	center_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	center_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(center_hud)

	var cross_box := VBoxContainer.new()
	cross_box.alignment = BoxContainer.ALIGNMENT_CENTER
	cross_box.add_theme_constant_override("separation", 6)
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

	_reload_box = VBoxContainer.new()
	_reload_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_reload_box.visible = false
	cross_box.add_child(_reload_box)

	_reload_label = Label.new()
	_reload_label.text = "ПЕРЕЗАРЯДКА..."
	_reload_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reload_label.add_theme_font_size_override("font_size", 13)
	_reload_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	_reload_box.add_child(_reload_label)

	_reload_bar = ProgressBar.new()
	_reload_bar.custom_minimum_size = Vector2(140, 8)
	_reload_bar.show_percentage = false
	var rl_style := StyleBoxFlat.new()
	rl_style.bg_color = Color(1.0, 0.75, 0.15)
	rl_style.set_corner_radius_all(3)
	_reload_bar.add_theme_stylebox_override("fill", rl_style)
	_reload_box.add_child(_reload_bar)

	_interaction_label = Label.new()
	_interaction_label.text = "⚡ Нажмите [E]"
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
	_stats_label.text = "Убито зомби: 0 | Счёт: 0"
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stats_label.add_theme_font_size_override("font_size", 13)
	botright_vbox.add_child(_stats_label)

	# End Screen
	_end_panel = PanelContainer.new()
	_end_panel.set_anchors_preset(Control.PRESET_CENTER)
	_end_panel.visible = false
	var end_style := StyleBoxFlat.new()
	end_style.bg_color = Color(0.04, 0.05, 0.06, 0.95)
	end_style.border_color = Color(0.3, 0.5, 0.8)
	end_style.set_border_width_all(3)
	end_style.set_corner_radius_all(12)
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
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_font_size_override("font_size", 24)
	ep_vbox.add_child(_end_title)

	_end_stats = Label.new()
	_end_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_stats.add_theme_font_size_override("font_size", 16)
	ep_vbox.add_child(_end_stats)


func _update_objective_text() -> void:
	if not _objective_label:
		return

	match _game_state:
		GameState.EXPLORING_BEACONS:
			_objective_label.text = "📍 ЗАДАНИЕ: Активируйте радиомаяки (%d/%d) — заходите в дома за лутом!" % [_beacons_activated, _total_beacons]
		GameState.READY_FOR_ELEVATOR:
			_objective_label.text = "🚨 МАЯКИ АКТИВНЫ! Войдите в лобби %s и поднимитесь на лифте (жёлтая метка)" % _level_data.get("tower_name", "Эмпайр-стейт")
		GameState.ROOFTOP_STAND:
			var mins: int = int(_rooftop_stand_timer / 60.0)
			var secs: int = int(fmod(_rooftop_stand_timer, 60.0))
			_objective_label.text = "🚁 ОБОРОНЯЙТЕ КРЫШУ! Зомби лезут по стенам! Вертолёт через: %02d:%02d" % [mins, secs]
		GameState.HELI_ARRIVED:
			_objective_label.text = "🏆 ВЕРТОЛЁТ ПРИБЫЛ! Нажмите [E] у площадки чтобы эвакуироваться!"


func _update_stats_label() -> void:
	if _stats_label:
		_stats_label.text = "Убито зомби: %d | Хедшоты: %d | Счёт: %d\n[1-6] Оружие | [R] Перезарядка | [E] Лифт/Лут | [ESC] Меню уровней" % [
			_zombies_killed, _headshots_count, _player_score
		]
