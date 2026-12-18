extends CharacterBody3D
class_name ZombieEnemy

## Realistic 3D Animated Zombie Enemy AI with Wall & Tower Climbing
## Features:
## - Sickly decaying green skin with procedural dark blood splatters & wounds
## - Accurate 3D attack reach + vertical & line-of-sight verification (ZERO phantom rooftop damage!)
## - Realistic wall & tower climbing: zombies detect vertical walls when player is above,
##   latch onto the facade, climb upward with procedural arm/leg clawing animation, and mantle onto roofs!
## - Shooting climbing zombies knocks them off the wall with fall physics
## - Difficulty scaling support & world boundary clamping

signal zombie_killed(zombie: Node3D, is_headshot: bool, score_points: int)

enum Type { WALKER, RUNNER, BRUTE }
enum AIState { CHASE, CLIMBING, MANTLE }

const ZombieShader = preload("res://demo/assets/shaders/zombie_undead.gdshader")
const ZombieTexture = preload("res://demo/assets/models/zombie/zombie_MAT_baseColor.jpeg")

@export var zombie_type: Type = Type.WALKER
@export var max_health: float = 60.0
@export var move_speed: float = 2.4
@export var climb_speed: float = 2.8
@export var attack_damage: float = 14.0
@export var attack_cooldown: float = 1.2
@export var detection_range: float = 55.0
@export var attack_range: float = 1.95

var current_health: float = 60.0
var is_dead: bool = false
var _ai_state: AIState = AIState.CHASE
var _target_player: Node3D = null
var _attack_timer: float = 0.0
var _sound_synth: Node = null
var _world_bounds: Rect2 = Rect2(-268.0, -198.0, 510.0, 376.0)
var _diff_data: Dictionary = {}

# Climbing state
var _climb_wall_normal: Vector3 = Vector3.FORWARD
var _climb_phase: float = 0.0
var _climb_blend: float = 0.0
var _mantle_timer: float = 0.0
var _climb_recheck_cooldown: float = 0.0

# 3D Model & Animation
var _model_node: Node3D = null
var _skeleton: Skeleton3D = null
var _anim_player: AnimationPlayer = null
var _current_anim: String = ""
var _climb_modifier: SkeletonModifier3D = null

# Physics Knockback & Stagger
var _knockback_vel: Vector3 = Vector3.ZERO
var _stagger_timer: float = 0.0

# Damage flash & death
var _flash_timer: float = 0.0
var _collapse_timer: float = 0.0
var _mesh_instances: Array[MeshInstance3D] = []
var _bone_hitboxes: Array[Dictionary] = []

static var _shared_zombie_mat: ShaderMaterial = null
static var _active_puddles: Array[MeshInstance3D] = []
static var _blood_drop_mesh: SphereMesh = null
static var _blood_drop_mat: StandardMaterial3D = null
static var _puddle_mesh: CylinderMesh = null
static var _puddle_mat: StandardMaterial3D = null


