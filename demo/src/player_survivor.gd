extends CharacterBody3D
class_name PlayerSurvivor

## 3rd Person Tactical Survivor Player Character
## Features:
## - High-detail 3D Rigged & Animated Soldier model (Soldier.glb)
## - Natural forward orientation, smooth tactical locomotion & strafing
## - Direction-aware movement rotation with instantaneous aim-lock on RMB/LMB
## - Accurate weapon holding with tactical ADS shoulder raise & vertical torso aiming
## - Real 3D downloaded weapons (M4A1 Carbine, Remington 870, Glock 19, RPG-7, Minigun, Railgun)
## - Pinpoint raycast & projectile combat with 3D glowing luminous bullet tracers
## - Physical 3D ejected brass shell casings with gravity and bounce
## - Dynamic weapon recoil kickback, muzzle flash, and screen shake
## - True physics movement: smooth acceleration, inertia, momentum, and jump physics

signal stats_changed(hp: float, max_hp: float, stamina: float, max_stamina: float)
signal ammo_changed(weapon_name: String, current_clip: int, max_clip: int, reserve: int)
signal weapon_switched(weapon_name: String)
signal player_died()
signal hit_target(is_headshot: bool)
signal interaction_available(prompt: String)
signal reload_progress_changed(is_reloading: bool, progress: float, stage_text: String)
signal healed_on_kill(amount: float)
signal near_world_boundary(is_near: bool)

enum WeaponType { RIFLE, SHOTGUN, PISTOL, RPG, MINIGUN, RAILGUN }

const RocketProjectileScript = preload("res://demo/src/rocket_projectile.gd")

# Movement Settings
@export var walk_speed: float = 5.2
@export var sprint_speed: float = 9.5
@export var aim_walk_speed: float = 3.2
@export var fly_speed: float = 40.0
@export var fly_sprint_speed: float = 120.0
@export var jump_velocity: float = 8.2
@export var mouse_sensitivity: float = 0.0022
@export var max_hp: float = 100.0
@export var max_stamina: float = 100.0

# Current State
var current_hp: float = 100.0
var current_stamina: float = 100.0
var is_aiming: bool = false
var is_reloading: bool = false
var is_dead: bool = false
var is_fly_mode: bool = false
var current_weapon: WeaponType = WeaponType.RIFLE

# Weapon Data
class WeaponStats:
	var name: String
	var damage: float
	var fire_rate: float
	var mag_size: int
	var clip_ammo: int
	var reserve_ammo: int
	var reload_time: float
	var is_auto: bool
	var pellets: int = 1
	var spread: float = 0.0

var _weapons: Dictionary = {}
var _shoot_timer: float = 0.0
var _reload_timer: float = 0.0
var _reload_duration: float = 2.0
var _reload_progress: float = 0.0
var _reload_blend: float = 0.0
var _reload_was_empty: bool = false
var _reload_stage_done: int = 0
var _shotgun_shell_timer: float = 0.0
var _shotgun_finishing_pump: bool = false
var _shotgun_pump_timer: float = 0.0
var _reload_hand_prop: MeshInstance3D = null
var _reload_shell_prop: MeshInstance3D = null
var _reload_rocket_prop: Node3D = null
var gameplay_paused: bool = false
var world_bounds: Rect2 = Rect2(-268.0, -198.0, 510.0, 376.0)
var _was_near_boundary: bool = false

# Camera & Rig
@onready var _camera_pivot: Node3D = $CameraPivot
@onready var _camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var _spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var _flashlight: SpotLight3D = $CameraPivot/SpringArm3D/Camera3D/Flashlight
@onready var _muzzle_light: OmniLight3D = $CharacterMesh/GunAnchor/MuzzleLight
@onready var _gun_anchor: Node3D = $CharacterMesh/GunAnchor
@onready var _character_mesh: Node3D = $CharacterMesh

var _camera_rot_x: float = 0.0
var _camera_rot_y: float = 0.0
var _recoil_offset_x: float = 0.0
var _gun_recoil_z: float = 0.0
var _gun_recoil_pitch: float = 0.0

# Realistic Soldier 3D Model & Bones
var _soldier_node: Node3D = null
var _skeleton: Skeleton3D = null
var _anim_player: AnimationPlayer = null
var _current_anim: String = ""
var _right_hand_attach: BoneAttachment3D = null
var _left_hand_attach: BoneAttachment3D = null
var _minigun_rotor: Node3D = null
var _ik_modifier: SkeletonModifier3D = null
var _current_aim_target: Vector3 = Vector3.ZERO
var _aim_blend: float = 0.0

# Bone Indices
var _bone_spine: int = -1
var _bone_spine2: int = -1
var _bone_r_shoulder: int = -1
var _bone_r_arm: int = -1
var _bone_r_forearm: int = -1
var _bone_r_hand: int = -1
var _bone_l_shoulder: int = -1
var _bone_l_arm: int = -1
var _bone_l_forearm: int = -1
var _bone_l_hand: int = -1

# Cached Effect Meshes & Materials (prevents per-shot allocation lag)
static var _tracer_mesh: CylinderMesh = null
static var _tracer_mat_normal: StandardMaterial3D = null
static var _tracer_mat_minigun: StandardMaterial3D = null
static var _casing_mesh_rifle: CylinderMesh = null
static var _casing_mesh_shotgun: CylinderMesh = null
static var _casing_mat_brass: StandardMaterial3D = null
static var _casing_mat_red: StandardMaterial3D = null
static var _spark_mesh: SphereMesh = null
static var _spark_mat: StandardMaterial3D = null

class TacticalWeaponIKModifier extends SkeletonModifier3D:
	var owner_player: PlayerSurvivor
	var l1_r: float = 23.16
	var l2_r: float = 24.14
	var l1_l: float = 23.16
	var l2_l: float = 24.07

	func _process_modification() -> void:
		if not is_instance_valid(owner_player):
			return
		var sk: Skeleton3D = get_skeleton()
		if not is_instance_valid(sk) or not sk.is_inside_tree():
			return
		owner_player._apply_procedural_weapon_ik(sk, l1_r, l2_r, l1_l, l2_l)

# Sound Synth Reference
var _sound_synth: Node = null
var _sky3d: Node = null

# Visual Tracer Nodes
var _tracers_root: Node3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("player")
	floor_max_angle = deg_to_rad(55.0)
	floor_snap_length = 0.25
	_rng.randomize()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	current_hp = max_hp
	current_stamina = max_stamina

	_build_realistic_soldier()
	_init_weapons()
	_update_gun_mesh()

	_tracers_root = Node3D.new()
	_tracers_root.name = "TracersRoot"
	add_child(_tracers_root)

	_sky3d = get_node_or_null("../../Sky3D")
	if _sky3d == null:
		_sky3d = get_node_or_null("../Sky3D")

	_emit_ui_updates()


func _build_realistic_soldier() -> void:
	# Clear old primitive boxes
	if _character_mesh:
		for c in _character_mesh.get_children():
			if c.name in ["Torso", "Head"]:
				c.queue_free()

	var soldier_res = load("res://demo/assets/models/player/Soldier.glb")
	if soldier_res:
		_soldier_node = soldier_res.instantiate()
		_soldier_node.name = "RealisticSoldier"
		# Face directly forward (-Z in Godot coordinates)!
		_soldier_node.rotation_degrees.y = 0.0
		_character_mesh.add_child(_soldier_node)

		_skeleton = _soldier_node.find_child("Skeleton3D", true, false) as Skeleton3D
		if _skeleton:
			_bone_spine = _skeleton.find_bone("mixamorig_Spine1")
			_bone_spine2 = _skeleton.find_bone("mixamorig_Spine2")
			_bone_r_shoulder = _skeleton.find_bone("mixamorig_RightShoulder")
			_bone_r_arm = _skeleton.find_bone("mixamorig_RightArm")
			_bone_r_forearm = _skeleton.find_bone("mixamorig_RightForeArm")
			_bone_r_hand = _skeleton.find_bone("mixamorig_RightHand")
			_bone_l_shoulder = _skeleton.find_bone("mixamorig_LeftShoulder")
			_bone_l_arm = _skeleton.find_bone("mixamorig_LeftArm")
			_bone_l_forearm = _skeleton.find_bone("mixamorig_LeftForeArm")
			_bone_l_hand = _skeleton.find_bone("mixamorig_LeftHand")

			# Right & Left Hand Attachments for debug / exact anchoring
			_right_hand_attach = BoneAttachment3D.new()
			_right_hand_attach.name = "RightHandGunAttachment"
			_right_hand_attach.bone_name = "mixamorig_RightHand"
			_skeleton.add_child(_right_hand_attach)

			_left_hand_attach = BoneAttachment3D.new()
			_left_hand_attach.name = "LeftHandGunAttachment"
			_left_hand_attach.bone_name = "mixamorig_LeftHand"
			_skeleton.add_child(_left_hand_attach)

			# Procedural Two-Handed Weapon IK Modifier (runs directly after AnimationPlayer every frame)
			var ik := TacticalWeaponIKModifier.new()
			ik.name = "TacticalWeaponIK"
			ik.owner_player = self
			if _bone_r_arm >= 0 and _bone_r_forearm >= 0 and _bone_r_hand >= 0:
				var p_ra: Vector3 = _skeleton.get_bone_global_rest(_bone_r_arm).origin
				var p_rf: Vector3 = _skeleton.get_bone_global_rest(_bone_r_forearm).origin
				var p_rh: Vector3 = _skeleton.get_bone_global_rest(_bone_r_hand).origin
				ik.l1_r = p_ra.distance_to(p_rf)
				ik.l2_r = p_rf.distance_to(p_rh)
			if _bone_l_arm >= 0 and _bone_l_forearm >= 0 and _bone_l_hand >= 0:
				var p_la: Vector3 = _skeleton.get_bone_global_rest(_bone_l_arm).origin
				var p_lf: Vector3 = _skeleton.get_bone_global_rest(_bone_l_forearm).origin
				var p_lh: Vector3 = _skeleton.get_bone_global_rest(_bone_l_hand).origin
				ik.l1_l = p_la.distance_to(p_lf)
				ik.l2_l = p_lf.distance_to(p_lh)
			_skeleton.add_child(ik)
			_ik_modifier = ik

		_anim_player = _soldier_node.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if _anim_player:
			for anim_name in _anim_player.get_animation_list():
				var anim = _anim_player.get_animation(anim_name).duplicate()
				# Strip upper-body arm/shoulder/spine1+ tracks so legs walk naturally while upper torso & arms hold weapon properly
				for t in range(anim.get_track_count() - 1, -1, -1):
					var p_str = str(anim.track_get_path(t))
					if "Arm" in p_str or "Hand" in p_str or "Shoulder" in p_str or "Spine1" in p_str or "Spine2" in p_str:
						anim.remove_track(t)
				anim.loop_mode = Animation.LOOP_LINEAR
				var anim_lib = _anim_player.get_animation_library("")
				anim_lib.add_animation(anim_name, anim)
			_anim_player.play("Idle")
			_current_anim = "Idle"

		if _skeleton:
			_apply_curled_finger_grip_poses()


