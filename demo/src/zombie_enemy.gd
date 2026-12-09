extends CharacterBody3D
class_name ZombieEnemy

## Realistic 3D Animated Zombie Enemy AI
## Features:
## - Sickly decaying green skin with procedural dark blood splatters & wounds
## - Real physics knockback & stagger impulses (Shotgun blasts, RPG launches, bullet impacts)
## - 3D dynamic blood droplet splatter particles on bullet hits
## - Blood puddle decals that form on the street pavement
## - Realistic death physics with momentum tumbling & sliding
## - Authentic 3D animations: WALK, RUN, ATK, HIT, DEAD, IDLE

signal zombie_killed(zombie: Node3D, is_headshot: bool, score_points: int)

enum Type { WALKER, RUNNER, BRUTE }

const ZombieShader = preload("res://demo/assets/shaders/zombie_undead.gdshader")
const ZombieTexture = preload("res://demo/assets/models/zombie/zombie_MAT_baseColor.jpeg")

@export var zombie_type: Type = Type.WALKER
@export var max_health: float = 60.0
@export var move_speed: float = 2.4
@export var attack_damage: float = 14.0
@export var attack_cooldown: float = 1.2
@export var detection_range: float = 45.0
@export var attack_range: float = 1.9

var current_health: float = 60.0
var is_dead: bool = false
var _target_player: Node3D = null
var _attack_timer: float = 0.0
var _sound_synth: Node = null

# 3D Model & Animation
var _model_node: Node3D = null
var _anim_player: AnimationPlayer = null
var _current_anim: String = ""

# Physics Knockback & Stagger
var _knockback_vel: Vector3 = Vector3.ZERO
var _stagger_timer: float = 0.0

# Damage flash & death
var _flash_timer: float = 0.0
var _collapse_timer: float = 0.0
var _mesh_instances: Array[MeshInstance3D] = []

static var _shared_zombie_mat: ShaderMaterial = null
static var _active_puddles: Array[MeshInstance3D] = []
static var _blood_drop_mesh: SphereMesh = null
static var _blood_drop_mat: StandardMaterial3D = null
static var _puddle_mesh: CylinderMesh = null
static var _puddle_mat: StandardMaterial3D = null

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


func setup(type: Type, player: Node3D, sound_synth: Node) -> void:
	zombie_type = type
	_target_player = player
	_sound_synth = sound_synth
	_setup_stats_by_type()


func _setup_stats_by_type() -> void:
	match zombie_type:
		Type.WALKER:
			max_health = 60.0
			move_speed = _rng.randf_range(2.0, 2.7)
			attack_damage = 14.0
			attack_cooldown = 1.2
			scale = Vector3.ONE
		Type.RUNNER:
			max_health = 40.0
			move_speed = _rng.randf_range(5.2, 6.2)
			attack_damage = 10.0
			attack_cooldown = 0.8
			scale = Vector3(0.95, 0.95, 0.95)
		Type.BRUTE:
			max_health = 260.0
			move_speed = 1.6
			attack_damage = 32.0
			attack_cooldown = 1.6
			scale = Vector3(1.35, 1.35, 1.35)


func _physics_process(delta: float) -> void:
	if is_dead:
		_process_death_physics(delta)
		return

	_attack_timer = maxf(0.0, _attack_timer - delta)
	_stagger_timer = maxf(0.0, _stagger_timer - delta)

	# Damage flash recovery
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			for mi in _mesh_instances:
				mi.set_instance_shader_parameter("flash_intensity", 0.0)

	# AI Target finding
	if not is_instance_valid(_target_player):
		_find_player()

	var target_h_vel := Vector3.ZERO
	if is_instance_valid(_target_player):
		var to_player: Vector3 = _target_player.global_position - global_position
		to_player.y = 0.0
		var dist: float = to_player.length()

		if dist < detection_range:
			# Look smoothly at player
			if dist > 0.1:
				var look_target: Vector3 = _target_player.global_position
				look_target.y = global_position.y
				look_at(look_target, Vector3.UP)

			if dist > attack_range:
				var dir: Vector3 = to_player.normalized()
				if _stagger_timer <= 0.0:
					target_h_vel = dir * move_speed
				
				# Movement animations
				if zombie_type == Type.RUNNER:
					_play_anim("RUN", 1.2)
				else:
					_play_anim("WALK", 1.1)
			else:
				if _attack_timer <= 0.0:
					_perform_attack()
				else:
					if _current_anim != "ATK":
						_play_anim("IDLE", 1.0)
		else:
			_play_anim("IDLE", 1.0)
	else:
		_play_anim("IDLE", 1.0)

	# Combine AI movement with physical knockback
	velocity.x = target_h_vel.x + _knockback_vel.x
	velocity.z = target_h_vel.z + _knockback_vel.z

	# Physical friction dampens knockback smoothly
	_knockback_vel.x = move_toward(_knockback_vel.x, 0.0, delta * 18.0)
	_knockback_vel.z = move_toward(_knockback_vel.z, 0.0, delta * 18.0)

	# Gravity & vertical velocity
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		if _knockback_vel.y > 0.1:
			velocity.y = _knockback_vel.y
			_knockback_vel.y = 0.0
		else:
			velocity.y = 0.0

	move_and_slide()