class ZombieClimbIKModifier extends SkeletonModifier3D:
	var owner_zombie: ZombieEnemy
	var b_head: int = -1
	var b_spine: int = -1
	var b_sh_l: int = -1
	var b_el_l: int = -1
	var b_sh_r: int = -1
	var b_el_r: int = -1
	var b_leg_l: int = -1
	var b_knee_l: int = -1
	var b_leg_r: int = -1
	var b_knee_r: int = -1

	func init_bones(sk: Skeleton3D) -> void:
		b_head = sk.find_bone("Head_07")
		b_spine = sk.find_bone("Spine_02_04")
		b_sh_l = sk.find_bone("Shoulder_L_016")
		b_el_l = sk.find_bone("Elbow_L_017")
		b_sh_r = sk.find_bone("Shoulder_R_031")
		b_el_r = sk.find_bone("Elbow_R_032")
		b_leg_l = sk.find_bone("UpperLeg_L_050")
		b_knee_l = sk.find_bone("LowerLeg_L_051")
		b_leg_r = sk.find_bone("UpperLeg_R_045")
		b_knee_r = sk.find_bone("LowerLeg_R_046")

	func _aim_bone(sk: Skeleton3D, idx: int, cur_axis_sign: float, desired_dir_sk: Vector3, blend: float) -> void:
		if idx < 0 or blend <= 0.005:
			return
		var parent_idx: int = sk.get_bone_parent(idx)
		var parent_b: Basis = sk.get_bone_global_pose(parent_idx).basis.orthonormalized() if parent_idx >= 0 else Basis.IDENTITY
		var cur_g_b: Basis = sk.get_bone_global_pose(idx).basis.orthonormalized()
		var cur_dir: Vector3 = (cur_g_b.x * cur_axis_sign).normalized()
		var target_dir: Vector3 = desired_dir_sk.normalized()
		if cur_dir.dot(target_dir) < -0.99:
			target_dir = (target_dir + Vector3(0.0, 0.0, 0.15)).normalized()
		var delta_q := Quaternion(cur_dir, target_dir)
		var target_g_b: Basis = Basis(delta_q) * cur_g_b
		var target_local_q: Quaternion = (parent_b.inverse() * target_g_b).get_rotation_quaternion()
		var cur_local_q: Quaternion = sk.get_bone_pose_rotation(idx)
		sk.set_bone_pose_rotation(idx, cur_local_q.slerp(target_local_q, blend))

	func _process_modification() -> void:
		if not is_instance_valid(owner_zombie) or owner_zombie.is_dead:
			return
		var blend: float = owner_zombie._climb_blend
		if blend <= 0.01:
			return
		var sk: Skeleton3D = get_skeleton()
		if not is_instance_valid(sk) or not sk.is_inside_tree():
			return

		var ph: float = owner_zombie._climb_phase
		var s: float = sin(ph)
		var c: float = cos(ph)

		# Skeleton space: +Z = zombie front (facing wall), +Y = Up, +X = Left
		# Left & Right arms alternate reaching overhead to claw the wall
		var l_arm_dir := Vector3(0.22, 0.72 + 0.42 * s, 0.48 + 0.14 * c).normalized()
		var r_arm_dir := Vector3(-0.22, 0.72 - 0.42 * s, 0.48 - 0.14 * c).normalized()
		_aim_bone(sk, b_sh_l, 1.0, l_arm_dir, blend)
		_aim_bone(sk, b_sh_r, -1.0, r_arm_dir, blend)

		# Forearms reach forward into wall handholds
		var l_fore_dir := Vector3(0.08, 0.86 + 0.20 * s, 0.44).normalized()
		var r_fore_dir := Vector3(-0.08, 0.86 - 0.20 * s, 0.44).normalized()
		_aim_bone(sk, b_el_l, 1.0, l_fore_dir, blend)
		_aim_bone(sk, b_el_r, -1.0, r_fore_dir, blend)

		# Alternating knee-drive climbing step against wall
		var l_leg_dir := Vector3(0.16, -0.55 + 0.55 * maxf(0.0, -s), 0.55 + 0.22 * maxf(0.0, -s)).normalized()
		var r_leg_dir := Vector3(-0.16, -0.55 + 0.55 * maxf(0.0, s), 0.55 + 0.22 * maxf(0.0, s)).normalized()
		_aim_bone(sk, b_leg_l, -1.0, l_leg_dir, blend)
		_aim_bone(sk, b_leg_r, 1.0, r_leg_dir, blend)

		var l_shin_dir := Vector3(0.10, -0.92, -0.25 + 0.35 * maxf(0.0, -s)).normalized()
		var r_shin_dir := Vector3(-0.10, -0.92, -0.25 + 0.35 * maxf(0.0, s)).normalized()
		_aim_bone(sk, b_knee_l, -1.0, l_shin_dir, blend)
		_aim_bone(sk, b_knee_r, 1.0, r_shin_dir, blend)

		# Head looks up toward player on the roof
		if b_head >= 0:
			var cur_hq := sk.get_bone_pose_rotation(b_head)
			var look_up_q := cur_hq * Quaternion(Vector3.RIGHT, -0.45)
			sk.set_bone_pose_rotation(b_head, cur_hq.slerp(look_up_q, blend))