func _apply_curled_finger_grip_poses() -> void:
	if not _skeleton:
		return
	# Right hand: index finger rests lightly on trigger, middle/ring/pinky grip pistol handle
	var right_curls: Dictionary = {
		"mixamorig_RightHandThumb1": Vector3(-0.35, 0.10, 0.45),
		"mixamorig_RightHandThumb2": Vector3(-0.20, 0.0, 0.45),
		"mixamorig_RightHandThumb3": Vector3(0.0, 0.0, 0.35),
		"mixamorig_RightHandIndex1": Vector3(0.0, 0.0, 0.45),
		"mixamorig_RightHandIndex2": Vector3(0.0, 0.0, 0.85),
		"mixamorig_RightHandIndex3": Vector3(0.0, 0.0, 0.65),
		"mixamorig_RightHandMiddle1": Vector3(0.0, 0.0, 0.95),
		"mixamorig_RightHandMiddle2": Vector3(0.0, 0.0, 1.10),
		"mixamorig_RightHandMiddle3": Vector3(0.0, 0.0, 0.75),
		"mixamorig_RightHandRing1": Vector3(0.0, 0.0, 0.95),
		"mixamorig_RightHandRing2": Vector3(0.0, 0.0, 1.10),
		"mixamorig_RightHandRing3": Vector3(0.0, 0.0, 0.75),
		"mixamorig_RightHandPinky1": Vector3(0.0, 0.0, 0.95),
		"mixamorig_RightHandPinky2": Vector3(0.0, 0.0, 1.05),
	}
	# Left hand: cupped cradle grip wrapping gently up around handguard / foregrip
	var left_curls: Dictionary = {
		"mixamorig_LeftHandThumb1": Vector3(0.25, 0.0, 0.30),
		"mixamorig_LeftHandThumb2": Vector3(0.15, 0.0, 0.35),
		"mixamorig_LeftHandIndex1": Vector3(0.0, 0.0, 0.65),
		"mixamorig_LeftHandIndex2": Vector3(0.0, 0.0, 0.75),
		"mixamorig_LeftHandIndex3": Vector3(0.0, 0.0, 0.50),
		"mixamorig_LeftHandMiddle1": Vector3(0.0, 0.0, 0.72),
		"mixamorig_LeftHandMiddle2": Vector3(0.0, 0.0, 0.80),
		"mixamorig_LeftHandMiddle3": Vector3(0.0, 0.0, 0.55),
		"mixamorig_LeftHandRing1": Vector3(0.0, 0.0, 0.75),
		"mixamorig_LeftHandRing2": Vector3(0.0, 0.0, 0.85),
		"mixamorig_LeftHandRing3": Vector3(0.0, 0.0, 0.55),
		"mixamorig_LeftHandPinky1": Vector3(0.0, 0.0, 0.78),
		"mixamorig_LeftHandPinky2": Vector3(0.0, 0.0, 0.85),
	}
	for bname in right_curls.keys():
		var idx: int = _skeleton.find_bone(bname)
		if idx >= 0:
			_skeleton.set_bone_pose_rotation(idx, Quaternion.from_euler(right_curls[bname]))
	for bname in left_curls.keys():
		var idx: int = _skeleton.find_bone(bname)
		if idx >= 0:
			_skeleton.set_bone_pose_rotation(idx, Quaternion.from_euler(left_curls[bname]))


func set_sound_synth(synth: Node) -> void:
	_sound_synth = synth


func _init_weapons() -> void:
	# 1. M4A1 Assault Rifle
	var rifle := WeaponStats.new()
	rifle.name = "M4A1 РАЙФЛ"
	rifle.damage = 32.0
	rifle.fire_rate = 0.10
	rifle.mag_size = 30
	rifle.clip_ammo = 30
	rifle.reserve_ammo = 180
	rifle.reload_time = 2.0
	rifle.is_auto = true
	rifle.pellets = 1
	rifle.spread = 0.018
	_weapons[WeaponType.RIFLE] = rifle

	# 2. Remington 870 Shotgun
	var shotgun := WeaponStats.new()
	shotgun.name = "ДРОБОВИК 870"
	shotgun.damage = 25.0
	shotgun.fire_rate = 0.70
	shotgun.mag_size = 8
	shotgun.clip_ammo = 8
	shotgun.reserve_ammo = 48
	shotgun.reload_time = 2.6
	shotgun.is_auto = false
	shotgun.pellets = 8
	shotgun.spread = 0.062
	_weapons[WeaponType.SHOTGUN] = shotgun

	# 3. Glock 19 Pistol
	var pistol := WeaponStats.new()
	pistol.name = "GLOCK 19"
	pistol.damage = 38.0
	pistol.fire_rate = 0.18
	pistol.mag_size = 15
	pistol.clip_ammo = 15
	pistol.reserve_ammo = 999
	pistol.reload_time = 1.4
	pistol.is_auto = false
	pistol.pellets = 1
	pistol.spread = 0.012
	_weapons[WeaponType.PISTOL] = pistol

	# 4. RPG-7 Rocket Launcher (SUPER WEAPON)
	var rpg := WeaponStats.new()
	rpg.name = "РПГ-7 ДЕВАСТАТОР"
	rpg.damage = 380.0
	rpg.fire_rate = 1.10
	rpg.mag_size = 1
	rpg.clip_ammo = 1
	rpg.reserve_ammo = 16
	rpg.reload_time = 2.8
	rpg.is_auto = false
	rpg.pellets = 1
	rpg.spread = 0.004
	_weapons[WeaponType.RPG] = rpg

	# 5. M134 Vulcan Minigun (SUPER WEAPON)
	var minigun := WeaponStats.new()
	minigun.name = "M134 ВУЛКАН МИНИГАН"
	minigun.damage = 36.0
	minigun.fire_rate = 0.055
	minigun.mag_size = 200
	minigun.clip_ammo = 200
	minigun.reserve_ammo = 600
	minigun.reload_time = 3.8
	minigun.is_auto = true
	minigun.pellets = 1
	minigun.spread = 0.035
	_weapons[WeaponType.MINIGUN] = minigun

	# 6. Plasma Railgun (SUPER WEAPON)
	var railgun := WeaponStats.new()
	railgun.name = "ПЛАЗМЕННЫЙ РЕЛЬСОТРОН"
	railgun.damage = 480.0
	railgun.fire_rate = 0.75
	railgun.mag_size = 6
	railgun.clip_ammo = 6
	railgun.reserve_ammo = 30
	railgun.reload_time = 2.4
	railgun.is_auto = false
	railgun.pellets = 1
	railgun.spread = 0.001
	_weapons[WeaponType.RAILGUN] = railgun


func set_gameplay_paused(paused: bool) -> void:
	gameplay_paused = paused
	if paused:
		is_aiming = false
		velocity.x = 0.0
		velocity.z = 0.0


func set_world_bounds(bounds: Rect2) -> void:
	world_bounds = bounds


func apply_difficulty(diff_data: Dictionary) -> void:
	max_hp = float(diff_data.get("player_max_hp", 100.0))
	current_hp = max_hp
	var ammo_mult: float = float(diff_data.get("ammo_mult", 1.0))
	for w_key in _weapons.keys():
		var w: WeaponStats = _weapons[w_key]
		if w.reserve_ammo < 900:
			w.reserve_ammo = maxi(w.mag_size, int(round(float(w.reserve_ammo) * ammo_mult)))
	_emit_ui_updates()


