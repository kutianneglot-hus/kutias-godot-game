extends Node3D

## High-Explosive RPG Rocket Projectile
## Travels forward, creates glowing exhaust, and detonates on impact
## with area-of-effect damage, shockwave, and screen shake.

@export var speed: float = 52.0
@export var damage: float = 380.0
@export var blast_radius: float = 11.0
@export var max_lifetime: float = 5.0

var _sound_synth: Node = null
var _shooter: Node3D = null
var _time_alive: float = 0.0
var _exploded: bool = false
var _tail_light: OmniLight3D = null
var _smoke_timer: float = 0.0


func setup(sound_synth: Node, shooter: Node3D) -> void:
	_sound_synth = sound_synth
	_shooter = shooter


func _ready() -> void:
	_build_rocket_mesh()


func _physics_process(delta: float) -> void:
	if _exploded:
		return

	_time_alive += delta
	if _time_alive >= max_lifetime:
		_explode(global_position)
		return

	var move_vec: Vector3 = -global_transform.basis.z * speed * delta
	var current_pos: Vector3 = global_position
	var next_pos: Vector3 = current_pos + move_vec

	# Raycast check for collision along flight path
	var space_state := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(current_pos, next_pos)
	query.collision_mask = 1 | 4 | 8
	query.collide_with_areas = true
	query.collide_with_bodies = true
	if is_instance_valid(_shooter):
		query.exclude = [_shooter, self]
	else:
		query.exclude = [self]

	var hit := space_state.intersect_ray(query)
	if hit:
		_explode(hit["position"])
	else:
		global_position = next_pos
		# Pulsate exhaust flame
		if _tail_light:
			_tail_light.light_energy = randf_range(3.5, 6.5)


func _explode(hit_pos: Vector3) -> void:
	if _exploded:
		return
	_exploded = true
	global_position = hit_pos

	# 1. Sound
	if _sound_synth and _sound_synth.has_method("play_explosion"):
		_sound_synth.play_explosion()

	# 2. Visual Explosion Sphere
	_spawn_explosion_visuals(hit_pos)

	# 3. Area of Effect Damage to all Zombies
	var zombies := get_tree().get_nodes_in_group("zombies")
	for z in zombies:
		if is_instance_valid(z) and z.has_method("take_damage"):
			var dist: float = hit_pos.distance_to(z.global_position)
			if dist <= blast_radius:
				var falloff: float = clampf(1.0 - (dist / blast_radius), 0.25, 1.0)
				var splash_dmg: float = damage * falloff
				z.take_damage(splash_dmg, dist < 2.0, hit_pos)

	# 4. Alert any surviving zombies in large radius
	for z in zombies:
		if is_instance_valid(z) and z.has_method("alert_to_gunshot"):
			if hit_pos.distance_to(z.global_position) <= 65.0:
				z.alert_to_gunshot(hit_pos)

	# Hide rocket body and clean up after explosion effects
	for c in get_children():
		if c is MeshInstance3D and c.name != "ExplosionSphere" and c.name != "ShockwaveRing":
			c.visible = false
	if _tail_light:
		_tail_light.visible = false

	get_tree().create_timer(0.45).timeout.connect(queue_free)


func _spawn_explosion_visuals(pos: Vector3) -> void:
	# Expanding fiery blast sphere
	var blast := MeshInstance3D.new()
	blast.name = "ExplosionSphere"
	var s_mesh := SphereMesh.new()
	s_mesh.radius = 1.0
	s_mesh.height = 2.0
	blast.mesh = s_mesh

	var b_mat := StandardMaterial3D.new()
	b_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	b_mat.albedo_color = Color(1.0, 0.45, 0.08, 0.85)
	b_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	blast.material_override = b_mat
	blast.position = Vector3.ZERO
	add_child(blast)

	# Shockwave ring
	var ring := MeshInstance3D.new()
	ring.name = "ShockwaveRing"
	var t_mesh := TorusMesh.new()
	t_mesh.inner_radius = 0.8
	t_mesh.outer_radius = 1.2
	ring.mesh = t_mesh
	var r_mat := StandardMaterial3D.new()
	r_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	r_mat.albedo_color = Color(1.0, 0.85, 0.35, 0.9)
	r_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = r_mat
	ring.rotation_degrees.x = 90.0
	add_child(ring)

	# Intense flash light
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.65, 0.2)
	flash.light_energy = 16.0
	flash.omni_range = blast_radius * 1.8
	add_child(flash)

	# Animate expansion via tween
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(blast, "scale", Vector3(blast_radius * 0.9, blast_radius * 0.9, blast_radius * 0.9), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(b_mat, "albedo_color:a", 0.0, 0.35)
	tween.tween_property(ring, "scale", Vector3(blast_radius * 1.3, blast_radius * 1.3, blast_radius * 1.3), 0.30)
	tween.tween_property(r_mat, "albedo_color:a", 0.0, 0.30)
	tween.tween_property(flash, "light_energy", 0.0, 0.25)


func _build_rocket_mesh() -> void:
	# Rocket Body (Olive green cylinder)
	var body := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.08
	cyl.bottom_radius = 0.08
	cyl.height = 0.75
	body.mesh = cyl
	body.rotation_degrees.x = 90.0
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.28, 0.35, 0.22)
	body_mat.metallic = 0.7
	body_mat.roughness = 0.4
	body.material_override = body_mat
	add_child(body)

	# Warhead Nose Cone (Red/Orange tip)
	var nose := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.12
	cone.height = 0.32
	nose.mesh = cone
	nose.rotation_degrees.x = 90.0
	nose.position = Vector3(0.0, 0.0, -0.52)
	var nose_mat := StandardMaterial3D.new()
	nose_mat.albedo_color = Color(0.85, 0.25, 0.15)
	nose.material_override = nose_mat
	add_child(nose)

	# Tail Exhaust Thruster Light
	_tail_light = OmniLight3D.new()
	_tail_light.position = Vector3(0.0, 0.0, 0.45)
	_tail_light.light_color = Color(1.0, 0.6, 0.15)
	_tail_light.light_energy = 5.0
	_tail_light.omni_range = 6.0
	add_child(_tail_light)