static func _init_blood_fx() -> void:
	if _blood_drop_mesh == null:
		_blood_drop_mesh = SphereMesh.new()
		_blood_drop_mesh.radius = 0.055
		_blood_drop_mesh.height = 0.11
		_blood_drop_mesh.radial_segments = 6
		_blood_drop_mesh.rings = 3

		_blood_drop_mat = StandardMaterial3D.new()
		_blood_drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_blood_drop_mat.albedo_color = Color(0.68, 0.03, 0.03, 0.95)

		_puddle_mesh = CylinderMesh.new()
		_puddle_mesh.top_radius = 0.55
		_puddle_mesh.bottom_radius = 0.58
		_puddle_mesh.height = 0.015
		_puddle_mesh.radial_segments = 10
		_puddle_mesh.rings = 1

		_puddle_mat = StandardMaterial3D.new()
		_puddle_mat.albedo_color = Color(0.32, 0.02, 0.02, 0.88)
		_puddle_mat.roughness = 0.18
		_puddle_mat.metallic = 0.1
		_puddle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


static func get_shared_material() -> ShaderMaterial:
	if _shared_zombie_mat == null:
		_shared_zombie_mat = ShaderMaterial.new()
		_shared_zombie_mat.shader = ZombieShader
		_shared_zombie_mat.set_shader_parameter("albedo_texture", ZombieTexture)
		_shared_zombie_mat.set_shader_parameter("blood_color", Color(0.48, 0.03, 0.03, 1.0))
		_shared_zombie_mat.set_shader_parameter("blood_amount", 0.40)
	return _shared_zombie_mat


var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("zombies")
	_rng.randomize()
	_setup_stats_by_type()
	_build_realistic_model()
	current_health = max_health


func setup(type: Type, player: Node3D, sound_synth: Node, diff_data: Dictionary = {}, bounds: Rect2 = Rect2(-268.0, -198.0, 510.0, 376.0)) -> void:
	zombie_type = type
	_target_player = player
	_sound_synth = sound_synth
	_diff_data = diff_data
	_world_bounds = bounds
	_setup_stats_by_type()
	current_health = max_health


func start_wall_climb(wall_normal: Vector3) -> void:
	if is_dead:
		return
	var hn := Vector3(wall_normal.x, 0.0, wall_normal.z)
	if hn.length_squared() < 0.01:
		return
	_climb_wall_normal = hn.normalized()
	_ai_state = AIState.CLIMBING
	_climb_recheck_cooldown = 0.15


func _setup_stats_by_type() -> void:
	var hp_mult: float = float(_diff_data.get("zombie_hp_mult", 1.0))
	var spd_mult: float = float(_diff_data.get("zombie_speed_mult", 1.0))
	var dmg_mult: float = float(_diff_data.get("zombie_dmg_mult", 1.0))
	var climb_mult: float = float(_diff_data.get("zombie_climb_mult", 1.0))

	match zombie_type:
		Type.WALKER:
			max_health = 60.0 * hp_mult
			move_speed = _rng.randf_range(2.1, 2.8) * spd_mult
			climb_speed = _rng.randf_range(2.6, 3.3) * climb_mult
			attack_damage = 14.0 * dmg_mult
			attack_cooldown = 1.2
			scale = Vector3.ONE
		Type.RUNNER:
			max_health = 42.0 * hp_mult
			move_speed = _rng.randf_range(5.2, 6.2) * spd_mult
			climb_speed = _rng.randf_range(4.2, 5.2) * climb_mult
			attack_damage = 10.0 * dmg_mult
			attack_cooldown = 0.8
			scale = Vector3(0.95, 0.95, 0.95)
		Type.BRUTE:
			max_health = 250.0 * hp_mult
			move_speed = 1.65 * spd_mult
			climb_speed = 2.0 * climb_mult
			attack_damage = 30.0 * dmg_mult
			attack_cooldown = 1.6
			scale = Vector3(1.35, 1.35, 1.35)