func _input(event: InputEvent) -> void:
	if gameplay_paused:
		return

	# Click anywhere to immediately recapture mouse
	if event is InputEventMouseButton and event.pressed:
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			get_viewport().set_input_as_handled()
			return

	if is_dead:
		return

	# Mouse Look
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var sens := mouse_sensitivity * (0.6 if is_aiming else 1.0)
		_camera_rot_y -= event.relative.x * sens
		_camera_rot_x -= event.relative.y * sens
		_camera_rot_x = clampf(_camera_rot_x, -deg_to_rad(80), deg_to_rad(80))

		rotation.y = _camera_rot_y
		if _camera_pivot:
			_camera_pivot.rotation.x = _camera_rot_x
		return

	# Weapon Wheel
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			if is_fly_mode:
				fly_speed = clampf(fly_speed + 5.0, 5.0, 250.0)
				fly_sprint_speed = fly_speed * 3.0
			else:
				_cycle_weapon(1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if is_fly_mode:
				fly_speed = clampf(fly_speed - 5.0, 5.0, 250.0)
				fly_sprint_speed = fly_speed * 3.0
			else:
				_cycle_weapon(-1)

	# Hotkeys (supports both EN and non-EN layouts via physical_keycode)
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: Key = event.keycode
		var pkc: Key = event.physical_keycode
		if kc == KEY_V or pkc == KEY_V:
			_toggle_flight_mode()
		elif kc == KEY_1 or pkc == KEY_1:
			if not is_fly_mode: _switch_weapon(WeaponType.RIFLE)
		elif kc == KEY_2 or pkc == KEY_2:
			if not is_fly_mode: _switch_weapon(WeaponType.SHOTGUN)
		elif kc == KEY_3 or pkc == KEY_3:
			if not is_fly_mode: _switch_weapon(WeaponType.PISTOL)
		elif kc == KEY_4 or pkc == KEY_4:
			if not is_fly_mode: _switch_weapon(WeaponType.RPG)
		elif kc == KEY_5 or pkc == KEY_5:
			if not is_fly_mode: _switch_weapon(WeaponType.MINIGUN)
		elif kc == KEY_6 or pkc == KEY_6:
			if not is_fly_mode: _switch_weapon(WeaponType.RAILGUN)
		elif kc == KEY_R or pkc == KEY_R:
			_start_reload()
		elif kc == KEY_F or pkc == KEY_F:
			if _flashlight:
				_flashlight.visible = not _flashlight.visible


func _toggle_flight_mode() -> void:
	is_fly_mode = not is_fly_mode
	if is_fly_mode:
		velocity = Vector3.ZERO
		collision_mask = 0
		if _character_mesh:
			_character_mesh.visible = false
	else:
		collision_mask = 9
		if _character_mesh:
			_character_mesh.visible = true


func _physics_process(delta: float) -> void:
	if is_dead or gameplay_paused:
		return

	if is_fly_mode:
		_process_fly_mode(delta)
		_enforce_world_bounds()
		return

	_shoot_timer = maxf(0.0, _shoot_timer - delta)

	# Aiming (RMB) - disabled while reloading for realistic weapon handling
	is_aiming = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not is_reloading
	_aim_blend = lerpf(_aim_blend, 1.0 if is_aiming else 0.0, delta * 14.0)
	_reload_blend = lerpf(_reload_blend, 1.0 if is_reloading else 0.0, delta * 11.0)
	if _camera and _spring_arm:
		var target_fov: float = 50.0 if is_aiming else 75.0
		_camera.fov = lerpf(_camera.fov, target_fov, delta * 12.0)
		var target_arm_len: float = 1.55 if is_aiming else 2.4
		_spring_arm.spring_length = lerpf(_spring_arm.spring_length, target_arm_len, delta * 10.0)

	# Realistic Multi-Stage Reloading
	if is_reloading:
		_process_realistic_reload(delta)

	# Movement & Animation
	_process_movement(delta)
	_enforce_world_bounds()
	_update_soldier_animation(delta)

	# Query crosshair 3D point inside physics step (safe for direct_space_state)
	_current_aim_target = _get_crosshair_target_point()

	# Stamina regeneration (only emit signal when stamina actually changes)
	if not _key_down(KEY_SHIFT) and current_stamina < max_stamina:
		current_stamina = minf(max_stamina, current_stamina + 20.0 * delta)
		stats_changed.emit(current_hp, max_hp, current_stamina, max_stamina)

	# Handle shooting on left mouse (can interrupt shotgun reload if shell loaded)
	if not is_fly_mode and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		if is_reloading and current_weapon == WeaponType.SHOTGUN and not _shotgun_finishing_pump and (_weapons[WeaponType.SHOTGUN] as WeaponStats).clip_ammo > 0:
			_cancel_shotgun_reload_and_fire()
		elif _shoot_timer <= 0.0:
			_shoot_current_weapon()

	# Camera Recoil recovery
	_camera_rot_x = lerpf(_camera_rot_x, _camera_rot_x - _recoil_offset_x, delta * 8.0)
	_recoil_offset_x = lerpf(_recoil_offset_x, 0.0, delta * 10.0)

	# Gun Kick Recoil recovery
	_gun_recoil_z = lerpf(_gun_recoil_z, 0.0, delta * 14.0)
	_gun_recoil_pitch = lerpf(_gun_recoil_pitch, 0.0, delta * 14.0)


func _get_weapon_hold_spec() -> Dictionary:
	# Offsets are in chest/shoulder space relative to midpoint between shoulders (+X=Right, +Y=Up, -Z=Forward)
	# r_grip & l_grip are in _gun_anchor local space!
	match current_weapon:
		WeaponType.SHOTGUN:
			return {
				"hip_offset": Vector3(0.11, -0.15, -0.22),
				"ads_offset": Vector3(0.08, -0.07, -0.24),
				"r_grip": Vector3(0.0, -0.01, 0.01),
				"l_grip": Vector3(0.0, -0.01, -0.21),
				"r_pole": Vector3(0.55, -0.75, 0.45),
				"l_pole": Vector3(-0.60, -0.75, 0.25),
				"muzzle": Vector3(0.0, 0.05, -0.58)
			}
		WeaponType.PISTOL:
			return {
				"hip_offset": Vector3(0.06, -0.10, -0.30),
				"ads_offset": Vector3(0.05, -0.04, -0.33),
				"r_grip": Vector3(0.0, -0.01, 0.01),
				"l_grip": Vector3(-0.025, -0.02, 0.025),
				"r_pole": Vector3(0.50, -0.80, 0.40),
				"l_pole": Vector3(-0.50, -0.80, 0.40),
				"muzzle": Vector3(0.0, 0.05, -0.18)
			}
		WeaponType.RPG:
			return {
				"hip_offset": Vector3(0.16, 0.04, -0.18),
				"ads_offset": Vector3(0.15, 0.06, -0.20),
				"r_grip": Vector3(0.0, -0.02, -0.02),
				"l_grip": Vector3(-0.02, -0.01, -0.17),
				"r_pole": Vector3(0.65, -0.75, 0.35),
				"l_pole": Vector3(-0.55, -0.80, 0.25),
				"muzzle": Vector3(0.0, 0.06, -0.70)
			}
		WeaponType.MINIGUN:
			return {
				"hip_offset": Vector3(0.14, -0.36, -0.22),
				"ads_offset": Vector3(0.12, -0.32, -0.24),
				"r_grip": Vector3(0.0, 0.13, 0.07),
				"l_grip": Vector3(-0.08, 0.16, -0.14),
				"r_pole": Vector3(0.60, -0.60, 0.55),
				"l_pole": Vector3(-0.65, -0.65, 0.30),
				"muzzle": Vector3(0.0, 0.0, -0.98)
			}
		WeaponType.RAILGUN:
			return {
				"hip_offset": Vector3(0.11, -0.15, -0.22),
				"ads_offset": Vector3(0.08, -0.06, -0.24),
				"r_grip": Vector3(0.0, -0.01, 0.01),
				"l_grip": Vector3(0.0, -0.01, -0.19),
				"r_pole": Vector3(0.55, -0.75, 0.45),
				"l_pole": Vector3(-0.60, -0.75, 0.25),
				"muzzle": Vector3(0.0, 0.055, -0.84)
			}
		_:
			# WeaponType.RIFLE (M4A1 / Carbine)
			return {
				"hip_offset": Vector3(0.11, -0.15, -0.22),
				"ads_offset": Vector3(0.08, -0.07, -0.24),
				"r_grip": Vector3(0.0, -0.02, 0.02),
				"l_grip": Vector3(0.0, -0.01, -0.19),
				"r_pole": Vector3(0.55, -0.75, 0.45),
				"l_pole": Vector3(-0.60, -0.75, 0.25),
				"muzzle": Vector3(0.0, 0.04, -0.66)
			}


func _apply_procedural_weapon_ik(sk: Skeleton3D, l1_r: float, l2_r: float, l1_l: float, l2_l: float) -> void:
	if not is_instance_valid(_gun_anchor) or not is_instance_valid(_character_mesh):
		return

	var char_basis: Basis = _character_mesh.global_transform.basis.orthonormalized()
	var sk_from_world: Basis = sk.global_transform.basis.orthonormalized().inverse()

	# 1. Align Upper Torso (Spine1 + Spine2) in a clean tactical fighting stance facing aim direction
	if _bone_spine >= 0:
		var spine_parent: int = sk.get_bone_parent(_bone_spine)
		var parent_spine_basis: Basis = sk.get_bone_global_pose(spine_parent).basis.orthonormalized() if spine_parent >= 0 else Basis.IDENTITY
		# Turn chest ~18 deg clockwise so left shoulder leads forward toward target
		var chest_yaw: float = -deg_to_rad(18.0) if current_weapon != WeaponType.PISTOL else -deg_to_rad(6.0)
		var chest_pitch: float = clampf(_camera_rot_x * 0.55, -deg_to_rad(42.0), deg_to_rad(42.0))
		var chest_fwd_w: Vector3 = (char_basis * (Basis(Vector3.UP, chest_yaw) * Basis(Vector3.RIGHT, chest_pitch) * Vector3(0.0, 0.0, -1.0))).normalized()
		var chest_up_w: Vector3 = (char_basis * (Basis(Vector3.UP, chest_yaw) * Basis(Vector3.RIGHT, chest_pitch) * Vector3(0.0, 1.0, 0.0))).normalized()
		var chest_left_w: Vector3 = chest_up_w.cross(chest_fwd_w).normalized()
		chest_up_w = chest_fwd_w.cross(chest_left_w).normalized()
		# Mixamo Spine1 rest world axes: X = Soldier Left, Y = Up, Z = Soldier Forward
		var desired_spine_sk: Basis = sk_from_world * Basis(chest_left_w, chest_up_w, chest_fwd_w)
		sk.set_bone_pose_rotation(_bone_spine, (parent_spine_basis.inverse() * desired_spine_sk).get_rotation_quaternion())

	if _bone_spine2 >= 0:
		sk.set_bone_pose_rotation(_bone_spine2, Quaternion.IDENTITY)
	if _bone_r_shoulder >= 0:
		sk.set_bone_pose_rotation(_bone_r_shoulder, sk.get_bone_rest(_bone_r_shoulder).basis.get_rotation_quaternion())
	if _bone_l_shoulder >= 0:
		sk.set_bone_pose_rotation(_bone_l_shoulder, sk.get_bone_rest(_bone_l_shoulder).basis.get_rotation_quaternion())

	if _bone_r_arm < 0 or _bone_r_forearm < 0 or _bone_l_arm < 0 or _bone_l_forearm < 0:
		return

	# 2. Read live Shoulder positions in world space
	var p_r_sh_sk: Vector3 = sk.get_bone_global_pose(_bone_r_arm).origin
	var p_l_sh_sk: Vector3 = sk.get_bone_global_pose(_bone_l_arm).origin
	var r_sh_w: Vector3 = sk.to_global(p_r_sh_sk)
	var l_sh_w: Vector3 = sk.to_global(p_l_sh_sk)
	var shoulder_mid_w: Vector3 = (r_sh_w + l_sh_w) * 0.5

	# 3. Position _gun_anchor ergonomically in front of right chest / shoulder and aim at crosshair target
	var spec: Dictionary = _get_weapon_hold_spec()
	var hold_local: Vector3 = (spec["hip_offset"] as Vector3).lerp(spec["ads_offset"] as Vector3, _aim_blend)
	hold_local.z += _gun_recoil_z * 0.65

	# Apply tactical reload weapon lowering & cant across chest
	if _reload_blend > 0.005:
		var rel_offset := Vector3(-0.04, -0.06, 0.04)
		if current_weapon == WeaponType.RPG:
			rel_offset = Vector3(-0.06, -0.14, -0.05)
		hold_local = hold_local.lerp(hold_local + rel_offset, _reload_blend)

	# Follow vertical aim pitch slightly around shoulders so weapon raises/lowers smoothly with camera look
	var pitch_basis: Basis = Basis(char_basis.x, clampf(_camera_rot_x * 0.75, -deg_to_rad(55.0), deg_to_rad(55.0)))
	var gun_world_pos: Vector3 = shoulder_mid_w + pitch_basis * (char_basis * hold_local)
	_gun_anchor.global_position = gun_world_pos

	var aim_pt: Vector3 = _current_aim_target
	if aim_pt == Vector3.ZERO or aim_pt.distance_squared_to(gun_world_pos) < 1.0:
		aim_pt = gun_world_pos + pitch_basis * (-char_basis.z * 50.0)
	var look_dir: Vector3 = (aim_pt - gun_world_pos).normalized()
	if absf(look_dir.dot(Vector3.UP)) < 0.99:
		_gun_anchor.look_at(aim_pt, Vector3.UP)

	# Realistic reload tilt (canted magwell visible & ergonomic for left hand)
	if _reload_blend > 0.005:
		var rel_pitch_deg: float = 20.0
		var rel_roll_deg: float = 28.0
		var rel_yaw_deg: float = 24.0
		if current_weapon == WeaponType.SHOTGUN:
			rel_pitch_deg = 24.0
			rel_roll_deg = -38.0 # Roll shotgun sideways to expose bottom loading port
			rel_yaw_deg = 16.0
		elif current_weapon == WeaponType.RPG:
			rel_pitch_deg = -26.0 # Tilt front tube down to insert PG-7 warhead
			rel_roll_deg = 12.0
			rel_yaw_deg = 10.0
		_gun_anchor.rotate_object_local(Vector3.UP, deg_to_rad(rel_yaw_deg * _reload_blend))
		_gun_anchor.rotate_object_local(Vector3.RIGHT, deg_to_rad(rel_pitch_deg * _reload_blend))
		_gun_anchor.rotate_object_local(Vector3.BACK, deg_to_rad(rel_roll_deg * _reload_blend))

	if absf(_gun_recoil_pitch) > 0.001:
		_gun_anchor.rotate_object_local(Vector3.RIGHT, deg_to_rad(_gun_recoil_pitch))

	# 4. Solve Exact 2-Bone IK for Right Arm (grip) & Left Arm (foregrip/support/reload stage)
	var r_hand_w: Vector3 = _gun_anchor.to_global(spec["r_grip"])
	var l_hand_w: Vector3 = _gun_anchor.to_global(spec["l_grip"])
	if _reload_blend > 0.01:
		var reload_l_target: Vector3 = _compute_reload_left_hand_target(spec, shoulder_mid_w, char_basis)
		l_hand_w = l_hand_w.lerp(reload_l_target, _reload_blend)

	var r_pole_dir_sk: Vector3 = sk_from_world * (char_basis * (spec["r_pole"] as Vector3)).normalized()
	var l_pole_dir_sk: Vector3 = sk_from_world * (char_basis * (spec["l_pole"] as Vector3)).normalized()

	_solve_two_bone_arm(sk, _bone_r_arm, _bone_r_forearm, l1_r, l2_r, sk.to_local(r_hand_w), r_pole_dir_sk, true)
	_solve_two_bone_arm(sk, _bone_l_arm, _bone_l_forearm, l1_l, l2_l, sk.to_local(l_hand_w), l_pole_dir_sk, false)

	# 5. Align Hands / Wrists cleanly onto weapon handles
	var gun_b: Basis = _gun_anchor.global_transform.basis.orthonormalized()
	var gun_x: Vector3 = gun_b.x
	var gun_y: Vector3 = gun_b.y
	var gun_fwd: Vector3 = -gun_b.z

	if _bone_r_hand >= 0:
		# RightHand Mixamo rest: +X=knuckles/right, +Y=fingers wrap fwd-down, +Z=thumb up-fwd
		var rx: Vector3 = (gun_x * 0.90 + gun_y * 0.44).normalized()
		var ry: Vector3 = (gun_fwd * 0.85 - gun_y * 0.52).normalized()
		var rz: Vector3 = rx.cross(ry).normalized()
		ry = rz.cross(rx).normalized()
		var desired_rh_sk: Basis = sk_from_world * Basis(rx, ry, rz)
		var fore_r_basis: Basis = sk.get_bone_global_pose(_bone_r_forearm).basis.orthonormalized()
		sk.set_bone_pose_rotation(_bone_r_hand, (fore_r_basis.inverse() * desired_rh_sk).get_rotation_quaternion())

	if _bone_l_hand >= 0:
		# LeftHand Mixamo rest: -X=palm up-right, +Y=fingers wrap right-up under barrel, -Z=thumb forward along gun
		var lx: Vector3 = (gun_x * 0.35 - gun_y * 0.94).normalized()
		var lz: Vector3 = (-gun_fwd + gun_y * 0.25).normalized()
		var ly: Vector3 = lz.cross(lx).normalized()
		lx = ly.cross(lz).normalized()
		var desired_lh_sk: Basis = sk_from_world * Basis(lx, ly, lz)
		var fore_l_basis: Basis = sk.get_bone_global_pose(_bone_l_forearm).basis.orthonormalized()
		sk.set_bone_pose_rotation(_bone_l_hand, (fore_l_basis.inverse() * desired_lh_sk).get_rotation_quaternion())


func _solve_two_bone_arm(sk: Skeleton3D, upper_idx: int, fore_idx: int, l1: float, l2: float, target_sk: Vector3, pole_dir_sk: Vector3, is_right: bool) -> void:
	var upper_parent: int = sk.get_bone_parent(upper_idx)
	var parent_basis: Basis = sk.get_bone_global_pose(upper_parent).basis.orthonormalized() if upper_parent >= 0 else Basis.IDENTITY
	var pS: Vector3 = sk.get_bone_global_pose(upper_idx).origin

	var max_reach: float = (l1 + l2) * 0.985
	var min_reach: float = absf(l1 - l2) + 1.0
	var to_target: Vector3 = target_sk - pS
	var d: float = clampf(to_target.length(), min_reach, max_reach)
	var dir: Vector3 = to_target.normalized() if to_target.length_squared() > 0.0001 else Vector3(0, 1, 0)

	# Plane bend direction points toward elbow pole perpendicular to Shoulder->Hand vector
	var bend_proj: Vector3 = pole_dir_sk - dir * pole_dir_sk.dot(dir)
	var bend_dir: Vector3 = bend_proj.normalized() if bend_proj.length_squared() > 0.0001 else Vector3(0, 0, 1)

	var cos_a: float = clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var sin_a: float = sqrt(maxf(0.0, 1.0 - cos_a * cos_a))
	var pE: Vector3 = pS + dir * (l1 * cos_a) + bend_dir * (l1 * sin_a)

	var u_dir: Vector3 = (pE - pS).normalized()
	var f_dir: Vector3 = (target_sk - pE).normalized()

	# Elbow hinge axis X aligns bone orientation cleanly without forearm twist
	var raw_hinge: Vector3 = u_dir.cross(f_dir) if is_right else f_dir.cross(u_dir)
	if raw_hinge.length_squared() < 0.0001:
		raw_hinge = u_dir.cross(dir) if is_right else dir.cross(u_dir)
	if raw_hinge.length_squared() < 0.0001:
		raw_hinge = Vector3(0, 0, 1)
	var x_axis: Vector3 = raw_hinge.normalized()

	var u_z: Vector3 = x_axis.cross(u_dir).normalized()
	var upper_sk_basis := Basis(x_axis, u_dir, u_z).orthonormalized()
	sk.set_bone_pose_rotation(upper_idx, (parent_basis.inverse() * upper_sk_basis).get_rotation_quaternion())

	var f_z: Vector3 = x_axis.cross(f_dir).normalized()
	var fore_sk_basis := Basis(x_axis, f_dir, f_z).orthonormalized()
	var live_upper_basis: Basis = sk.get_bone_global_pose(upper_idx).basis.orthonormalized()
	sk.set_bone_pose_rotation(fore_idx, (live_upper_basis.inverse() * fore_sk_basis).get_rotation_quaternion())


func _get_crosshair_target_point() -> Vector3:
	if not _camera:
		return global_position - global_transform.basis.z * 100.0

	var space_state := get_world_3d().direct_space_state
	var ray_start := _camera.global_position
	var cam_forward := -_camera.global_transform.basis.z
	var ray_end := ray_start + cam_forward * 200.0

	var query := PhysicsRayQueryParameters3D.create(ray_start, ray_end)
	query.collision_mask = 1 | 4
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.exclude = [self]
	var hit := space_state.intersect_ray(query)
	if hit:
		var hit_pt: Vector3 = hit["position"]
		# Prevent aiming backwards into player when camera is close to a wall behind player
		if (hit_pt - global_position).dot(cam_forward) > 1.5:
			return hit_pt
	return ray_end


func get_muzzle_global_position() -> Vector3:
	var spec: Dictionary = _get_weapon_hold_spec()
	if not _gun_anchor:
		return global_position + Vector3(0.15, 1.35, -0.6)
	return _gun_anchor.to_global(spec["muzzle"] as Vector3)


func _update_soldier_animation(delta: float) -> void:
	if not _anim_player:
		return

	var h_vel := Vector2(velocity.x, velocity.z)
	var speed := h_vel.length()

	if is_on_floor():
		if speed > 0.35:
			var is_sprint: bool = _key_down(KEY_SHIFT) and current_stamina > 5.0 and not is_aiming
			if is_sprint:
				if _current_anim != "Run":
					_current_anim = "Run"
					_anim_player.play("Run", 0.12)
				_anim_player.speed_scale = clampf(speed / sprint_speed * 1.2, 0.8, 1.5)
			else:
				if _current_anim != "Walk":
					_current_anim = "Walk"
					_anim_player.play("Walk", 0.15)

				var move_dir_3d := Vector3(velocity.x, 0.0, velocity.z).normalized()
				var forward_3d := -transform.basis.z
				var forward_dot := move_dir_3d.dot(forward_3d)

				if forward_dot < -0.3:
					_anim_player.speed_scale = -clampf(speed / walk_speed * 1.1, 0.7, 1.4)
				else:
					_anim_player.speed_scale = clampf(speed / walk_speed * 1.1, 0.7, 1.4)
		else:
			if _current_anim != "Idle":
				_current_anim = "Idle"
				_anim_player.play("Idle", 0.2)
			_anim_player.speed_scale = 1.0
	else:
		if _current_anim != "Idle":
			_current_anim = "Idle"
			_anim_player.play("Idle", 0.15)


func _key_down(kc: Key) -> bool:
	return Input.is_key_pressed(kc) or Input.is_physical_key_pressed(kc)


func _process_fly_mode(delta: float) -> void:
	var speed: float = fly_sprint_speed if _key_down(KEY_SHIFT) else fly_speed
	var input_dir := Vector3.ZERO
	if _camera:
		var forward := -_camera.global_transform.basis.z
		var right := _camera.global_transform.basis.x

		if _key_down(KEY_W): input_dir += forward
		if _key_down(KEY_S): input_dir -= forward
		if _key_down(KEY_D): input_dir += right
		if _key_down(KEY_A): input_dir -= right
		if _key_down(KEY_SPACE) or _key_down(KEY_E): input_dir += Vector3.UP
		if _key_down(KEY_Q) or _key_down(KEY_CTRL): input_dir -= Vector3.UP

	if input_dir.length_squared() > 0.001:
		position += input_dir.normalized() * speed * delta


func _process_movement(delta: float) -> void:
	var is_sprinting: bool = _key_down(KEY_SHIFT) and current_stamina > 5.0 and not is_aiming
	var speed: float = walk_speed
	if is_aiming:
		speed = aim_walk_speed
	elif is_sprinting:
		speed = sprint_speed
		current_stamina = maxf(0.0, current_stamina - 24.0 * delta)
		stats_changed.emit(current_hp, max_hp, current_stamina, max_stamina)

	var input_dir := Vector3.ZERO
	if _key_down(KEY_W): input_dir -= transform.basis.z
	if _key_down(KEY_S): input_dir += transform.basis.z
	if _key_down(KEY_A): input_dir -= transform.basis.x
	if _key_down(KEY_D): input_dir += transform.basis.x

	input_dir.y = 0.0
	var target_h_vel := Vector3.ZERO
	if input_dir.length_squared() > 0.01:
		input_dir = input_dir.normalized()
		target_h_vel = input_dir * speed

	# Real physical momentum and acceleration
	var accel: float = 24.0 if is_on_floor() else 6.0
	velocity.x = move_toward(velocity.x, target_h_vel.x, accel * delta * speed)
	velocity.z = move_toward(velocity.z, target_h_vel.z, accel * delta * speed)

	# Keep character mesh aligned with crosshair aim direction for natural tactical strafing
	if _character_mesh:
		_character_mesh.rotation.y = lerp_angle(_character_mesh.rotation.y, 0.0, delta * 14.0)

	# Jump & Gravity
	if is_on_floor():
		if _key_down(KEY_SPACE):
			velocity.y = jump_velocity
	else:
		velocity.y -= 22.0 * delta

	move_and_slide()


func _shoot_current_weapon() -> void:
	if is_reloading:
		return

	var w: WeaponStats = _weapons[current_weapon]
	if w.clip_ammo <= 0:
		_start_reload()
		return

	w.clip_ammo -= 1
	_shoot_timer = w.fire_rate

	# Sound
	if _sound_synth:
		match current_weapon:
			WeaponType.RIFLE: _sound_synth.play_shoot_rifle()
			WeaponType.SHOTGUN: _sound_synth.play_shoot_shotgun()
			WeaponType.PISTOL: _sound_synth.play_shoot_pistol()
			WeaponType.RPG: _sound_synth.play_shoot_rocket()
			WeaponType.MINIGUN: _sound_synth.play_shoot_minigun()
			WeaponType.RAILGUN: _sound_synth.play_shoot_railgun()

	# Recoil Kick
	var recoil_amount: float = 0.02
	var gun_kick_z: float = 0.04
	var gun_kick_pitch: float = 3.5
	match current_weapon:
		WeaponType.RIFLE:
			recoil_amount = 0.025
			gun_kick_z = 0.045
			gun_kick_pitch = 3.0
		WeaponType.SHOTGUN:
			recoil_amount = 0.075
			gun_kick_z = 0.09
			gun_kick_pitch = 7.0
		WeaponType.PISTOL:
			recoil_amount = 0.035
			gun_kick_z = 0.03
			gun_kick_pitch = 4.0
		WeaponType.RPG:
			recoil_amount = 0.12
			gun_kick_z = 0.12
			gun_kick_pitch = 8.0
		WeaponType.MINIGUN:
			recoil_amount = 0.016
			gun_kick_z = 0.025
			gun_kick_pitch = 1.8
		WeaponType.RAILGUN:
			recoil_amount = 0.09
			gun_kick_z = 0.07
			gun_kick_pitch = 5.0

	if is_aiming:
		recoil_amount *= 0.5
		gun_kick_pitch *= 0.6

	_recoil_offset_x = recoil_amount
	_gun_recoil_z = gun_kick_z
	_gun_recoil_pitch = gun_kick_pitch

	if _camera_pivot:
		_camera_pivot.rotation.x += recoil_amount

	# Muzzle Flash
	if _muzzle_light:
		_muzzle_light.visible = true
		if current_weapon == WeaponType.RAILGUN:
			_muzzle_light.light_color = Color(0.2, 0.85, 1.0)
			_muzzle_light.light_energy = 8.0
		elif current_weapon == WeaponType.RPG:
			_muzzle_light.light_color = Color(1.0, 0.55, 0.1)
			_muzzle_light.light_energy = 10.0
		else:
			_muzzle_light.light_color = Color(1.0, 0.82, 0.35)
			_muzzle_light.light_energy = 5.0
		get_tree().create_timer(0.045).timeout.connect(func(): if _muzzle_light: _muzzle_light.visible = false)

	# Rotate minigun barrel
	if current_weapon == WeaponType.MINIGUN and _minigun_rotor:
		_minigun_rotor.rotation.z += 0.85

	# Physical Ejected Brass Shell Casing
	if current_weapon in [WeaponType.RIFLE, WeaponType.SHOTGUN, WeaponType.PISTOL, WeaponType.MINIGUN]:
		_spawn_ejected_shell_casing()

	# Firing Execution
	match current_weapon:
		WeaponType.RPG:
			_shoot_rocket(w)
		WeaponType.RAILGUN:
			_shoot_railgun_beam(w)
		_:
			_perform_raycast_shooting(w)

	# Alert all zombies in radius
	var sound_radius: float = 85.0 if current_weapon in [WeaponType.RPG, WeaponType.MINIGUN] else 45.0
	_alert_zombies_in_sound_radius(sound_radius)

	_emit_ui_updates()


func _init_cached_fx() -> void:
	if _tracer_mesh == null:
		_tracer_mesh = CylinderMesh.new()
		_tracer_mesh.top_radius = 0.022
		_tracer_mesh.bottom_radius = 0.022
		_tracer_mesh.height = 0.65
		_tracer_mesh.radial_segments = 6
		_tracer_mesh.rings = 1

		_tracer_mat_normal = StandardMaterial3D.new()
		_tracer_mat_normal.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_tracer_mat_normal.albedo_color = Color(1.0, 0.85, 0.35)

		_tracer_mat_minigun = StandardMaterial3D.new()
		_tracer_mat_minigun.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_tracer_mat_minigun.albedo_color = Color(1.0, 0.65, 0.15)

		_casing_mesh_rifle = CylinderMesh.new()
		_casing_mesh_rifle.top_radius = 0.010
		_casing_mesh_rifle.bottom_radius = 0.010
		_casing_mesh_rifle.height = 0.038
		_casing_mesh_rifle.radial_segments = 6
		_casing_mesh_rifle.rings = 1

		_casing_mesh_shotgun = CylinderMesh.new()
		_casing_mesh_shotgun.top_radius = 0.016
		_casing_mesh_shotgun.bottom_radius = 0.016
		_casing_mesh_shotgun.height = 0.06
		_casing_mesh_shotgun.radial_segments = 6
		_casing_mesh_shotgun.rings = 1

		_casing_mat_brass = StandardMaterial3D.new()
		_casing_mat_brass.albedo_color = Color(0.92, 0.78, 0.28)
		_casing_mat_brass.metallic = 0.85
		_casing_mat_brass.roughness = 0.3

		_casing_mat_red = StandardMaterial3D.new()
		_casing_mat_red.albedo_color = Color(0.85, 0.15, 0.15)
		_casing_mat_red.metallic = 0.4
		_casing_mat_red.roughness = 0.4

		_spark_mesh = SphereMesh.new()
		_spark_mesh.radius = 0.03
		_spark_mesh.height = 0.06
		_spark_mesh.radial_segments = 6
		_spark_mesh.rings = 3

		_spark_mat = StandardMaterial3D.new()
		_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_spark_mat.albedo_color = Color(1.0, 0.9, 0.4)


func _spawn_ejected_shell_casing() -> void:
	var parent_scene := get_parent()
	if not parent_scene:
		return
	_init_cached_fx()

	var casing := MeshInstance3D.new()
	casing.name = "ShellCasing"
	var is_shotgun := (current_weapon == WeaponType.SHOTGUN)
	casing.mesh = _casing_mesh_shotgun if is_shotgun else _casing_mesh_rifle
	casing.material_override = _casing_mat_red if is_shotgun else _casing_mat_brass
	casing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	parent_scene.add_child(casing)

	var chamber_pos: Vector3 = _gun_anchor.to_global(Vector3(0.05, 0.04, -0.08))
	casing.global_position = chamber_pos

	var eject_dir: Vector3 = _gun_anchor.global_transform.basis * Vector3(
		_rng.randf_range(2.0, 3.8),
		_rng.randf_range(1.8, 3.2),
		_rng.randf_range(0.2, 1.0)
	)

	var floor_y: float = global_position.y + 0.02
	var target_pos := chamber_pos + eject_dir * 0.4
	target_pos.y = floor_y

	var tween := casing.create_tween()
	tween.set_parallel(true)
	tween.tween_property(casing, "global_position", target_pos, 0.40).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(casing, "rotation", Vector3(randf_range(-5.0, 5.0), randf_range(-5.0, 5.0), randf_range(-5.0, 5.0)), 0.40)
	tween.chain().tween_callback(func():
		get_tree().create_timer(2.2).timeout.connect(func(): if is_instance_valid(casing): casing.queue_free())
	)


func _shoot_rocket(w: WeaponStats) -> void:
	if not _camera:
		return

	var muzzle_pos := get_muzzle_global_position()
	var target_pt := _get_crosshair_target_point()
	var fire_dir := (target_pt - muzzle_pos).normalized()

	var rocket = RocketProjectileScript.new()
	get_parent().add_child(rocket)
	rocket.global_position = muzzle_pos
	if fire_dir.length_squared() > 0.001 and absf(fire_dir.dot(Vector3.UP)) < 0.99:
		rocket.look_at(muzzle_pos + fire_dir, Vector3.UP)
	rocket.damage = w.damage
	rocket.setup(_sound_synth, self)


func _shoot_railgun_beam(w: WeaponStats) -> void:
	if not _camera:
		return

	var muzzle_pos := get_muzzle_global_position()
	var target_pt := _get_crosshair_target_point()
	var fire_dir := (target_pt - muzzle_pos).normalized()
	var ray_end := muzzle_pos + fire_dir * 140.0

	_spawn_plasma_beam(muzzle_pos, ray_end)

	var zombies := get_tree().get_nodes_in_group("zombies")
	var hit_any: bool = false
	var any_head: bool = false
	var ray_len := muzzle_pos.distance_to(ray_end)

	for z in zombies:
		if is_instance_valid(z) and z.has_method("take_damage"):
			var z_center: Vector3 = z.global_position + Vector3(0.0, 1.05 * z.scale.y, 0.0)
			var to_z: Vector3 = z_center - muzzle_pos
			var proj: float = to_z.dot(fire_dir)
			if proj > 0.0 and proj < ray_len:
				var closest_pt: Vector3 = muzzle_pos + fire_dir * proj
				var dist: float = closest_pt.distance_to(z_center)
				if dist <= 1.85 * z.scale.y:
					var is_head: bool = (closest_pt.y >= z.global_position.y + 1.38 * z.scale.y)
					z.take_damage(w.damage, is_head, muzzle_pos, closest_pt)
					hit_any = true
					if is_head:
						any_head = true

	if hit_any:
		hit_target.emit(any_head)


func _spawn_plasma_beam(from_pos: Vector3, to_pos: Vector3) -> void:
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.09
	cyl.bottom_radius = 0.09
	cyl.radial_segments = 8
	cyl.rings = 1
	var dist := from_pos.distance_to(to_pos)
	cyl.height = maxf(0.1, dist)
	beam.mesh = cyl
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.2, 0.85, 1.0, 0.95)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam.material_override = mat

	var center_pt := (from_pos + to_pos) * 0.5
	_tracers_root.add_child(beam)
	beam.global_position = center_pt
	var beam_dir := (to_pos - center_pt)
	if beam_dir.length_squared() > 0.001 and absf(beam_dir.normalized().dot(Vector3.UP)) < 0.99:
		beam.look_at(to_pos, Vector3.UP)
	beam.rotate_object_local(Vector3.RIGHT, deg_to_rad(90))

	var tween := create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.24)
	tween.tween_callback(func(): if is_instance_valid(beam): beam.queue_free())