func _process_death_physics(delta: float) -> void:
	_collapse_timer += delta

	# Physical sliding backwards from death impulse
	velocity.x = _knockback_vel.x
	velocity.z = _knockback_vel.z
	_knockback_vel.x = move_toward(_knockback_vel.x, 0.0, delta * 12.0)
	_knockback_vel.z = move_toward(_knockback_vel.z, 0.0, delta * 12.0)

	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = 0.0

	move_and_slide()

	# After corpse settles, sink slightly and free
	if _collapse_timer > 3.0:
		position.y = maxf(-0.5, position.y - delta * 0.3)
	if _collapse_timer > 5.5:
		queue_free()


func _perform_attack() -> void:
	_attack_timer = attack_cooldown
	_play_anim("ATK", 1.3)

	if _sound_synth:
		_sound_synth.play_zombie_attack()

	if is_instance_valid(_target_player) and _target_player.has_method("take_damage"):
		_target_player.take_damage(attack_damage)


func alert_to_gunshot(gun_pos: Vector3) -> void:
	if is_dead:
		return
	detection_range = 95.0
	if _sound_synth and _rng.randf() > 0.5:
		_sound_synth.play_zombie_groan()


func take_damage(amount: float, is_headshot: bool = false, from_pos: Vector3 = Vector3.ZERO) -> void:
	if is_dead:
		return

	var final_dmg: float = amount * (2.5 if is_headshot else 1.0)
	current_health -= final_dmg

	# Flash bright red
	_flash_timer = 0.14
	for mi in _mesh_instances:
		mi.set_instance_shader_parameter("flash_intensity", 3.5)

	# Play reaction animation if surviving
	if current_health > 0.0:
		_play_anim("HIT", 1.5)
		_stagger_timer = 0.35 if is_headshot else 0.18

	# Sound feedback
	if _sound_synth:
		if is_headshot:
			_sound_synth.play_headshot()
		else:
			_sound_synth.play_hit_marker()

	# Real Physics Knockback:
	var push_dir: Vector3 = Vector3.ZERO
	if from_pos != Vector3.ZERO:
		push_dir = (global_position - from_pos).normalized()
	elif is_instance_valid(_target_player):
		push_dir = (global_position - _target_player.global_position).normalized()
	else:
		push_dir = -global_transform.basis.z

	push_dir.y = 0.0
	push_dir = push_dir.normalized()

	# Impulse scaling according to impact power
	var impulse_strength: float = 7.5
	var upward_pop: float = 0.0
	if amount >= 150.0:
		# RPG rocket blast, Railgun, or Shotgun point-blank: massive physical fling!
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

	# 3D Blood Splatter Particles & Ground Stains
	var hit_coord := global_position + Vector3(0.0, 1.45 if is_headshot else 1.05, 0.0)
	_spawn_blood_splatter(hit_coord, push_dir, is_headshot)

	if current_health <= 0.0:
		_die(is_headshot)


func _die(is_headshot: bool) -> void:
	if is_dead:
		return
	is_dead = true

	# Disable collision layer so player & bullets don't get blocked by corpse
	collision_layer = 0
	collision_mask = 1 # Keep floor collision so ragdoll slides on ground

	# Play death animation
	_play_anim("DEAD", 1.0)

	# Extra death fling backward
	_knockback_vel *= 1.35
	_knockback_vel.y += 2.0

	# Spawn larger blood pool on street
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

		# Velocity sprays out opposite to incoming shot with random cone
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
		_spawn_ground_blood_puddle(pos, is_headshot)


func _spawn_ground_blood_puddle(pos: Vector3, is_headshot: bool) -> void:
	var parent_scene := get_parent()
	if not parent_scene:
		return
	_init_blood_fx()

	# Limit max pooled blood puddles to prevent memory & drawcall bloat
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
	puddle.global_position = Vector3(pos.x, 0.025, pos.z)
	puddle.scale = Vector3(0.1, 1.0, 0.1)
	_active_puddles.append(puddle)

	var tween := puddle.create_tween()
	tween.tween_property(puddle, "scale", Vector3(target_r, 1.0, target_r), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Shrinks & frees cleanly after 8.0s while keeping single shared material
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
	# 1. Collision Shape
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.85
	col.shape = cap
	col.position.y = 0.92
	add_child(col)

	# 2. Instantiate 3D Model
	var model_scene: PackedScene = load("res://demo/assets/models/zombie/scene.gltf")
	if model_scene:
		_model_node = model_scene.instantiate() as Node3D
		# Face towards -Z (forward in Godot)
		_model_node.rotation_degrees.y = 180.0
		add_child(_model_node)

		# Find AnimationPlayer
		_anim_player = _model_node.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if _anim_player:
			_play_anim("IDLE", 1.0)

		# Apply Green Rotten Skin with Dark Blood Splatters
		_apply_green_undead_materials(_model_node)
	else:
		printerr("Failed to load zombie 3D model scene.gltf!")


func _apply_green_undead_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_inst: MeshInstance3D = node as MeshInstance3D
		# Single shared material instance for maximum batching & zero duplicate memory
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