func _physics_process(delta: float) -> void:
	if is_dead:
		_process_death_physics(delta)
		return

	_attack_timer = maxf(0.0, _attack_timer - delta)
	_stagger_timer = maxf(0.0, _stagger_timer - delta)
	_climb_recheck_cooldown = maxf(0.0, _climb_recheck_cooldown - delta)

	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			for mi in _mesh_instances:
				mi.set_instance_shader_parameter("flash_intensity", 0.0)

	if not is_instance_valid(_target_player):
		_find_player()

	# Smooth climb animation blend
	var climbing_active: bool = (_ai_state == AIState.CLIMBING or _ai_state == AIState.MANTLE)
	_climb_blend = lerpf(_climb_blend, 1.0 if climbing_active else 0.0, delta * 10.0)
	if climbing_active:
		_climb_phase += delta * climb_speed * 3.6
		if _model_node:
			_model_node.rotation_degrees.x = lerpf(_model_node.rotation_degrees.x, -10.0, delta * 8.0)
	else:
		if _model_node:
			_model_node.rotation_degrees.x = lerpf(_model_node.rotation_degrees.x, 0.0, delta * 8.0)

	match _ai_state:
		AIState.CLIMBING:
			_process_climbing_state(delta)
		AIState.MANTLE:
			_process_mantle_state(delta)
		_:
			_process_chase_state(delta)

	_enforce_world_bounds()
	_update_bone_hitboxes()


func _process_chase_state(delta: float) -> void:
	var target_h_vel := Vector3.ZERO
	if is_instance_valid(_target_player):
		var raw_to_player: Vector3 = _target_player.global_position - global_position
		var dy: float = raw_to_player.y
		var to_player_xz := Vector3(raw_to_player.x, 0.0, raw_to_player.z)
		var h_dist: float = to_player_xz.length()

		# Always pursue if alerted or if player is elevated anywhere nearby
		var effective_detect: float = maxf(detection_range, 120.0 if dy > 2.5 else detection_range)
		if h_dist < effective_detect:
			if h_dist > 0.15:
				var look_target := _target_player.global_position
				look_target.y = global_position.y
				look_at(look_target, Vector3.UP)

			# CRITICAL FIX FOR PHANTOM ROOFTOP DAMAGE:
			# Require BOTH horizontal range AND vertical proximity (absf(dy) <= 2.35) AND clear LOS!
			var can_reach_vertically: bool = absf(dy) <= 2.35
			if h_dist <= attack_range and can_reach_vertically and _has_attack_los():
				if _attack_timer <= 0.0:
					_perform_attack()
				elif _current_anim != "ATK":
					_play_anim("IDLE", 1.0)
			else:
				var dir: Vector3 = to_player_xz.normalized() if h_dist > 0.05 else -global_transform.basis.z
				if _stagger_timer <= 0.0:
					target_h_vel = dir * move_speed

				if zombie_type == Type.RUNNER:
					_play_anim("RUN", 1.2)
				else:
					_play_anim("WALK", 1.1)

				# Check if player is elevated above us & a climbable wall blocks our path!
				if dy > 1.35 and _stagger_timer <= 0.0 and _climb_recheck_cooldown <= 0.0:
					_try_latch_onto_wall(dir)
		else:
			_play_anim("IDLE", 1.0)
	else:
		_play_anim("IDLE", 1.0)

	velocity.x = target_h_vel.x + _knockback_vel.x
	velocity.z = target_h_vel.z + _knockback_vel.z
	_knockback_vel.x = move_toward(_knockback_vel.x, 0.0, delta * 18.0)
	_knockback_vel.z = move_toward(_knockback_vel.z, 0.0, delta * 18.0)

	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		if _knockback_vel.y > 0.1:
			velocity.y = _knockback_vel.y
			_knockback_vel.y = 0.0
		else:
			velocity.y = 0.0

	move_and_slide()


func _try_latch_onto_wall(move_dir: Vector3) -> void:
	var space_state := get_world_3d().direct_space_state
	if not space_state:
		return

	# Check chest-height forward wall ray
	var origin := global_position + Vector3(0.0, 0.95, 0.0)
	var ray_end := origin + move_dir * 1.15
	var q := PhysicsRayQueryParameters3D.create(origin, ray_end)
	q.collision_mask = 1
	q.exclude = [self]
	var hit := space_state.intersect_ray(q)
	if hit:
		var n: Vector3 = hit["normal"]
		if absf(n.y) < 0.35:
			start_wall_climb(n)
			return

	# Fallback: check CharacterBody3D slide collision normal
	if is_on_wall():
		var wn := get_wall_normal()
		if absf(wn.y) < 0.35 and wn.dot(move_dir) < -0.25:
			start_wall_climb(wn)