func _perform_raycast_shooting(w: WeaponStats) -> void:
	if not _camera:
		return

	var space_state := get_world_3d().direct_space_state
	var muzzle_pos := get_muzzle_global_position()

	for p in range(w.pellets):
		var spread_vec := Vector3(
			_rng.randf_range(-w.spread, w.spread),
			_rng.randf_range(-w.spread, w.spread),
			0.0
		)
		if is_aiming:
			spread_vec *= 0.4

		var cam_forward := -_camera.global_transform.basis.z
		var ray_dir: Vector3 = (cam_forward + _camera.global_transform.basis * spread_vec).normalized()
		var ray_start: Vector3 = _camera.global_position
		var ray_end: Vector3 = ray_start + ray_dir * 120.0

		var query := PhysicsRayQueryParameters3D.create(ray_start, ray_end)
		query.collision_mask = 1 | 4
		query.collide_with_areas = true
		query.collide_with_bodies = true
		query.exclude = [self]
		var result := space_state.intersect_ray(query)

		var hit_pos: Vector3 = ray_end
		if result:
			hit_pos = result["position"]
			var collider: Object = result["collider"]
			if collider != null and collider.has_meta("zombie_owner"):
				var z_owner: Object = collider.get_meta("zombie_owner")
				if is_instance_valid(z_owner) and z_owner.has_method("take_damage"):
					var is_headshot: bool = bool(collider.get_meta("is_head", false))
					z_owner.take_damage(w.damage, is_headshot, muzzle_pos, hit_pos)
					hit_target.emit(is_headshot)
			elif collider != null and collider.has_method("take_damage"):
				var z_scale_y: float = (collider as Node3D).scale.y if collider is Node3D else 1.0
				var is_headshot: bool = (hit_pos.y >= collider.global_position.y + 1.40 * z_scale_y)
				collider.take_damage(w.damage, is_headshot, muzzle_pos, hit_pos)
				hit_target.emit(is_headshot)
			else:
				_spawn_scenery_sparks(hit_pos)

		_spawn_3d_bullet_tracer(muzzle_pos, hit_pos)


