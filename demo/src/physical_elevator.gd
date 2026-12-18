extends Node3D
class_name PhysicalElevator

## Physical Animated 3D Elevator with Shaft, Sliding Doors, Call Buttons & Cabin Physics
## Smoothly transports the player vertically between ground lobby and rooftop/floors.

signal arrived_at_floor(floor_index: int, floor_y: float)
signal trip_started(target_floor_index: int)

enum State { IDLE_OPEN, CLOSING_DOORS, MOVING, OPENING_DOORS }

@export var elevator_name: String = "ЛИФТ"
@export var cabin_size: Vector3 = Vector3(4.2, 3.4, 4.2)
@export var travel_speed: float = 15.0
@export var is_mission_elevator: bool = false

var floor_heights: Array[float] = [0.35, 84.0]
var floor_names: Array[String] = ["1 этаж (Лобби)", "Крыша (Вертолётная площадка)"]
var current_floor_idx: int = 0
var target_floor_idx: int = 0
var state: State = State.IDLE_OPEN

var _cabin_body: AnimatableBody3D = null
var _door_left: MeshInstance3D = null
var _door_right: MeshInstance3D = null
var _door_col: CollisionShape3D = null
var _door_open_amount: float = 1.0
var _state_timer: float = 0.0
var _current_y: float = 0.35
var _start_y: float = 0.35
var _target_y: float = 0.35
var _trip_progress: float = 0.0
var _trip_duration: float = 1.0
var _sound_synth: Node = null
var _indicator_mat: StandardMaterial3D = null
var _call_markers: Array[Node3D] = []
var _shaft_root: Node3D = null
var _door_facing_z: float = 1.0 # +1 means doors open toward +Z


func configure(
	world_pos_xz: Vector3,
	floors_y: Array[float],
	names: Array[String],
	speed: float = 15.0,
	door_facing_z_sign: float = 1.0,
	sound_synth: Node = null,
	mission_el: bool = false,
	rot_y_deg: float = 0.0
) -> void:
	position = Vector3(world_pos_xz.x, 0.0, world_pos_xz.z)
	rotation_degrees.y = rot_y_deg
	floor_heights = floors_y.duplicate()
	floor_names = names.duplicate()
	travel_speed = speed
	_door_facing_z = door_facing_z_sign
	_sound_synth = sound_synth
	is_mission_elevator = mission_el
	if floor_heights.size() > 0:
		_current_y = floor_heights[0]


func _ready() -> void:
	_build_elevator_structure()
	_set_doors_open(1.0)