func _process_climbing_state(delta: float) -> void:
	if is_instance_valid(_target_player) and _target_player.global_position.y < global_position.y - 2.5:
		# Player dropped below us -> let go of wall
		_ai_state = AIState.CHASE
		_climb_recheck_cooldown = 0.5
		return

	var into_wall := -_climb_wall_normal
	if into_wall.length_squared() > 0.01:
		look_at(global_position + into_wall, Vector3.UP)

	var space_state := get_world_3d().direct_space_state
	var has_chest_wall := false
	var has_foot_wall := false

	if space_state:
		var chest_o := global_position + Vector3(0.0, 1.35, 0.0)
		var q1 := PhysicsRayQueryParameters3D.create(chest_o, chest_o + into_wall * 1.35)
		q1.collision_mask = 1
		q1.exclude = [self]
		var h1 := space_state.intersect_ray(q1)
		if h1 and absf((h1["normal"] as Vector3).y) < 0.4:
			has_chest_wall = true
			_climb_wall_normal = Vector3(h1["normal"].x, 0.0, h1["normal"].z).normalized()

		var foot_o := global_position + Vector3(0.0, 0.16, 0.0)
		var q2 := PhysicsRayQueryParameters3D.create(foot_o, foot_o + into_wall * 1.35)
		q2.collision_mask = 1
		q2.exclude = [self]
		var h2 := space_state.intersect_ray(q2)
		if h2 and absf((h2["normal"] as Vector3).y) < 0.4:
			has_foot_wall = true

	# Once foot level clears top of wall/parapet -> Mantle cleanly onto the roof!
	if not has_chest_wall and not has_foot_wall:
		_ai_state = AIState.MANTLE
		_mantle_timer = 0.45
		return

	# Climb straight up while hugging the wall surface
	_play_anim("IDLE", 1.0)
	velocity.x = into_wall.x * 2.2 + _knockback_vel.x
	velocity.z = into_wall.z * 2.2 + _knockback_vel.z
	velocity.y = climb_speed if _stagger_timer <= 0.0 else -1.5
	_knockback_vel = _knockback_vel.move_toward(Vector3.ZERO, delta * 14.0)
	move_and_slide()


func _process_mantle_state(delta: float) -> void:
	_mantle_timer -= delta
	var into_wall := -_climb_wall_normal
	velocity.x = into_wall.x * 4.8
	velocity.z = into_wall.z * 4.8
	velocity.y = 3.2 if _mantle_timer > 0.22 else -2.0
	move_and_slide()

	if _mantle_timer <= 0.0 or is_on_floor():
		_ai_state = AIState.CHASE
		_climb_recheck_cooldown = 0.35


func _has_attack_los() -> bool:
	if not is_instance_valid(_target_player):
		return false
	var space_state := get_world_3d().direct_space_state
	if not space_state:
		return true
	var from_pt := global_position + Vector3(0.0, 1.1, 0.0)
	var to_pt := _target_player.global_position + Vector3(0.0, 1.1, 0.0)
	var q := PhysicsRayQueryParameters3D.create(from_pt, to_pt)
	q.collision_mask = 1 # World walls/floors only
	q.exclude = [self, _target_player]
	var hit := space_state.intersect_ray(q)
	return hit.is_empty()


func _process_death_physics(delta: float) -> void:
	_collapse_timer += delta
	velocity.x = _knockback_vel.x
	velocity.z = _knockback_vel.z
	_knockback_vel.x = move_toward(_knockback_vel.x, 0.0, delta * 12.0)
	_knockback_vel.z = move_toward(_knockback_vel.z, 0.0, delta * 12.0)

	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = 0.0

	move_and_slide()

	if _collapse_timer > 3.0:
		position.y = maxf(-0.5, position.y - delta * 0.3)
	if _collapse_timer > 5.5:
		queue_free()