func _spawn_3d_bullet_tracer(from_pos: Vector3, to_pos: Vector3) -> void:
	var dist := from_pos.distance_to(to_pos)
	if dist < 0.05:
		return
	_init_cached_fx()

	var tracer := MeshInstance3D.new()
	tracer.name = "Tracer"
	tracer.mesh = _tracer_mesh
	tracer.material_override = _tracer_mat_minigun if current_weapon == WeaponType.MINIGUN else _tracer_mat_normal
	tracer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_tracers_root.add_child(tracer)
	tracer.global_position = from_pos
	var d := (to_pos - from_pos).normalized()
	if absf(d.dot(Vector3.UP)) < 0.99:
		tracer.look_at(to_pos, Vector3.UP)
	tracer.rotate_object_local(Vector3.RIGHT, deg_to_rad(90))

	var travel_time: float = clampf(dist / 220.0, 0.02, 0.12)
	var tween := tracer.create_tween()
	tween.tween_property(tracer, "global_position", to_pos, travel_time)
	tween.tween_callback(func(): if is_instance_valid(tracer): tracer.queue_free())


func _spawn_scenery_sparks(pos: Vector3) -> void:
	_init_cached_fx()
	var sparks_root := Node3D.new()
	sparks_root.name = "HitSparks"
	get_parent().add_child(sparks_root)
	sparks_root.global_position = pos

	for i in range(4):
		var spark := MeshInstance3D.new()
		spark.mesh = _spark_mesh
		spark.material_override = _spark_mat
		spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sparks_root.add_child(spark)

		var v := Vector3(randf_range(-2.0, 2.0), randf_range(0.5, 3.0), randf_range(-2.0, 2.0))
		var tw := spark.create_tween()
		tw.tween_property(spark, "position", v * 0.2, 0.18)
		tw.parallel().tween_property(spark, "scale", Vector3.ZERO, 0.18)

	get_tree().create_timer(0.22).timeout.connect(func(): if is_instance_valid(sparks_root): sparks_root.queue_free())