func _build_elevator_structure() -> void:
	var min_y: float = floor_heights[0] if floor_heights.size() > 0 else 0.35
	var max_y: float = floor_heights[floor_heights.size() - 1] if floor_heights.size() > 1 else 40.0
	var shaft_h: float = maxf(6.0, max_y - min_y + cabin_size.y + 1.5)

	var mat_brass := StandardMaterial3D.new()
	mat_brass.albedo_color = Color(0.82, 0.66, 0.24)
	mat_brass.metallic = 0.90
	mat_brass.roughness = 0.22

	var mat_steel := StandardMaterial3D.new()
	mat_steel.albedo_color = Color(0.22, 0.24, 0.28)
	mat_steel.metallic = 0.85
	mat_steel.roughness = 0.32

	var mat_floor := StandardMaterial3D.new()
	mat_floor.albedo_color = Color(0.16, 0.16, 0.19)
	mat_floor.roughness = 0.55
	mat_floor.metallic = 0.25

	var mat_glass := StandardMaterial3D.new()
	mat_glass.albedo_color = Color(0.55, 0.78, 0.96, 0.28)
	mat_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_glass.roughness = 0.08
	mat_glass.metallic = 0.2

	_indicator_mat = StandardMaterial3D.new()
	_indicator_mat.albedo_color = Color(0.15, 0.95, 0.40)
	_indicator_mat.emission_enabled = true
	_indicator_mat.emission = Color(0.15, 0.95, 0.40)
	_indicator_mat.emission_energy_multiplier = 4.0

	# 1. Vertical Steel Corner Guide Rails (Shaft)
	_shaft_root = Node3D.new()
	_shaft_root.name = "ElevatorShaft"
	add_child(_shaft_root)

	var hx: float = cabin_size.x * 0.5 + 0.16
	var hz: float = cabin_size.z * 0.5 + 0.16
	var rail_mesh := BoxMesh.new()
	rail_mesh.size = Vector3(0.22, shaft_h, 0.22)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var rail := MeshInstance3D.new()
			rail.mesh = rail_mesh
			rail.material_override = mat_brass if is_mission_elevator else mat_steel
			rail.position = Vector3(sx * hx, min_y + shaft_h * 0.5 - 0.2, sz * hz)
			_shaft_root.add_child(rail)

	# Shaft Floor Landings & Call Button Pedestals at each stop
	for f_idx in range(floor_heights.size()):
		var fy: float = floor_heights[f_idx]
		# Landing threshold plate
		var sill := MeshInstance3D.new()
		var s_box := BoxMesh.new()
		s_box.size = Vector3(cabin_size.x + 0.8, 0.20, 1.8)
		sill.mesh = s_box
		sill.material_override = mat_steel
		sill.position = Vector3(0.0, fy - 0.094, _door_facing_z * (cabin_size.z * 0.5 + 0.94))
		_shaft_root.add_child(sill)

		var sill_body := StaticBody3D.new()
		var sill_col := CollisionShape3D.new()
		var sb := BoxShape3D.new()
		sb.size = s_box.size
		sill_col.shape = sb
		sill_body.position = sill.position
		sill_body.add_child(sill_col)
		_shaft_root.add_child(sill_body)

		# Call Button Pedestal next to door
		var ped := Node3D.new()
		ped.position = Vector3(cabin_size.x * 0.5 + 0.35, fy, _door_facing_z * (cabin_size.z * 0.5 + 0.90))
		_shaft_root.add_child(ped)

		var post := MeshInstance3D.new()
		var p_box := BoxMesh.new()
		p_box.size = Vector3(0.22, 1.25, 0.22)
		post.mesh = p_box
		post.material_override = mat_steel
		post.position.y = 0.625
		ped.add_child(post)

		var btn := MeshInstance3D.new()
		var b_box := BoxMesh.new()
		b_box.size = Vector3(0.14, 0.22, 0.14)
		btn.mesh = b_box
		btn.material_override = _indicator_mat
		btn.position = Vector3(0.0, 1.15, _door_facing_z * 0.08)
		ped.add_child(btn)

		_call_markers.append(ped)

	# 2. Moving Elevator Cabin (AnimatableBody3D with sync_to_physics)
	_cabin_body = AnimatableBody3D.new()
	_cabin_body.name = "ElevatorCabin"
	_cabin_body.sync_to_physics = true
	_cabin_body.collision_layer = 1
	_cabin_body.collision_mask = 0
	_cabin_body.position = Vector3(0.0, _current_y, 0.0)
	add_child(_cabin_body)

	# Floor platform (thick enough to prevent tunneling at high descent/ascent speeds)
	var fl_thick: float = 0.44
	var fl_mesh := MeshInstance3D.new()
	var fl_box := BoxMesh.new()
	fl_box.size = Vector3(cabin_size.x, fl_thick, cabin_size.z)
	fl_mesh.mesh = fl_box
	fl_mesh.material_override = mat_floor
	fl_mesh.position.y = -fl_thick * 0.5
	_cabin_body.add_child(fl_mesh)

	var fl_col := CollisionShape3D.new()
	var fl_shape := BoxShape3D.new()
	fl_shape.size = fl_box.size
	fl_col.shape = fl_shape
	fl_col.position.y = -fl_thick * 0.5
	_cabin_body.add_child(fl_col)

	# Ceiling canopy
	var ceil_mesh := MeshInstance3D.new()
	var ceil_box := BoxMesh.new()
	ceil_box.size = Vector3(cabin_size.x, 0.22, cabin_size.z)
	ceil_mesh.mesh = ceil_box
	ceil_mesh.material_override = mat_brass if is_mission_elevator else mat_steel
	ceil_mesh.position.y = cabin_size.y + 0.11
	_cabin_body.add_child(ceil_mesh)

	# Warm interior cabin light
	var cab_light := OmniLight3D.new()
	cab_light.light_color = Color(1.0, 0.92, 0.72)
	cab_light.light_energy = 2.6
	cab_light.omni_range = 8.0
	cab_light.shadow_enabled = false
	cab_light.distance_fade_enabled = true
	cab_light.distance_fade_begin = 45.0
	cab_light.position.y = cabin_size.y - 0.25
	_cabin_body.add_child(cab_light)

	# Corner posts + Glass side/back walls with physical side colliders so player doesn't fall out
	var wall_t: float = 0.12
	var side_specs: Array[Dictionary] = [
		# Left & Right glass walls
		{"pos": Vector3(-cabin_size.x * 0.5 + wall_t * 0.5, cabin_size.y * 0.5, 0.0), "size": Vector3(wall_t, cabin_size.y, cabin_size.z)},
		{"pos": Vector3(cabin_size.x * 0.5 - wall_t * 0.5, cabin_size.y * 0.5, 0.0), "size": Vector3(wall_t, cabin_size.y, cabin_size.z)},
		# Back glass wall (opposite door side)
		{"pos": Vector3(0.0, cabin_size.y * 0.5, -_door_facing_z * (cabin_size.z * 0.5 - wall_t * 0.5)), "size": Vector3(cabin_size.x, cabin_size.y, wall_t)},
	]
	for ws in side_specs:
		var w_mi := MeshInstance3D.new()
		var w_box := BoxMesh.new()
		w_box.size = ws["size"]
		w_mi.mesh = w_box
		w_mi.material_override = mat_glass
		w_mi.position = ws["pos"]
		_cabin_body.add_child(w_mi)

		var w_col := CollisionShape3D.new()
		var w_sh := BoxShape3D.new()
		w_sh.size = ws["size"]
		w_col.shape = w_sh
		w_col.position = ws["pos"]
		_cabin_body.add_child(w_col)

	# Brass Waist Handrails inside cabin
	for rx in [-cabin_size.x * 0.5 + 0.18, cabin_size.x * 0.5 - 0.18]:
		var hr := MeshInstance3D.new()
		var hb := BoxMesh.new()
		hb.size = Vector3(0.08, 0.08, cabin_size.z - 0.4)
		hr.mesh = hb
		hr.material_override = mat_brass
		hr.position = Vector3(rx, 1.05, 0.0)
		_cabin_body.add_child(hr)

	# Glowing Control Panel inside cabin
	var ctrl_panel := MeshInstance3D.new()
	var cp_box := BoxMesh.new()
	cp_box.size = Vector3(0.16, 0.65, 0.35)
	ctrl_panel.mesh = cp_box
	ctrl_panel.material_override = _indicator_mat
	ctrl_panel.position = Vector3(cabin_size.x * 0.5 - 0.20, 1.30, _door_facing_z * (cabin_size.z * 0.25))
	_cabin_body.add_child(ctrl_panel)

	# Sliding Front Safety Doors (close while elevator is moving)
	var door_z: float = _door_facing_z * (cabin_size.z * 0.5 - 0.08)
	var half_door_w: float = (cabin_size.x - 0.3) * 0.5

	_door_left = MeshInstance3D.new()
	var dl_box := BoxMesh.new()
	dl_box.size = Vector3(half_door_w, cabin_size.y - 0.2, 0.10)
	_door_left.mesh = dl_box
	_door_left.material_override = mat_glass
	_door_left.position = Vector3(-half_door_w * 0.5, cabin_size.y * 0.5, door_z)
	_cabin_body.add_child(_door_left)

	_door_right = MeshInstance3D.new()
	_door_right.mesh = dl_box
	_door_right.material_override = mat_glass
	_door_right.position = Vector3(half_door_w * 0.5, cabin_size.y * 0.5, door_z)
	_cabin_body.add_child(_door_right)

	# Door safety barrier collider (enabled when moving so player doesn't step off mid-ride)
	_door_col = CollisionShape3D.new()
	var d_shape := BoxShape3D.new()
	d_shape.size = Vector3(cabin_size.x - 0.2, cabin_size.y, 0.16)
	_door_col.shape = d_shape
	_door_col.position = Vector3(0.0, cabin_size.y * 0.5, door_z)
	_door_col.disabled = true
	_cabin_body.add_child(_door_col)