func _perform_attack() -> void:
	if not is_instance_valid(_target_player):
		return
	var diff := _target_player.global_position - global_position
	var h_dist := Vector2(diff.x, diff.z).length()
	if h_dist > attack_range + 0.45 or absf(diff.y) > 2.45 or not _has_attack_los():
		return

	_attack_timer = attack_cooldown
	_play_anim("ATK", 1.3)

	if _sound_synth:
		_sound_synth.play_zombie_attack()

	if _target_player.has_method("take_damage"):
		_target_player.take_damage(attack_damage)


func alert_to_gunshot(_gun_pos: Vector3) -> void:
	if is_dead:
		return
	detection_range = 105.0
	if _sound_synth and _rng.randf() > 0.55:
		_sound_synth.play_zombie_groan()


func take_damage(amount: float, is_headshot: bool = false, from_pos: Vector3 = Vector3.ZERO, hit_pos: Vector3 = Vector3.ZERO) -> void:
	if is_dead:
		return

	var final_dmg: float = amount * (2.5 if is_headshot else 1.0)
	current_health -= final_dmg

	_flash_timer = 0.14
	for mi in _mesh_instances:
		mi.set_instance_shader_parameter("flash_intensity", 3.5)

	if current_health > 0.0:
		_play_anim("HIT", 1.5)
		_stagger_timer = 0.35 if is_headshot else 0.18

	# Knock climbing zombie right off the wall on strong hits or headshots!
	if _ai_state == AIState.CLIMBING and (is_headshot or amount >= 28.0):
		_ai_state = AIState.CHASE
		_climb_recheck_cooldown = 0.85
		_knockback_vel += _climb_wall_normal * 7.5
		_knockback_vel.y += 1.5

	if _sound_synth:
		if is_headshot:
			_sound_synth.play_headshot()
		else:
			_sound_synth.play_hit_marker()

	var push_dir: Vector3 = Vector3.ZERO
	if from_pos != Vector3.ZERO:
		push_dir = (global_position - from_pos).normalized()
	elif is_instance_valid(_target_player):
		push_dir = (global_position - _target_player.global_position).normalized()
	else:
		push_dir = -global_transform.basis.z

	push_dir.y = 0.0
	push_dir = push_dir.normalized()

	var impulse_strength: float = 7.5
	var upward_pop: float = 0.0
	if amount >= 150.0:
		impulse_strength = 24.0
		upward_pop = 6.5
	elif is_headshot:
		impulse_strength = 14.0
		upward_pop = 2.0
	elif amount >= 60.0:
		impulse_strength = 12.0
		upward_pop = 1.0

	_knockback_vel += push_dir * impulse_strength
	_knockback_vel.y += upward_pop

	var hit_coord := hit_pos if hit_pos != Vector3.ZERO else (global_position + Vector3(0.0, (1.55 if is_headshot else 1.05) * scale.y, 0.0))
	_spawn_blood_splatter(hit_coord, push_dir, is_headshot)

	if current_health <= 0.0:
		_die(is_headshot)


func _die(is_headshot: bool) -> void:
	if is_dead:
		return
	is_dead = true
	_ai_state = AIState.CHASE

	collision_layer = 0
	collision_mask = 1
	for hb in _bone_hitboxes:
		var area: Area3D = hb["area"]
		if is_instance_valid(area):
			area.collision_layer = 0
			area.monitorable = false

	_play_anim("DEAD", 1.0)
	_knockback_vel *= 1.35
	_knockback_vel.y += 2.0

	_spawn_ground_blood_puddle(global_position, is_headshot)

	var points: int = 150 if is_headshot else 100
	if zombie_type == Type.BRUTE:
		points *= 3
	elif zombie_type == Type.RUNNER:
		points = int(points * 1.5)

	zombie_killed.emit(self, is_headshot, points)