func _alert_zombies_in_sound_radius(radius: float) -> void:
	var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
	for z in zombies:
		if is_instance_valid(z) and z.has_method("alert_to_gunshot"):
			var dist: float = global_position.distance_to(z.global_position)
			if dist <= radius:
				z.alert_to_gunshot(global_position)


func _start_reload() -> void:
	var w: WeaponStats = _weapons[current_weapon]
	if is_reloading or w.clip_ammo >= w.mag_size or w.reserve_ammo <= 0:
		return

	is_reloading = true
	is_aiming = false
	_reload_was_empty = (w.clip_ammo <= 0)
	_reload_stage_done = 0
	_reload_progress = 0.0
	_ensure_reload_props()

	if current_weapon == WeaponType.SHOTGUN:
		_shotgun_shell_timer = 0.38
		_shotgun_finishing_pump = false
		_shotgun_pump_timer = 0.0
		reload_progress_changed.emit(true, 0.0, "ЗАРЯДКА ДРОБОВИКА...")
	else:
		_reload_duration = w.reload_time * (1.0 if _reload_was_empty else 0.80)
		_reload_timer = _reload_duration
		if _sound_synth and _sound_synth.has_method("play_reload_mag_out"):
			_sound_synth.play_reload_mag_out()
		reload_progress_changed.emit(true, 0.0, "СБРОС МАГАЗИНА...")