func _physics_process(delta: float) -> void:
	match state:
		State.CLOSING_DOORS:
			_door_open_amount = move_toward(_door_open_amount, 0.0, delta * 3.2)
			_set_doors_open(_door_open_amount)
			if _door_open_amount <= 0.01:
				_door_open_amount = 0.0
				_set_doors_open(0.0)
				if _door_col:
					_door_col.disabled = false
				_start_y = _current_y
				_target_y = floor_heights[target_floor_idx]
				var dist: float = absf(_target_y - _start_y)
				_trip_duration = maxf(0.8, dist / maxf(1.0, travel_speed))
				_trip_progress = 0.0
				state = State.MOVING
				trip_started.emit(target_floor_idx)
				if _indicator_mat:
					_indicator_mat.emission = Color(1.0, 0.72, 0.12) # Amber moving

		State.MOVING:
			_trip_progress = minf(1.0, _trip_progress + delta / _trip_duration)
			# Smooth S-curve acceleration & deceleration
			var eased: float = _trip_progress * _trip_progress * (3.0 - 2.0 * _trip_progress)
			var next_y: float = lerpf(_start_y, _target_y, eased)
			var dy: float = next_y - _current_y
			_current_y = next_y
			if _cabin_body:
				_cabin_body.position.y = _current_y

			# Carry any CharacterBody3D standing inside cabin cleanly on both ascent & descent
			_carry_bodies_inside_cabin(dy)

			if _trip_progress >= 1.0:
				_current_y = _target_y
				if _cabin_body:
					_cabin_body.position.y = _current_y
				current_floor_idx = target_floor_idx
				state = State.OPENING_DOORS
				if _door_col:
					_door_col.disabled = true
				if _sound_synth and _sound_synth.has_method("play_elevator_ding"):
					_sound_synth.play_elevator_ding()
				if _indicator_mat:
					_indicator_mat.emission = Color(0.15, 0.95, 0.40) # Green arrived

		State.OPENING_DOORS:
			_door_open_amount = move_toward(_door_open_amount, 1.0, delta * 3.0)
			_set_doors_open(_door_open_amount)
			if _door_open_amount >= 0.99:
				_door_open_amount = 1.0
				_set_doors_open(1.0)
				state = State.IDLE_OPEN
				arrived_at_floor.emit(current_floor_idx, _current_y)