func _spawn_blood_splatter(pos: Vector3, push_dir: Vector3, is_headshot: bool) -> void:
	var count: int = 8 if is_headshot else 4
	var blood_root := Node3D.new()
	blood_root.name = "BloodBurst"
	var parent_scene := get_parent()
	if not parent_scene:
		return
	_init_blood_fx()
	parent_scene.add_child(blood_root)
	blood_root.global_position = pos

	for i in range(count):
		var drop := MeshInstance3D.new()
		drop.mesh = _blood_drop_mesh
		drop.material_override = _blood_drop_mat
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sc: float = _rng.randf_range(0.6, 1.0) if not is_headshot else _rng.randf_range(0.9, 1.5)
		drop.scale = Vector3(sc, sc, sc)
		blood_root.add_child(drop)

		var spray_vel: Vector3 = (push_dir * _rng.randf_range(2.0, 4.5)) + Vector3(
			_rng.randf_range(-2.0, 2.0),
			_rng.randf_range(1.0, 3.5),
			_rng.randf_range(-2.0, 2.0)
		)

		var tween := drop.create_tween()
		tween.tween_property(drop, "position", spray_vel * 0.30, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(drop, "scale", Vector3.ZERO, 0.28)

	get_tree().create_timer(0.32).timeout.connect(func(): if is_instance_valid(blood_root): blood_root.queue_free())

	if _rng.randf() > 0.55 or is_headshot:
		_spawn_ground_blood_puddle(Vector3(pos.x, global_position.y, pos.z), is_headshot)


func _spawn_ground_blood_puddle(pos: Vector3, is_headshot: bool) -> void:
	var parent_scene := get_parent()
	if not parent_scene:
		return
	_init_blood_fx()

	while _active_puddles.size() >= 12:
		var old = _active_puddles.pop_front()
		if is_instance_valid(old):
			old.queue_free()

	var puddle := MeshInstance3D.new()
	puddle.name = "BloodPuddle"
	puddle.mesh = _puddle_mesh
	puddle.material_override = _puddle_mat
	puddle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var target_r: float = _rng.randf_range(0.9, 1.5) if is_headshot else _rng.randf_range(0.6, 1.1)
	parent_scene.add_child(puddle)
	# Place slightly above floor (street y=0.05 or roof surface!)
	var floor_y: float = maxf(0.068, pos.y + 0.022)
	puddle.global_position = Vector3(pos.x, floor_y, pos.z)
	puddle.scale = Vector3(0.1, 1.0, 0.1)
	_active_puddles.append(puddle)

	var tween := puddle.create_tween()
	tween.tween_property(puddle, "scale", Vector3(target_r, 1.0, target_r), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	get_tree().create_timer(8.0).timeout.connect(func():
		if is_instance_valid(puddle):
			var fade := puddle.create_tween()
			fade.tween_property(puddle, "scale", Vector3(0.01, 1.0, 0.01), 1.2)
			fade.tween_callback(func():
				_active_puddles.erase(puddle)
				if is_instance_valid(puddle):
					puddle.queue_free()
			)
	)


func _enforce_world_bounds() -> void:
	if _world_bounds.size.x <= 1.0:
		return
	global_position.x = clampf(global_position.x, _world_bounds.position.x + 1.5, _world_bounds.end.x - 1.5)
	global_position.z = clampf(global_position.z, _world_bounds.position.y + 1.5, _world_bounds.end.y - 1.5)
	if global_position.y < -2.0:
		global_position.y = 0.35
		velocity.y = 0.0


func _play_anim(anim_name: String, speed: float = 1.0) -> void:
	if not _anim_player or not _anim_player.has_animation(anim_name):
		return
	if _current_anim == "DEAD":
		return
	if _current_anim == "ATK" and _anim_player.is_playing() and anim_name != "DEAD" and anim_name != "HIT":
		return

	if _current_anim != anim_name or not _anim_player.is_playing():
		_current_anim = anim_name
		_anim_player.speed_scale = speed
		_anim_player.play(anim_name)


func _find_player() -> void:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		_target_player = players[0] as Node3D


func _build_realistic_model() -> void:
	collision_layer = 8
	collision_mask = 9 # World (1) + other zombies (8)

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.44
	cap.height = 1.85
	col.shape = cap
	col.position.y = 0.92
	add_child(col)

	var model_scene: PackedScene = load("res://demo/assets/models/zombie/scene.gltf")
	if model_scene:
		_model_node = model_scene.instantiate() as Node3D
		_model_node.rotation_degrees.y = 180.0
		add_child(_model_node)

		_anim_player = _model_node.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if _anim_player:
			_play_anim("IDLE", 1.0)

		_skeleton = _model_node.find_child("Skeleton3D", true, false) as Skeleton3D
		if _skeleton:
			var mod := ZombieClimbIKModifier.new()
			mod.name = "ZombieClimbIK"
			mod.owner_zombie = self
			mod.init_bones(_skeleton)
			_skeleton.add_child(mod)
			_climb_modifier = mod
			_setup_bone_hitboxes()

		_apply_green_undead_materials(_model_node)
	else:
		printerr("Failed to load zombie 3D model scene.gltf!")


func _setup_bone_hitboxes() -> void:
	_bone_hitboxes.clear()
	if not is_instance_valid(_skeleton):
		return

	var specs: Array[Dictionary] = [
		{"bone": "Head_07", "r": 0.28, "head": true, "off": Vector3(0.0, 0.08, 0.0)},
		{"bone": "Spine_03_05", "r": 0.36, "head": false, "off": Vector3.ZERO},
		{"bone": "Spine_01_03", "r": 0.35, "head": false, "off": Vector3.ZERO},
		{"bone": "Hips_02", "r": 0.33, "head": false, "off": Vector3.ZERO},
		{"bone": "Shoulder_L_016", "r": 0.22, "head": false, "off": Vector3.ZERO},
		{"bone": "Elbow_L_017", "r": 0.22, "head": false, "off": Vector3.ZERO},
		{"bone": "Hand_L_018", "r": 0.20, "head": false, "off": Vector3.ZERO},
		{"bone": "Shoulder_R_031", "r": 0.22, "head": false, "off": Vector3.ZERO},
		{"bone": "Elbow_R_032", "r": 0.22, "head": false, "off": Vector3.ZERO},
		{"bone": "Hand_R_033", "r": 0.20, "head": false, "off": Vector3.ZERO},
		{"bone": "UpperLeg_L_050", "r": 0.24, "head": false, "off": Vector3.ZERO},
		{"bone": "LowerLeg_L_051", "r": 0.23, "head": false, "off": Vector3.ZERO},
		{"bone": "UpperLeg_R_045", "r": 0.24, "head": false, "off": Vector3.ZERO},
		{"bone": "LowerLeg_R_046", "r": 0.23, "head": false, "off": Vector3.ZERO},
	]
	for sp in specs:
		var b_idx: int = _skeleton.find_bone(sp["bone"])
		if b_idx < 0:
			continue
		var area := Area3D.new()
		area.name = "Hitbox_" + str(sp["bone"])
		area.collision_layer = 4
		area.collision_mask = 0
		area.monitoring = false
		area.monitorable = true
		area.set_meta("zombie_owner", self)
		area.set_meta("is_head", bool(sp["head"]))

		var cs := CollisionShape3D.new()
		var sph := SphereShape3D.new()
		sph.radius = float(sp["r"])
		cs.shape = sph
		area.add_child(cs)
		add_child(area)
		_bone_hitboxes.append({"bone_idx": b_idx, "area": area, "offset": sp["off"]})

	call_deferred("_update_bone_hitboxes")


func _update_bone_hitboxes() -> void:
	if is_dead or not is_instance_valid(_skeleton) or not _skeleton.is_inside_tree():
		return
	for hb in _bone_hitboxes:
		var b_idx: int = hb["bone_idx"]
		var area: Area3D = hb["area"]
		if b_idx >= 0 and is_instance_valid(area):
			var w_pos: Vector3 = _skeleton.to_global(_skeleton.get_bone_global_pose(b_idx).origin)
			area.global_position = w_pos + (hb["offset"] as Vector3) * scale.y


func _apply_green_undead_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_inst: MeshInstance3D = node as MeshInstance3D
		mesh_inst.material_override = get_shared_material()
		var green_tint := Color(0.36, 0.72, 0.32, 1.0)
		if zombie_type == Type.BRUTE:
			green_tint = Color(0.26, 0.55, 0.25, 1.0)
		elif zombie_type == Type.RUNNER:
			green_tint = Color(0.44, 0.78, 0.36, 1.0)
		mesh_inst.set_instance_shader_parameter("zombie_tint", green_tint)
		mesh_inst.set_instance_shader_parameter("flash_intensity", 0.0)
		_mesh_instances.append(mesh_inst)

	for child in node.get_children():
		_apply_green_undead_materials(child)