func _process_realistic_reload(delta: float) -> void:
	var w: WeaponStats = _weapons[current_weapon]
	if current_weapon == WeaponType.SHOTGUN:
		if _shotgun_finishing_pump:
			_shotgun_pump_timer -= delta
			_reload_progress = clampf(1.0 - (_shotgun_pump_timer / 0.34), 0.75, 1.0)
			reload_progress_changed.emit(true, _reload_progress, "ПЕРЕДЁРГИВАНИЕ ЦЕВЬЯ...")
			if _shotgun_pump_timer <= 0.0:
				_shotgun_finishing_pump = false
				_hide_reload_props()
				is_reloading = false
				reload_progress_changed.emit(false, 1.0, "")
				_emit_ui_updates()
			return

		_shotgun_shell_timer -= delta
		_reload_progress = clampf(1.0 - (_shotgun_shell_timer / 0.38), 0.0, 1.0)
		if _reload_shell_prop:
			_reload_shell_prop.visible = true
		var overall: float = float(w.clip_ammo) / float(maxi(1, w.mag_size))
		reload_progress_changed.emit(true, overall, "ДОЗАРЯДКА ПАТРОНА (%d/%d)..." % [w.clip_ammo, w.mag_size])

		if _shotgun_shell_timer <= 0.0:
			if w.clip_ammo < w.mag_size and w.reserve_ammo > 0:
				w.clip_ammo += 1
				w.reserve_ammo -= 1
				_gun_recoil_pitch = 2.6
				if _sound_synth and _sound_synth.has_method("play_reload_shell"):
					_sound_synth.play_reload_shell()
				_emit_ui_updates()

			if w.clip_ammo >= w.mag_size or w.reserve_ammo <= 0:
				if _reload_was_empty:
					_shotgun_finishing_pump = true
					_shotgun_pump_timer = 0.34
					if _reload_shell_prop:
						_reload_shell_prop.visible = false
					if _sound_synth and _sound_synth.has_method("play_shotgun_pump"):
						_sound_synth.play_shotgun_pump()
				else:
					_hide_reload_props()
					is_reloading = false
					reload_progress_changed.emit(false, 1.0, "")
			else:
				_shotgun_shell_timer = 0.38
		return

	# Standard Magazine / Drum / Tube / Railgun multi-stage reload
	_reload_timer -= delta
	_reload_progress = clampf(1.0 - (_reload_timer / maxf(0.1, _reload_duration)), 0.0, 1.0)

	# Stage 1 -> 2: Drop spent magazine physically onto ground
	if _reload_stage_done < 1 and _reload_progress >= 0.22:
		_reload_stage_done = 1
		if current_weapon in [WeaponType.RIFLE, WeaponType.PISTOL, WeaponType.MINIGUN, WeaponType.RAILGUN]:
			_spawn_dropped_magazine()
		if current_weapon == WeaponType.RPG:
			if _reload_rocket_prop: _reload_rocket_prop.visible = true
			reload_progress_changed.emit(true, _reload_progress, "ПОДГОТОВКА РАКЕТЫ...")
		else:
			if _reload_hand_prop: _reload_hand_prop.visible = true
			reload_progress_changed.emit(true, _reload_progress, "НОВЫЙ МАГАЗИН...")

	# Stage 2 -> 3: Insert fresh magazine / rocket
	elif _reload_stage_done < 2 and _reload_progress >= 0.68:
		_reload_stage_done = 2
		_hide_reload_props()
		_gun_recoil_pitch = 4.2
		_gun_recoil_z = -0.028
		if _sound_synth and _sound_synth.has_method("play_reload_mag_in"):
			_sound_synth.play_reload_mag_in()
		if _reload_was_empty or current_weapon == WeaponType.RPG:
			reload_progress_changed.emit(true, _reload_progress, "ВЗВОД ЗАТВОРА...")
		else:
			reload_progress_changed.emit(true, _reload_progress, "ФИКСАЦИЯ...")

	# Stage 3 -> 4: Rack bolt / charging handle on empty reload
	elif _reload_stage_done < 3 and _reload_progress >= 0.84:
		_reload_stage_done = 3
		if _reload_was_empty or current_weapon == WeaponType.RPG:
			_gun_recoil_z = 0.035
			_gun_recoil_pitch = -2.2
			if _sound_synth and _sound_synth.has_method("play_reload_bolt"):
				_sound_synth.play_reload_bolt()

	if _reload_progress < 0.22:
		reload_progress_changed.emit(true, _reload_progress, "СБРОС МАГАЗИНА...")
	elif _reload_progress < 0.68:
		reload_progress_changed.emit(true, _reload_progress, "ВСТАВКА МАГАЗИНА..." if current_weapon != WeaponType.RPG else "ЗАРЯДКА РАКЕТЫ...")

	if _reload_timer <= 0.0:
		_finish_reload()


func _cancel_shotgun_reload_and_fire() -> void:
	_hide_reload_props()
	_shotgun_finishing_pump = false
	is_reloading = false
	reload_progress_changed.emit(false, 0.0, "")
	if _shoot_timer <= 0.0:
		_shoot_current_weapon()


func _finish_reload() -> void:
	is_reloading = false
	_hide_reload_props()
	var w: WeaponStats = _weapons[current_weapon]
	var needed: int = w.mag_size - w.clip_ammo
	var available: int = mini(needed, w.reserve_ammo)
	w.clip_ammo += available
	if w.reserve_ammo < 900:
		w.reserve_ammo -= available
	reload_progress_changed.emit(false, 1.0, "")
	_emit_ui_updates()


func _compute_reload_left_hand_target(spec: Dictionary, shoulder_mid_w: Vector3, char_basis: Basis) -> Vector3:
	var belt_pouch_w: Vector3 = shoulder_mid_w + char_basis * Vector3(-0.20, -0.46, -0.14)
	if current_weapon == WeaponType.SHOTGUN:
		if _shotgun_finishing_pump:
			var p_frac: float = clampf(1.0 - _shotgun_pump_timer / 0.34, 0.0, 1.0)
			var back_z: float = sin(p_frac * PI) * 0.11
			return _gun_anchor.to_global((spec["l_grip"] as Vector3) + Vector3(0.0, 0.0, back_z))
		var port_w: Vector3 = _gun_anchor.to_global(Vector3(0.0, -0.04, -0.06))
		if _reload_progress < 0.45:
			return port_w.lerp(belt_pouch_w, _reload_progress / 0.45)
		return belt_pouch_w.lerp(port_w, (_reload_progress - 0.45) / 0.55)

	if current_weapon == WeaponType.RPG:
		var muzzle_front_w: Vector3 = _gun_anchor.to_global(Vector3(0.0, 0.04, -0.78))
		var muzzle_in_w: Vector3 = _gun_anchor.to_global(Vector3(0.0, 0.04, -0.58))
		if _reload_progress < 0.35:
			return (_gun_anchor.to_global(spec["l_grip"])).lerp(belt_pouch_w, _reload_progress / 0.35)
		elif _reload_progress < 0.65:
			return belt_pouch_w.lerp(muzzle_front_w, (_reload_progress - 0.35) / 0.30)
		elif _reload_progress < 0.85:
			return muzzle_front_w.lerp(muzzle_in_w, (_reload_progress - 0.65) / 0.20)
		return muzzle_in_w.lerp(_gun_anchor.to_global(spec["l_grip"]), (_reload_progress - 0.85) / 0.15)

	var magwell_w: Vector3 = _gun_anchor.to_global(Vector3(0.0, -0.09, -0.06))
	if current_weapon == WeaponType.PISTOL:
		magwell_w = _gun_anchor.to_global(Vector3(0.0, -0.09, 0.03))
	var bolt_w: Vector3 = _gun_anchor.to_global(Vector3(-0.04, 0.06, -0.04))
	var bolt_back_w: Vector3 = _gun_anchor.to_global(Vector3(-0.04, 0.06, 0.05))
	var foregrip_w: Vector3 = _gun_anchor.to_global(spec["l_grip"])

	var t: float = _reload_progress
	if t < 0.22:
		return foregrip_w.lerp(magwell_w, t / 0.22)
	elif t < 0.45:
		return magwell_w.lerp(belt_pouch_w, (t - 0.22) / 0.23)
	elif t < 0.72:
		return belt_pouch_w.lerp(magwell_w, (t - 0.45) / 0.27)
	elif t < 0.90 and _reload_was_empty:
		if t < 0.82:
			return magwell_w.lerp(bolt_w, (t - 0.72) / 0.10)
		return bolt_w.lerp(bolt_back_w, (t - 0.82) / 0.08)
	return magwell_w.lerp(foregrip_w, clampf((t - 0.72) / 0.28, 0.0, 1.0))


func _ensure_reload_props() -> void:
	if not is_instance_valid(_left_hand_attach):
		return
	if not is_instance_valid(_reload_hand_prop):
		_reload_hand_prop = MeshInstance3D.new()
		var mb := BoxMesh.new()
		mb.size = Vector3(4.0, 14.0, 6.0) # In Soldier skeleton scale (~0.01m units!)
		_reload_hand_prop.mesh = mb
		var mm := StandardMaterial3D.new()
		mm.albedo_color = Color(0.16, 0.17, 0.20)
		mm.metallic = 0.75
		mm.roughness = 0.35
		_reload_hand_prop.material_override = mm
		_reload_hand_prop.position = Vector3(0.0, 6.0, 0.0)
		_reload_hand_prop.visible = false
		_left_hand_attach.add_child(_reload_hand_prop)

	if not is_instance_valid(_reload_shell_prop):
		_reload_shell_prop = MeshInstance3D.new()
		var scyl := CylinderMesh.new()
		scyl.top_radius = 1.1
		scyl.bottom_radius = 1.1
		scyl.height = 5.8
		scyl.radial_segments = 8
		_reload_shell_prop.mesh = scyl
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.85, 0.14, 0.12)
		sm.roughness = 0.4
		_reload_shell_prop.material_override = sm
		_reload_shell_prop.position = Vector3(0.0, 5.0, 0.0)
		_reload_shell_prop.visible = false
		_left_hand_attach.add_child(_reload_shell_prop)

	if not is_instance_valid(_reload_rocket_prop):
		_reload_rocket_prop = Node3D.new()
		var rcyl := CylinderMesh.new()
		rcyl.top_radius = 2.2
		rcyl.bottom_radius = 2.8
		rcyl.height = 24.0
		rcyl.radial_segments = 10
		var rmi := MeshInstance3D.new()
		rmi.mesh = rcyl
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(0.24, 0.34, 0.20)
		rmi.material_override = rmat
		_reload_rocket_prop.add_child(rmi)
		_reload_rocket_prop.position = Vector3(0.0, 7.0, 0.0)
		_reload_rocket_prop.visible = false
		_left_hand_attach.add_child(_reload_rocket_prop)


func _hide_reload_props() -> void:
	if is_instance_valid(_reload_hand_prop): _reload_hand_prop.visible = false
	if is_instance_valid(_reload_shell_prop): _reload_shell_prop.visible = false
	if is_instance_valid(_reload_rocket_prop): _reload_rocket_prop.visible = false