func _carry_bodies_inside_cabin(dy: float) -> void:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	for p in players:
		if is_instance_valid(p) and p is CharacterBody3D:
			var cb := p as CharacterBody3D
			if is_point_inside_cabin(cb.global_position):
				if cb.global_position.y <= _current_y + 0.55:
					cb.global_position.y += dy
					cb.global_position.y = maxf(cb.global_position.y, _current_y + 0.02)
					if cb.velocity.y < 0.0:
						cb.velocity.y = 0.0


func _nudge_players_away_from_door() -> void:
	var safe_z: float = cabin_size.z * 0.5 - 0.68
	for p in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(p) and p is CharacterBody3D:
			var cb := p as CharacterBody3D
			if is_point_inside_cabin(cb.global_position):
				var lp: Vector3 = to_local(cb.global_position)
				if _door_facing_z > 0.0 and lp.z > safe_z:
					lp.z = safe_z
					cb.global_position = to_global(lp)
				elif _door_facing_z < 0.0 and lp.z < -safe_z:
					lp.z = -safe_z
					cb.global_position = to_global(lp)


func _set_doors_open(open_amt: float) -> void:
	var half_w: float = (cabin_size.x - 0.3) * 0.5
	var slide_dist: float = open_amt * (half_w * 0.92)
	if _door_left:
		_door_left.position.x = -half_w * 0.5 - slide_dist
	if _door_right:
		_door_right.position.x = half_w * 0.5 + slide_dist


func is_point_inside_cabin(world_pos: Vector3) -> bool:
	var local_pos: Vector3 = to_local(world_pos)
	var dx: float = absf(local_pos.x)
	var dz: float = absf(local_pos.z)
	var dy: float = local_pos.y - _current_y
	return dx <= cabin_size.x * 0.52 and dz <= cabin_size.z * 0.52 and dy >= -0.6 and dy <= cabin_size.y + 0.5


func get_cabin_world_position() -> Vector3:
	return global_position + Vector3(0.0, _current_y, 0.0)


func get_interaction_prompt(player_pos: Vector3) -> String:
	if state != State.IDLE_OPEN:
		if is_point_inside_cabin(player_pos):
			return "Лифт в движении... (Высота %.0f м)" % _current_y
		return ""

	if is_point_inside_cabin(player_pos):
		var next_idx: int = (current_floor_idx + 1) % floor_heights.size()
		var dest_name: String = floor_names[next_idx] if next_idx < floor_names.size() else ("Этаж %d" % (next_idx + 1))
		return "Нажмите [E] — Лифт: ехать на «%s»" % dest_name

	# Check if near any floor call button pedestal or entrance
	for f_idx in range(floor_heights.size()):
		var fy: float = floor_heights[f_idx]
		var entrance_pos := to_global(Vector3(0.0, fy, _door_facing_z * (cabin_size.z * 0.5 + 1.25)))
		if absf(player_pos.y - fy) < 3.5 and player_pos.distance_to(entrance_pos) < 5.0:
			if f_idx != current_floor_idx:
				return "Нажмите [E] — Вызвать лифт (%s)" % elevator_name
			else:
				return "Войдите в кабину лифта и нажмите [E]"
	return ""


func try_interact(player_pos: Vector3) -> bool:
	if state != State.IDLE_OPEN:
		return false

	# 1. Inside cabin -> ride to next floor
	if is_point_inside_cabin(player_pos):
		_nudge_players_away_from_door()
		target_floor_idx = (current_floor_idx + 1) % floor_heights.size()
		state = State.CLOSING_DOORS
		if _sound_synth and _sound_synth.has_method("play_elevator_move"):
			_sound_synth.play_elevator_move()
		return true

	# 2. Outside at call button -> summon cabin to this floor
	for f_idx in range(floor_heights.size()):
		var fy: float = floor_heights[f_idx]
		var entrance_pos := to_global(Vector3(0.0, fy, _door_facing_z * (cabin_size.z * 0.5 + 1.25)))
		if absf(player_pos.y - fy) < 3.5 and player_pos.distance_to(entrance_pos) < 5.0 and f_idx != current_floor_idx:
			target_floor_idx = f_idx
			state = State.CLOSING_DOORS
			if _sound_synth and _sound_synth.has_method("play_elevator_move"):
				_sound_synth.play_elevator_move()
			return true

	return false