func _spawn_dropped_magazine() -> void:
	var parent_scene := get_parent()
	if not parent_scene or not is_instance_valid(_gun_anchor):
		return
	var mag := MeshInstance3D.new()
	var mbox := BoxMesh.new()
	if current_weapon == WeaponType.PISTOL:
		mbox.size = Vector3(0.025, 0.12, 0.038)
	elif current_weapon == WeaponType.MINIGUN:
		mbox.size = Vector3(0.16, 0.18, 0.18)
	else:
		mbox.size = Vector3(0.032, 0.17, 0.068)
	mag.mesh = mbox
	var mmat := StandardMaterial3D.new()
	mmat.albedo_color = Color(0.15, 0.16, 0.19)
	mmat.metallic = 0.80
	mmat.roughness = 0.35
	mag.material_override = mmat
	mag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent_scene.add_child(mag)

	var start_pos: Vector3 = _gun_anchor.to_global(Vector3(0.0, -0.09, -0.05))
	mag.global_position = start_pos
	mag.global_rotation = _gun_anchor.global_rotation
	var floor_y: float = global_position.y + 0.04
	var drop_target := start_pos + _gun_anchor.global_transform.basis * Vector3(-0.12, 0.0, 0.08)
	drop_target.y = floor_y

	var tw := mag.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mag, "global_position", drop_target, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(mag, "rotation", Vector3(_rng.randf_range(-3.0, 3.0), _rng.randf_range(-3.0, 3.0), _rng.randf_range(-3.0, 3.0)), 0.36)
	tw.chain().tween_callback(func():
		get_tree().create_timer(2.8).timeout.connect(func(): if is_instance_valid(mag): mag.queue_free())
	)


func _enforce_world_bounds() -> void:
	if world_bounds.size.x <= 1.0:
		return
	var min_x: float = world_bounds.position.x + 1.2
	var max_x: float = world_bounds.end.x - 1.2
	var min_z: float = world_bounds.position.y + 1.2
	var max_z: float = world_bounds.end.y - 1.2
	global_position.x = clampf(global_position.x, min_x, max_x)
	global_position.z = clampf(global_position.z, min_z, max_z)

	if is_fly_mode:
		global_position.y = clampf(global_position.y, 0.5, 260.0)
	elif global_position.y < -2.0:
		global_position.y = 0.5
		velocity.y = 0.0

	var is_near: bool = (
		global_position.x <= min_x + 4.5 or global_position.x >= max_x - 4.5 or
		global_position.z <= min_z + 4.5 or global_position.z >= max_z - 4.5
	)
	if is_near != _was_near_boundary:
		_was_near_boundary = is_near
		near_world_boundary.emit(is_near)


func _cycle_weapon(dir: int) -> void:
	var total_w := 6
	var current_idx: int = int(current_weapon)
	var next_idx: int = (current_idx + dir) % total_w
	if next_idx < 0:
		next_idx = total_w - 1
	_switch_weapon(next_idx as WeaponType)


func _switch_weapon(type: WeaponType) -> void:
	if current_weapon == type or is_reloading:
		return
	current_weapon = type
	_shoot_timer = 0.2
	_update_gun_mesh()
	weapon_switched.emit(_weapons[current_weapon].name)
	_emit_ui_updates()


func _update_gun_mesh() -> void:
	if not _gun_anchor:
		return
	for child in _gun_anchor.get_children():
		if child is Node3D and child != _muzzle_light:
			child.queue_free()

	_minigun_rotor = null

	var spec: Dictionary = _get_weapon_hold_spec()
	if _muzzle_light:
		_muzzle_light.position = spec["muzzle"] as Vector3

	var model_path: String = ""
	var model_offset := Vector3.ZERO
	var model_rot := Vector3.ZERO
	var model_scale := Vector3.ONE

	match current_weapon:
		WeaponType.RIFLE:
			model_path = "res://demo/assets/models/weapons/carbine.glb"
			model_offset = Vector3(0.0, 0.04, -0.02)
			model_scale = Vector3(1.15, 1.15, 1.15)

		WeaponType.SHOTGUN:
			model_path = "res://demo/assets/models/weapons/pump_shotgun.glb"
			model_offset = Vector3(0.0, 0.03, -0.10)
			model_scale = Vector3(1.0, 1.0, 1.0)

		WeaponType.PISTOL:
			model_path = "res://demo/assets/models/weapons/pistol.glb"
			model_offset = Vector3(0.0, 0.03, -0.06)
			model_scale = Vector3(1.25, 1.25, 1.25)

		WeaponType.RPG:
			model_path = "res://demo/assets/models/weapons/rocket_launcher.glb"
			model_offset = Vector3(0.0, 0.06, 0.04)
			model_scale = Vector3(0.95, 0.95, 0.95)

		WeaponType.MINIGUN:
			_build_minigun_mesh()
			return

		WeaponType.RAILGUN:
			model_path = "res://demo/assets/models/weapons/sniper_rifle.glb"
			model_offset = Vector3(0.0, 0.03, -0.06)
			model_scale = Vector3(1.0, 1.0, 1.0)

	if model_path != "":
		var model_scene = load(model_path)
		if model_scene:
			var gun_inst = model_scene.instantiate()
			gun_inst.name = "RealWeaponModel"
			gun_inst.position = model_offset
			gun_inst.rotation_degrees = model_rot
			gun_inst.scale = model_scale
			_gun_anchor.add_child(gun_inst)

			# Glowing cyan plasma coils for Railgun
			if current_weapon == WeaponType.RAILGUN:
				var torus := TorusMesh.new()
				torus.inner_radius = 0.032
				torus.outer_radius = 0.056
				torus.rings = 10
				torus.ring_segments = 14
				var p_mat := StandardMaterial3D.new()
				p_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				p_mat.albedo_color = Color(0.15, 0.85, 1.0)
				for c in range(3):
					var coil := MeshInstance3D.new()
					coil.mesh = torus
					coil.rotation_degrees.x = 90.0
					coil.material_override = p_mat
					coil.position = Vector3(0.0, 0.055, -0.36 - float(c) * 0.14)
					_gun_anchor.add_child(coil)


func _build_minigun_mesh() -> void:
	var steel_mat := StandardMaterial3D.new()
	steel_mat.albedo_color = Color(0.14, 0.15, 0.18)
	steel_mat.metallic = 0.85
	steel_mat.roughness = 0.35

	var housing := MeshInstance3D.new()
	var h_cyl := CylinderMesh.new()
	h_cyl.top_radius = 0.11
	h_cyl.bottom_radius = 0.11
	h_cyl.height = 0.36
	h_cyl.radial_segments = 12
	h_cyl.rings = 1
	housing.mesh = h_cyl
	housing.rotation_degrees.x = 90.0
	housing.material_override = steel_mat
	housing.position = Vector3(0.0, 0.0, -0.10)
	_gun_anchor.add_child(housing)

	# Rear Spade Handle for Right Hand
	var rear_grip := MeshInstance3D.new()
	var rg_box := BoxMesh.new()
	rg_box.size = Vector3(0.05, 0.14, 0.06)
	rear_grip.mesh = rg_box
	rear_grip.material_override = steel_mat
	rear_grip.position = Vector3(0.0, 0.12, 0.06)
	_gun_anchor.add_child(rear_grip)

	# Front Chainsaw Carry Handlebar leaning left for Left Hand
	var carry_bar := MeshInstance3D.new()
	var cb_box := BoxMesh.new()
	cb_box.size = Vector3(0.18, 0.04, 0.04)
	carry_bar.mesh = cb_box
	carry_bar.material_override = steel_mat
	carry_bar.position = Vector3(-0.04, 0.16, -0.14)
	_gun_anchor.add_child(carry_bar)

	_minigun_rotor = Node3D.new()
	_minigun_rotor.position = Vector3(0.0, 0.0, -0.28)
	_gun_anchor.add_child(_minigun_rotor)

	var bar_m := CylinderMesh.new()
	bar_m.top_radius = 0.016
	bar_m.bottom_radius = 0.016
	bar_m.height = 0.68
	bar_m.radial_segments = 8
	bar_m.rings = 1

	for b in range(6):
		var angle: float = (TAU / 6.0) * float(b)
		var bar := MeshInstance3D.new()
		bar.mesh = bar_m
		bar.rotation_degrees.x = 90.0
		bar.material_override = steel_mat
		bar.position = Vector3(cos(angle) * 0.065, sin(angle) * 0.065, -0.34)
		_minigun_rotor.add_child(bar)

	var drum := MeshInstance3D.new()
	var d_cyl := CylinderMesh.new()
	d_cyl.top_radius = 0.10
	d_cyl.bottom_radius = 0.10
	d_cyl.height = 0.20
	d_cyl.radial_segments = 12
	d_cyl.rings = 1
	drum.mesh = d_cyl
	drum.material_override = steel_mat
	drum.position = Vector3(-0.14, -0.05, 0.0)
	_gun_anchor.add_child(drum)


func take_damage(amount: float) -> void:
	if is_dead:
		return
	current_hp -= amount
	if _sound_synth:
		_sound_synth.play_player_hurt()

	if current_hp <= 30.0 and _sound_synth:
		_sound_synth.set_low_health(true)
	else:
		if _sound_synth:
			_sound_synth.set_low_health(false)

	stats_changed.emit(current_hp, max_hp, current_stamina, max_stamina)

	if current_hp <= 0.0:
		_die()


func heal(amount: float) -> void:
	current_hp = minf(max_hp, current_hp + amount)
	if _sound_synth:
		_sound_synth.play_pickup()
		if current_hp > 30.0:
			_sound_synth.set_low_health(false)
	stats_changed.emit(current_hp, max_hp, current_stamina, max_stamina)


func heal_on_kill(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	var prev_hp: float = current_hp
	current_hp = minf(max_hp, current_hp + amount)
	var gained: float = current_hp - prev_hp
	if _sound_synth:
		if _sound_synth.has_method("play_kill_heal"):
			_sound_synth.play_kill_heal()
		if current_hp > 30.0:
			_sound_synth.set_low_health(false)
	stats_changed.emit(current_hp, max_hp, current_stamina, max_stamina)
	if gained > 0.05:
		healed_on_kill.emit(gained)


func add_ammo(weapon_type: WeaponType, amount: int) -> void:
	if weapon_type in _weapons:
		var w: WeaponStats = _weapons[weapon_type]
		w.reserve_ammo += amount
		if _sound_synth:
			_sound_synth.play_pickup()
		_emit_ui_updates()


func _die() -> void:
	is_dead = true
	velocity = Vector3.ZERO
	player_died.emit()


func _emit_ui_updates() -> void:
	stats_changed.emit(current_hp, max_hp, current_stamina, max_stamina)
	var w: WeaponStats = _weapons[current_weapon]
	ammo_changed.emit(w.name, w.clip_ammo, w.mag_size, w.reserve_ammo)
