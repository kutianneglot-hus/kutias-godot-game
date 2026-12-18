@tool
extends Node3D
class_name NewYorkCity

## Realistic Manhattan / City Simulation Builder
## Features:
## - Clean non-overlapping road grid (NS avenues, EW streets, dedicated intersections, anti-aliased markings)
## - Downloaded CC0 3D models: cars, trucks, commercial skyscrapers, industrial buildings, suburban houses, trees, urban props, furniture
## - Enterable furnished building interiors with real doorways, lighting, and interior loot spots
## - Physical Elevators (AnimatableBody3D cabins + glass shafts) for main extraction tower & mid-rise overlook
## - World Quarantine Perimeter Boundaries (barricades, fortified fences, invisible collision walls)
## - Multi-surface GLB static batching for silky-smooth 60+ FPS

const SIDEWALK_TOP_Y: float = 0.16

@export var city_grid_x: int = 5
@export var city_grid_z: int = 5
@export var block_width: float = 72.0
@export var block_depth: float = 52.0
@export var avenue_width: float = 26.0
@export var street_width: float = 20.0
@export var sidewalk_width: float = 3.8

# Level configuration (applied from GameConfig or configure_city)
var _level_theme: String = "manhattan"
var _city_seed: int = 20261112
var _rooftop_height: float = 84.0
var _road_wetness: float = 0.45
var _has_built_runtime: bool = false
var _built_theme: String = ""
var _built_seed: int = -1
var _built_rooftop_h: float = -1.0

# Materials
var _mat_road_ns: ShaderMaterial
var _mat_road_ew: ShaderMaterial
var _mat_road_inter: ShaderMaterial
var _mat_sidewalk: StandardMaterial3D
var _mat_curb: StandardMaterial3D
var _mat_window_office: ShaderMaterial
var _mat_window_residential: ShaderMaterial
var _mat_glass_tower: StandardMaterial3D
var _mat_glass_gold: StandardMaterial3D
var _mat_brick_brownstone: StandardMaterial3D
var _mat_limestone: StandardMaterial3D
var _mat_granite_dark: StandardMaterial3D
var _mat_metal_dark: StandardMaterial3D
var _mat_metal_steel: StandardMaterial3D
var _mat_brass_gold: StandardMaterial3D
var _mat_interior_wall: StandardMaterial3D
var _mat_interior_floor: StandardMaterial3D
var _mat_interior_wood: StandardMaterial3D
var _mat_interior_ceiling: StandardMaterial3D
var _mat_lobby_glass: StandardMaterial3D
var _mat_helipad: StandardMaterial3D
var _mat_taxi_light: StandardMaterial3D
var _mat_water_tower_wood: StandardMaterial3D
var _mat_water_tower_iron: StandardMaterial3D
var _mat_spire_metal: StandardMaterial3D
var _mat_beacon_red: StandardMaterial3D
var _mat_park_grass: StandardMaterial3D
var _mat_park_path: StandardMaterial3D
var _mat_park_wall: StandardMaterial3D
var _mat_street_lamp: StandardMaterial3D
var _mat_subway_green: StandardMaterial3D
var _mat_subway_globe: StandardMaterial3D
var _mat_steam_pipe: StandardMaterial3D
var _mat_fire_hydrant: StandardMaterial3D
var _mat_kiosk_body: StandardMaterial3D
var _mat_tl_red_on: StandardMaterial3D
var _mat_tl_yellow_on: StandardMaterial3D
var _mat_tl_green_on: StandardMaterial3D
var _mat_tl_off: StandardMaterial3D
var _mat_taxi_yellow_pole: StandardMaterial3D

var _shader_billboard: Shader
var _mat_bb_google_pixel: ShaderMaterial
var _mat_bb_google_search: ShaderMaterial
var _mat_bb_google_gemini_vert: ShaderMaterial
var _mat_bb_coca_cola: ShaderMaterial
var _mat_bb_coca_cola_vert: ShaderMaterial
var _mat_bb_nasdaq: ShaderMaterial
var _mat_bb_broadway: ShaderMaterial
var _mat_bb_nike: ShaderMaterial
var _mat_kiosk_screen: ShaderMaterial
var _mat_street_signs: StandardMaterial3D
var _mat_bedrock: StandardMaterial3D
var _shared_awning_mats: Array[StandardMaterial3D] = []
var _shared_ped_coat_mats: Array[StandardMaterial3D] = []
var _shared_ped_head_mat: StandardMaterial3D
var _shared_ped_pants_mat: StandardMaterial3D
var _shared_lens_mesh: SphereMesh
var _shared_ped_torso_mesh: BoxMesh
var _shared_ped_head_mesh: SphereMesh
var _shared_ped_leg_mesh: BoxMesh
var _shared_steam_mesh: SphereMesh

# GLB Scene Cache
var _glb_cache: Dictionary = {}

# Scene Roots
var _skyscrapers_root: Node3D
var _streets_root: Node3D
var _vehicles_root: Node3D
var _static_cars_root: Node3D
var _pedestrians_root: Node3D
var _props_root: Node3D
var _steam_root: Node3D
var _park_root: Node3D
var _lights_root: Node3D
var _traffic_lights_root: Node3D
var _interiors_root: Node3D
var _boundary_root: Node3D
var _elevators_root: Node3D
var _colliders_root: StaticBody3D

# Dynamic State
var _beacon_lights: Array[MeshInstance3D] = []
var _street_lights: Array[OmniLight3D] = []
var _tl_batch_ns_red: MeshInstance3D = null
var _tl_batch_ns_yel: MeshInstance3D = null
var _tl_batch_ns_grn: MeshInstance3D = null
var _tl_batch_ew_red: MeshInstance3D = null
var _tl_batch_ew_yel: MeshInstance3D = null
var _tl_batch_ew_grn: MeshInstance3D = null
var _moving_vehicles: Array[Dictionary] = []
var _pedestrians: Array[Dictionary] = []
var _steam_puffs: Array[Dictionary] = []
var _elevators: Array[PhysicalElevator] = []

var _traffic_cycle_timer: float = 0.0
var _beacon_timer: float = 0.0
var _sky3d_node: Node = null
var _last_beacon_active: int = -1
var _last_night_state: int = -1
var _traffic_state: int = 0

# World & Gameplay Metadata exported to ZombieGameManager
var _world_bounds: Rect2 = Rect2(-268.0, -198.0, 510.0, 376.0)
var _target_tower_info: Dictionary = {}
var _interior_loot_spots: Array[Dictionary] = []
var _sound_synth: Node = null


func configure_city(level_data: Dictionary, sound_synth: Node = null) -> void:
	_level_theme = str(level_data.get("theme", "manhattan"))
	_city_seed = int(level_data.get("city_seed", 20261112))
	_rooftop_height = float(level_data.get("rooftop_height", 84.0))
	_road_wetness = float(level_data.get("wetness", 0.45))
	_sound_synth = sound_synth


func _ready() -> void:
	if not Engine.is_editor_hint():
		if _has_built_runtime:
			return
		var lvl: Dictionary = GameConfig.get_level_data()
		configure_city(lvl, _sound_synth)
	_init_materials()
	_build_city()
	_find_sky3d()
	if not Engine.is_editor_hint():
		_has_built_runtime = true
		_built_theme = _level_theme
		_built_seed = _city_seed
		_built_rooftop_h = _rooftop_height


func ensure_built(level_data: Dictionary, sound_synth: Node = null) -> void:
	var req_theme: String = str(level_data.get("theme", "manhattan"))
	var req_seed: int = int(level_data.get("city_seed", 20261112))
	var req_roof: float = float(level_data.get("rooftop_height", 84.0))
	if _has_built_runtime and _built_theme == req_theme and _built_seed == req_seed and is_equal_approx(_built_rooftop_h, req_roof):
		_sound_synth = sound_synth
		for el in _elevators:
			if is_instance_valid(el):
				el._sound_synth = sound_synth
		return
	rebuild_for_level(level_data, sound_synth)


func rebuild_for_level(level_data: Dictionary, sound_synth: Node = null) -> void:
	configure_city(level_data, sound_synth)
	_init_materials()
	_build_city()
	_find_sky3d()
	_has_built_runtime = true
	_built_theme = _level_theme
	_built_seed = _city_seed
	_built_rooftop_h = _rooftop_height


func get_world_bounds() -> Rect2:
	return _world_bounds


func get_target_tower_info() -> Dictionary:
	return _target_tower_info


func get_elevators() -> Array[PhysicalElevator]:
	return _elevators


func get_interior_loot_spots() -> Array[Dictionary]:
	return _interior_loot_spots


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_update_traffic_lights(delta)
	_update_vehicles(delta)
	_update_pedestrians(delta)
	_update_steam(delta)


func _process(delta: float) -> void:
	_beacon_timer += delta * 2.5
	var beacon_active: int = 1 if fmod(_beacon_timer, 2.0) < 1.0 else 0
	if beacon_active != _last_beacon_active:
		_last_beacon_active = beacon_active
		if _mat_beacon_red:
			_mat_beacon_red.emission_energy_multiplier = 12.0 if beacon_active == 1 else 0.0

	if not is_instance_valid(_sky3d_node):
		_find_sky3d()

	if is_instance_valid(_sky3d_node):
		var time_val: float = _sky3d_node.get("current_time") if "current_time" in _sky3d_node else 12.0
		var night_state: int = 1 if (time_val < 6.2 or time_val > 18.8) else 0
		if night_state != _last_night_state:
			_last_night_state = night_state
			var night_factor: float = 1.0 if night_state == 1 else 0.08
			for light in _street_lights:
				if is_instance_valid(light):
					light.light_energy = 3.2 * night_factor


func _find_sky3d() -> void:
	_sky3d_node = get_node_or_null("../Sky3D")
	if _sky3d_node == null:
		var parent := get_parent()
		if parent:
			_sky3d_node = parent.get_node_or_null("Sky3D")


# ---------------------------------------------------------------------------
# Model & Texture Loading Helpers
# ---------------------------------------------------------------------------

func _load_glb(rel_path: String) -> PackedScene:
	var full_path: String = "res://demo/assets/models/downloaded/" + rel_path
	if _glb_cache.has(full_path):
		return _glb_cache[full_path]
	if ResourceLoader.exists(full_path):
		var res := ResourceLoader.load(full_path)
		if res is PackedScene:
			_glb_cache[full_path] = res
			return res
	return null


func _spawn_glb(rel_path: String, parent: Node3D, pos: Vector3, rot_y_deg: float = 0.0, scale_factor: float = 1.0, cast_shadows: bool = false) -> Node3D:
	var ps: PackedScene = _load_glb(rel_path)
	if ps == null:
		return null
	var inst: Node3D = ps.instantiate() as Node3D
	if inst == null:
		return null
	inst.position = pos
	inst.rotation_degrees.y = rot_y_deg
	inst.scale = Vector3(scale_factor, scale_factor, scale_factor)
	if not cast_shadows:
		_disable_shadows_recursive(inst)
	parent.add_child(inst)
	return inst


func _disable_shadows_recursive(node: Node) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ch in node.get_children():
		_disable_shadows_recursive(ch)


func _load_tex(rel_path: String) -> Texture2D:
	var path: String = "res://" + rel_path
	if ResourceLoader.exists(path):
		var res: Resource = ResourceLoader.load(path)
		if res is Texture2D:
			return res
	var global_p: String = ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(global_p):
		var img: Image = Image.load_from_file(global_p)
		if img != null:
			return ImageTexture.create_from_image(img)
	return null


func _make_billboard_mat(tex: Texture2D, emission: float = 3.6, scanline: float = 0.1) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = _shader_billboard
	if tex != null:
		sm.set_shader_parameter("billboard_texture", tex)
	sm.set_shader_parameter("emission_energy", emission)
	sm.set_shader_parameter("scanline_intensity", scanline)
	sm.set_shader_parameter("grid_intensity", 0.06)
	sm.set_shader_parameter("led_density", 400.0)
	sm.set_shader_parameter("is_illuminated", true)
	return sm


func _init_materials() -> void:
	var road_shader: Shader = load("res://demo/assets/shaders/road.gdshader")
	var facade_shader: Shader = load("res://demo/assets/shaders/skyscraper_facade.gdshader")
	_shader_billboard = load("res://demo/assets/shaders/real_billboard.gdshader")

	# Separate calibrated road shaders (NS avenue, EW street, Intersection) - ZERO UV stretch!
	_mat_road_ns = ShaderMaterial.new()
	_mat_road_ns.shader = road_shader
	_mat_road_ns.set_shader_parameter("asphalt_color", Color(0.10, 0.105, 0.12))
	_mat_road_ns.set_shader_parameter("road_width", avenue_width)
	_mat_road_ns.set_shader_parameter("road_length", block_depth)
	_mat_road_ns.set_shader_parameter("wetness", _road_wetness)
	_mat_road_ns.set_shader_parameter("is_intersection", false)

	_mat_road_ew = ShaderMaterial.new()
	_mat_road_ew.shader = road_shader
	_mat_road_ew.set_shader_parameter("asphalt_color", Color(0.10, 0.105, 0.12))
	_mat_road_ew.set_shader_parameter("road_width", street_width)
	_mat_road_ew.set_shader_parameter("road_length", block_width)
	_mat_road_ew.set_shader_parameter("wetness", _road_wetness)
	_mat_road_ew.set_shader_parameter("is_intersection", false)

	_mat_road_inter = ShaderMaterial.new()
	_mat_road_inter.shader = road_shader
	_mat_road_inter.set_shader_parameter("asphalt_color", Color(0.095, 0.10, 0.115))
	_mat_road_inter.set_shader_parameter("road_width", avenue_width)
	_mat_road_inter.set_shader_parameter("road_length", street_width)
	_mat_road_inter.set_shader_parameter("wetness", _road_wetness)
	_mat_road_inter.set_shader_parameter("is_intersection", true)

	_mat_sidewalk = StandardMaterial3D.new()
	_mat_sidewalk.albedo_color = Color(0.66, 0.67, 0.69)
	_mat_sidewalk.roughness = 0.85

	_mat_curb = StandardMaterial3D.new()
	_mat_curb.albedo_color = Color(0.42, 0.43, 0.46)
	_mat_curb.roughness = 0.88

	_mat_window_office = ShaderMaterial.new()
	_mat_window_office.shader = facade_shader
	_mat_window_office.set_shader_parameter("wall_color", Color(0.14, 0.15, 0.18))
	_mat_window_office.set_shader_parameter("window_lit_color", Color(1.0, 0.88, 0.58))
	_mat_window_office.set_shader_parameter("window_cool_color", Color(0.72, 0.88, 1.0))
	_mat_window_office.set_shader_parameter("window_scale_x", 3.0)
	_mat_window_office.set_shader_parameter("window_scale_y", 6.0)
	_mat_window_office.set_shader_parameter("night_emission_boost", 3.0 if _level_theme != "night_downtown" else 3.8)

	_mat_window_residential = ShaderMaterial.new()
	_mat_window_residential.shader = facade_shader
	_mat_window_residential.set_shader_parameter("wall_color", Color(0.26, 0.20, 0.18))
	_mat_window_residential.set_shader_parameter("window_lit_color", Color(1.0, 0.82, 0.48))
	_mat_window_residential.set_shader_parameter("window_cool_color", Color(0.9, 0.9, 0.9))
	_mat_window_residential.set_shader_parameter("window_scale_x", 2.2)
	_mat_window_residential.set_shader_parameter("window_scale_y", 4.0)
	_mat_window_residential.set_shader_parameter("night_emission_boost", 2.4)

	_mat_glass_tower = StandardMaterial3D.new()
	_mat_glass_tower.albedo_color = Color(0.10, 0.22, 0.36, 0.92)
	_mat_glass_tower.metallic = 0.92
	_mat_glass_tower.roughness = 0.06
	_mat_glass_tower.emission_enabled = true
	_mat_glass_tower.emission = Color(0.12, 0.32, 0.50)
	_mat_glass_tower.emission_energy_multiplier = 0.45

	_mat_glass_gold = StandardMaterial3D.new()
	_mat_glass_gold.albedo_color = Color(0.35, 0.27, 0.12, 0.92)
	_mat_glass_gold.metallic = 0.92
	_mat_glass_gold.roughness = 0.08
	_mat_glass_gold.emission_enabled = true
	_mat_glass_gold.emission = Color(0.45, 0.32, 0.10)
	_mat_glass_gold.emission_energy_multiplier = 0.40

	_mat_brick_brownstone = StandardMaterial3D.new()
	_mat_brick_brownstone.albedo_color = Color(0.46, 0.22, 0.17)
	_mat_brick_brownstone.roughness = 0.92

	_mat_limestone = StandardMaterial3D.new()
	_mat_limestone.albedo_color = Color(0.76, 0.74, 0.70)
	_mat_limestone.roughness = 0.65

	_mat_granite_dark = StandardMaterial3D.new()
	_mat_granite_dark.albedo_color = Color(0.14, 0.15, 0.18)
	_mat_granite_dark.metallic = 0.25
	_mat_granite_dark.roughness = 0.30

	_mat_metal_dark = StandardMaterial3D.new()
	_mat_metal_dark.albedo_color = Color(0.13, 0.14, 0.16)
	_mat_metal_dark.metallic = 0.85
	_mat_metal_dark.roughness = 0.35

	_mat_metal_steel = StandardMaterial3D.new()
	_mat_metal_steel.albedo_color = Color(0.55, 0.58, 0.62)
	_mat_metal_steel.metallic = 0.88
	_mat_metal_steel.roughness = 0.28

	_mat_brass_gold = StandardMaterial3D.new()
	_mat_brass_gold.albedo_color = Color(0.85, 0.70, 0.28)
	_mat_brass_gold.metallic = 0.92
	_mat_brass_gold.roughness = 0.20

	# Interior Materials
	_mat_interior_wall = StandardMaterial3D.new()
	_mat_interior_wall.albedo_color = Color(0.84, 0.82, 0.78)
	_mat_interior_wall.roughness = 0.82

	_mat_interior_floor = StandardMaterial3D.new()
	_mat_interior_floor.albedo_color = Color(0.24, 0.25, 0.28)
	_mat_interior_floor.roughness = 0.45
	_mat_interior_floor.metallic = 0.15

	_mat_interior_wood = StandardMaterial3D.new()
	_mat_interior_wood.albedo_color = Color(0.45, 0.30, 0.18)
	_mat_interior_wood.roughness = 0.65

	_mat_interior_ceiling = StandardMaterial3D.new()
	_mat_interior_ceiling.albedo_color = Color(0.90, 0.90, 0.88)
	_mat_interior_ceiling.roughness = 0.90

	_mat_lobby_glass = StandardMaterial3D.new()
	_mat_lobby_glass.albedo_color = Color(0.65, 0.85, 0.98, 0.26)
	_mat_lobby_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_lobby_glass.roughness = 0.06

	_mat_helipad = StandardMaterial3D.new()
	_mat_helipad.albedo_color = Color(0.22, 0.24, 0.27)
	_mat_helipad.roughness = 0.78

	_mat_taxi_light = StandardMaterial3D.new()
	_mat_taxi_light.albedo_color = Color(1.0, 0.96, 0.85)
	_mat_taxi_light.emission_enabled = true
	_mat_taxi_light.emission = Color(1.0, 0.96, 0.85)
	_mat_taxi_light.emission_energy_multiplier = 4.5

	_mat_taxi_yellow_pole = StandardMaterial3D.new()
	_mat_taxi_yellow_pole.albedo_color = Color(0.95, 0.72, 0.08)
	_mat_taxi_yellow_pole.metallic = 0.35
	_mat_taxi_yellow_pole.roughness = 0.30

	_mat_water_tower_wood = StandardMaterial3D.new()
	_mat_water_tower_wood.albedo_color = Color(0.36, 0.26, 0.18)
	_mat_water_tower_wood.roughness = 0.88

	_mat_water_tower_iron = StandardMaterial3D.new()
	_mat_water_tower_iron.albedo_color = Color(0.10, 0.10, 0.11)
	_mat_water_tower_iron.metallic = 0.85
	_mat_water_tower_iron.roughness = 0.40

	_mat_spire_metal = StandardMaterial3D.new()
	_mat_spire_metal.albedo_color = Color(0.88, 0.90, 0.92)
	_mat_spire_metal.metallic = 0.95
	_mat_spire_metal.roughness = 0.14

	_mat_beacon_red = StandardMaterial3D.new()
	_mat_beacon_red.albedo_color = Color(1.0, 0.1, 0.1)
	_mat_beacon_red.emission_enabled = true
	_mat_beacon_red.emission = Color(1.0, 0.1, 0.1)
	_mat_beacon_red.emission_energy_multiplier = 12.0

	_mat_park_grass = StandardMaterial3D.new()
	_mat_park_grass.albedo_color = Color(0.22, 0.44, 0.20)
	_mat_park_grass.roughness = 0.88

	_mat_park_path = StandardMaterial3D.new()
	_mat_park_path.albedo_color = Color(0.74, 0.70, 0.62)
	_mat_park_path.roughness = 0.92

	_mat_park_wall = StandardMaterial3D.new()
	_mat_park_wall.albedo_color = Color(0.55, 0.52, 0.48)
	_mat_park_wall.roughness = 0.80

	_mat_street_lamp = StandardMaterial3D.new()
	_mat_street_lamp.albedo_color = Color(1.0, 0.94, 0.80)
	_mat_street_lamp.emission_enabled = true
	_mat_street_lamp.emission = Color(1.0, 0.92, 0.75)
	_mat_street_lamp.emission_energy_multiplier = 6.5

	_mat_subway_green = StandardMaterial3D.new()
	_mat_subway_green.albedo_color = Color(0.06, 0.26, 0.15)
	_mat_subway_green.roughness = 0.45
	_mat_subway_green.metallic = 0.65

	_mat_subway_globe = StandardMaterial3D.new()
	_mat_subway_globe.albedo_color = Color(0.15, 0.95, 0.40)
	_mat_subway_globe.emission_enabled = true
	_mat_subway_globe.emission = Color(0.15, 0.95, 0.40)
	_mat_subway_globe.emission_energy_multiplier = 4.5

	_mat_steam_pipe = StandardMaterial3D.new()
	_mat_steam_pipe.albedo_color = Color(0.92, 0.42, 0.10)
	_mat_steam_pipe.roughness = 0.80

	_mat_fire_hydrant = StandardMaterial3D.new()
	_mat_fire_hydrant.albedo_color = Color(0.95, 0.12, 0.10)
	_mat_fire_hydrant.metallic = 0.35
	_mat_fire_hydrant.roughness = 0.30

	_mat_kiosk_body = StandardMaterial3D.new()
	_mat_kiosk_body.albedo_color = Color(0.18, 0.20, 0.24)
	_mat_kiosk_body.metallic = 0.80
	_mat_kiosk_body.roughness = 0.30

	_mat_tl_off = StandardMaterial3D.new()
	_mat_tl_off.albedo_color = Color(0.10, 0.10, 0.10)
	_mat_tl_off.roughness = 0.90

	_mat_tl_red_on = StandardMaterial3D.new()
	_mat_tl_red_on.albedo_color = Color(1.0, 0.1, 0.1)
	_mat_tl_red_on.emission_enabled = true
	_mat_tl_red_on.emission = Color(1.0, 0.1, 0.1)
	_mat_tl_red_on.emission_energy_multiplier = 7.5

	_mat_tl_yellow_on = StandardMaterial3D.new()
	_mat_tl_yellow_on.albedo_color = Color(1.0, 0.85, 0.1)
	_mat_tl_yellow_on.emission_enabled = true
	_mat_tl_yellow_on.emission = Color(1.0, 0.85, 0.1)
	_mat_tl_yellow_on.emission_energy_multiplier = 7.5

	_mat_tl_green_on = StandardMaterial3D.new()
	_mat_tl_green_on.albedo_color = Color(0.1, 1.0, 0.35)
	_mat_tl_green_on.emission_enabled = true
	_mat_tl_green_on.emission = Color(0.1, 1.0, 0.35)
	_mat_tl_green_on.emission_energy_multiplier = 7.5

	var tex_pixel := _load_tex("demo/assets/textures/billboards/billboard_google_pixel.png")
	var tex_search := _load_tex("demo/assets/textures/billboards/billboard_google_search.png")
	var tex_gemini := _load_tex("demo/assets/textures/billboards/billboard_google_gemini_vert.png")
	var tex_coke := _load_tex("demo/assets/textures/billboards/billboard_coca_cola.png")
	var tex_coke_v := _load_tex("demo/assets/textures/billboards/billboard_coca_cola_vert.png")
	var tex_nasdaq := _load_tex("demo/assets/textures/billboards/billboard_nasdaq.png")
	var tex_broadway := _load_tex("demo/assets/textures/billboards/billboard_broadway.png")
	var tex_nike := _load_tex("demo/assets/textures/billboards/billboard_nike.png")
	var tex_kiosk := _load_tex("demo/assets/textures/billboards/kiosk_google_maps.png")
	var tex_signs := _load_tex("demo/assets/textures/billboards/street_signs.png")

	_mat_bb_google_pixel = _make_billboard_mat(tex_pixel, 3.8, 0.12)
	_mat_bb_google_search = _make_billboard_mat(tex_search, 3.6, 0.10)
	_mat_bb_google_gemini_vert = _make_billboard_mat(tex_gemini, 4.2, 0.08)
	_mat_bb_coca_cola = _make_billboard_mat(tex_coke, 3.8, 0.10)
	_mat_bb_coca_cola_vert = _make_billboard_mat(tex_coke_v, 4.0, 0.08)
	_mat_bb_nasdaq = _make_billboard_mat(tex_nasdaq, 4.2, 0.14)
	_mat_bb_broadway = _make_billboard_mat(tex_broadway, 3.8, 0.10)
	_mat_bb_nike = _make_billboard_mat(tex_nike, 3.5, 0.10)
	_mat_kiosk_screen = _make_billboard_mat(tex_kiosk, 3.2, 0.05)

	_mat_street_signs = StandardMaterial3D.new()
	_mat_street_signs.albedo_texture = tex_signs
	_mat_street_signs.roughness = 0.4

	_mat_bedrock = StandardMaterial3D.new()
	_mat_bedrock.albedo_color = Color(0.08, 0.08, 0.09)
	_mat_bedrock.roughness = 0.95

	_shared_awning_mats.clear()
	for acol in [Color(0.08, 0.38, 0.18), Color(0.72, 0.12, 0.12), Color(0.12, 0.24, 0.52), Color(0.85, 0.58, 0.12)]:
		var amat := StandardMaterial3D.new()
		amat.albedo_color = acol
		_shared_awning_mats.append(amat)

	_shared_ped_coat_mats.clear()
	for pcol in [Color(0.12, 0.18, 0.28), Color(0.55, 0.20, 0.15), Color(0.24, 0.35, 0.22), Color(0.72, 0.65, 0.52), Color(0.88, 0.72, 0.15), Color(0.12, 0.12, 0.14)]:
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = pcol
		_shared_ped_coat_mats.append(pmat)

	_shared_ped_head_mat = StandardMaterial3D.new()
	_shared_ped_head_mat.albedo_color = Color(0.85, 0.72, 0.62)
	_shared_ped_pants_mat = StandardMaterial3D.new()
	_shared_ped_pants_mat.albedo_color = Color(0.12, 0.14, 0.18)

	_shared_lens_mesh = SphereMesh.new()
	_shared_lens_mesh.radius = 0.12
	_shared_lens_mesh.height = 0.24
	_shared_lens_mesh.radial_segments = 8
	_shared_lens_mesh.rings = 4

	_shared_ped_torso_mesh = BoxMesh.new()
	_shared_ped_torso_mesh.size = Vector3(0.5, 0.8, 0.3)
	_shared_ped_head_mesh = SphereMesh.new()
	_shared_ped_head_mesh.radius = 0.2
	_shared_ped_head_mesh.height = 0.4
	_shared_ped_head_mesh.radial_segments = 10
	_shared_ped_head_mesh.rings = 5
	_shared_ped_leg_mesh = BoxMesh.new()
	_shared_ped_leg_mesh.size = Vector3(0.18, 0.75, 0.2)

	_shared_steam_mesh = SphereMesh.new()
	_shared_steam_mesh.radius = 0.22
	_shared_steam_mesh.height = 0.44
	_shared_steam_mesh.radial_segments = 8
	_shared_steam_mesh.rings = 4


# ---------------------------------------------------------------------------
# City Generation
# ---------------------------------------------------------------------------

func _build_city() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

	_beacon_lights.clear()
	_street_lights.clear()
	_moving_vehicles.clear()
	_pedestrians.clear()
	_steam_puffs.clear()
	_elevators.clear()
	_interior_loot_spots.clear()
	_target_tower_info.clear()
	_tl_batch_ns_red = null
	_tl_batch_ns_yel = null
	_tl_batch_ns_grn = null
	_tl_batch_ew_red = null
	_tl_batch_ew_yel = null
	_tl_batch_ew_grn = null

	_skyscrapers_root = Node3D.new()
	_skyscrapers_root.name = "Skyscrapers"
	add_child(_skyscrapers_root)

	_streets_root = Node3D.new()
	_streets_root.name = "StreetsAndSidewalks"
	add_child(_streets_root)

	_vehicles_root = Node3D.new()
	_vehicles_root.name = "Vehicles"
	add_child(_vehicles_root)

	_static_cars_root = Node3D.new()
	_static_cars_root.name = "ParkedCars"
	add_child(_static_cars_root)

	_pedestrians_root = Node3D.new()
	_pedestrians_root.name = "Pedestrians"
	add_child(_pedestrians_root)

	_props_root = Node3D.new()
	_props_root.name = "Props"
	add_child(_props_root)

	_steam_root = Node3D.new()
	_steam_root.name = "SteamPuffs"
	add_child(_steam_root)

	_park_root = Node3D.new()
	_park_root.name = "CentralPark"
	add_child(_park_root)

	_lights_root = Node3D.new()
	_lights_root.name = "StreetLights"
	add_child(_lights_root)

	_traffic_lights_root = Node3D.new()
	_traffic_lights_root.name = "TrafficLights"
	add_child(_traffic_lights_root)

	_interiors_root = Node3D.new()
	_interiors_root.name = "BuildingInteriors"
	add_child(_interiors_root)

	_boundary_root = Node3D.new()
	_boundary_root.name = "WorldBoundaries"
	add_child(_boundary_root)

	_elevators_root = Node3D.new()
	_elevators_root.name = "Elevators"
	add_child(_elevators_root)

	_colliders_root = StaticBody3D.new()
	_colliders_root.name = "CityBuildingColliders"
	add_child(_colliders_root)

	var total_step_x: float = block_width + avenue_width
	var total_step_z: float = block_depth + street_width
	var center_offset_x: float = (float(city_grid_x) * total_step_x) * 0.5
	var center_offset_z: float = (float(city_grid_z) * total_step_z) * 0.5

	# Exact outer boundaries around perimeter avenues/streets
	var bound_min_x: float = -center_offset_x - avenue_width + 2.0
	var bound_max_x: float = float(city_grid_x) * total_step_x - center_offset_x - 2.0
	var bound_min_z: float = -center_offset_z - street_width + 2.0
	var bound_max_z: float = float(city_grid_z) * total_step_z - center_offset_z - 2.0
	_world_bounds = Rect2(bound_min_x, bound_min_z, bound_max_x - bound_min_x, bound_max_z - bound_min_z)

	# 1. Ground collision surface aligned cleanly to y = 0.05 (road level!)
	_build_ground(total_step_x * city_grid_x + 500.0, total_step_z * city_grid_z + 500.0)

	# 2. Clean Modular Streets Grid (zero overlapping planes, zero rotation bug!)
	_build_streets_grid(total_step_x, total_step_z, center_offset_x, center_offset_z)

	# 3. Iterate Blocks
	var rng := RandomNumberGenerator.new()
	rng.seed = _city_seed

	for gx in range(city_grid_x):
		for gz in range(city_grid_z):
			var block_pos := Vector3(
				float(gx) * total_step_x - center_offset_x + block_width * 0.5,
				0.0,
				float(gz) * total_step_z - center_offset_z + block_depth * 0.5
			)

			if gx == 2 and gz == 2:
				_build_block_sidewalk(block_pos, block_width, block_depth)
				_build_central_park(block_pos, block_width, block_depth)
				continue

			_build_block_sidewalk(block_pos, block_width, block_depth)
			_build_block_buildings(block_pos, block_width, block_depth, rng, gx, gz)

	# 4. Traffic Lights at Sidewalk Corners
	_build_traffic_lights(total_step_x, total_step_z, center_offset_x, center_offset_z)

	# 5. Populate City Life: Downloaded GLB Traffic, Parked Cars, Trees, Props, Steam
	_populate_city_life(total_step_x, total_step_z, center_offset_x, center_offset_z, rng)

	# 6. Physical World Boundary Barricades & Quarantine Walls
	_build_world_boundaries()

	# 7. Batch static city meshes cleanly (now supporting ALL surfaces of downloaded GLBs!)
	_bake_static_city_meshes()


func _add_building_collider(world_center: Vector3, size: Vector3) -> void:
	if not _colliders_root:
		return
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	col.position = world_center
	_colliders_root.add_child(col)


# ---------------------------------------------------------------------------
# Multi-Surface Static Mesh Batching (preserves all GLB materials & textures)
# ---------------------------------------------------------------------------

func _bake_static_city_meshes() -> void:
	_bake_subtree_by_material(_skyscrapers_root, "BakedSkyscrapers", true)
	_bake_subtree_by_material(_streets_root, "BakedStreets", false)
	_bake_subtree_by_material(_park_root, "BakedPark", false)
	_bake_subtree_by_material(_props_root, "BakedProps", false)
	_bake_subtree_by_material(_static_cars_root, "BakedParkedCars", false)
	_bake_subtree_by_material(_boundary_root, "BakedBoundary", false)
	_bake_subtree_meshes_only(_lights_root, "BakedStreetLightPosts", false)
	_bake_traffic_light_system()
	# Note: _interiors_root keeps intact walls/furniture/interior lights, only batch static furniture/walls if needed,
	# or keep it light & clean (only 5 interiors = ~80 meshes total, very fast!).


func _collect_meshes_for_batch(node: Node, rel_xform: Transform3D, batches: Dictionary, keep_lights: bool) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var final_xf: Transform3D = rel_xform * mi.transform
			var shadows: bool = (mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			for surf_idx in range(mi.mesh.get_surface_count()):
				var mat: Material = mi.material_override
				if mat == null:
					mat = mi.get_surface_override_material(surf_idx)
				if mat == null:
					mat = mi.mesh.surface_get_material(surf_idx)
				var key: String = "%d_%d" % [mat.get_instance_id() if mat != null else 0, 1 if shadows else 0]
				if not batches.has(key):
					var st := SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					batches[key] = {"mat": mat, "shadows": shadows, "st": st}
				batches[key]["st"].append_from(mi.mesh, surf_idx, final_xf)
		if mi.get_parent():
			mi.get_parent().remove_child(mi)
		mi.queue_free()
		return

	if keep_lights and node is Light3D:
		return

	if node is StaticBody3D or node is CollisionShape3D:
		return

	var next_xform: Transform3D = rel_xform
	if node is Node3D and node != _skyscrapers_root and node != _streets_root and node != _park_root and node != _props_root and node != _static_cars_root and node != _lights_root and node != _boundary_root:
		next_xform = rel_xform * (node as Node3D).transform

	for ch in node.get_children().duplicate():
		_collect_meshes_for_batch(ch, next_xform, batches, keep_lights)


func _bake_subtree_by_material(root_node: Node3D, batch_prefix: String, allow_shadows: bool) -> void:
	if not is_instance_valid(root_node):
		return
	var batches: Dictionary = {}
	for ch in root_node.get_children().duplicate():
		_collect_meshes_for_batch(ch, Transform3D.IDENTITY, batches, false)

	for ch in root_node.get_children().duplicate():
		if not (ch is StaticBody3D):
			root_node.remove_child(ch)
			ch.queue_free()

	for key in batches.keys():
		var info: Dictionary = batches[key]
		var st: SurfaceTool = info["st"]
		var baked_mesh: ArrayMesh = st.commit()
		if baked_mesh and baked_mesh.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.name = batch_prefix + "_" + str(key)
			mi.mesh = baked_mesh
			mi.material_override = info["mat"]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (allow_shadows and bool(info["shadows"])) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_node.add_child(mi)


func _bake_subtree_meshes_only(root_node: Node3D, batch_prefix: String, allow_shadows: bool) -> void:
	if not is_instance_valid(root_node):
		return
	var batches: Dictionary = {}
	for ch in root_node.get_children().duplicate():
		_collect_meshes_for_batch(ch, Transform3D.IDENTITY, batches, true)

	for key in batches.keys():
		var info: Dictionary = batches[key]
		var st: SurfaceTool = info["st"]
		var baked_mesh: ArrayMesh = st.commit()
		if baked_mesh and baked_mesh.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.name = batch_prefix + "_" + str(key)
			mi.mesh = baked_mesh
			mi.material_override = info["mat"]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if allow_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_node.add_child(mi)


func _bake_traffic_light_system() -> void:
	if not is_instance_valid(_traffic_lights_root):
		return
	var st_poles := SurfaceTool.new()
	st_poles.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lens_sts: Dictionary = {
		"ns_red": SurfaceTool.new(), "ns_yel": SurfaceTool.new(), "ns_grn": SurfaceTool.new(),
		"ew_red": SurfaceTool.new(), "ew_yel": SurfaceTool.new(), "ew_grn": SurfaceTool.new()
	}
	for st in lens_sts.values():
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for tl_node in _traffic_lights_root.get_children().duplicate():
		if not (tl_node is Node3D):
			continue
		var base_xform: Transform3D = (tl_node as Node3D).transform
		for ch in tl_node.get_children():
			if ch is MeshInstance3D:
				var mi := ch as MeshInstance3D
				if mi.mesh:
					if mi.name in lens_sts:
						(lens_sts[mi.name] as SurfaceTool).append_from(mi.mesh, 0, base_xform * mi.transform)
					else:
						st_poles.append_from(mi.mesh, 0, base_xform * mi.transform)
		_traffic_lights_root.remove_child(tl_node)
		tl_node.queue_free()

	var poles_mi := MeshInstance3D.new()
	poles_mi.name = "BakedTrafficPoles"
	poles_mi.mesh = st_poles.commit()
	poles_mi.material_override = _mat_taxi_yellow_pole
	poles_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_traffic_lights_root.add_child(poles_mi)

	var make_lens_mi := func(lkey: String, mat: Material) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.name = "Baked_" + lkey
		mi.mesh = (lens_sts[lkey] as SurfaceTool).commit()
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_traffic_lights_root.add_child(mi)
		return mi

	_tl_batch_ns_red = make_lens_mi.call("ns_red", _mat_tl_off)
	_tl_batch_ns_yel = make_lens_mi.call("ns_yel", _mat_tl_off)
	_tl_batch_ns_grn = make_lens_mi.call("ns_grn", _mat_tl_green_on)
	_tl_batch_ew_red = make_lens_mi.call("ew_red", _mat_tl_red_on)
	_tl_batch_ew_yel = make_lens_mi.call("ew_yel", _mat_tl_off)
	_tl_batch_ew_grn = make_lens_mi.call("ew_grn", _mat_tl_off)


# ---------------------------------------------------------------------------
# Ground, Modular Zero-Overlap Roads & Sidewalks
# ---------------------------------------------------------------------------

func _build_ground(width: float, depth: float) -> void:
	# Bedrock mesh safely below asphalt (y = -0.15) so zero z-fighting with road tiles at y = 0.05
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.name = "CityBedrock"
	var plane := PlaneMesh.new()
	plane.size = Vector2(width, depth)
	floor_mesh.mesh = plane
	floor_mesh.material_override = _mat_bedrock
	floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floor_mesh.position.y = -0.15
	_streets_root.add_child(floor_mesh)

	# Road collision top surface EXACTLY at y = 0.05 (matches visual asphalt top!)
	var sb := StaticBody3D.new()
	sb.name = "BedrockCollision"
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, 1.0, depth)
	col.shape = box
	col.position.y = -0.45 # top = -0.45 + 0.50 = 0.05
	sb.add_child(col)
	_streets_root.add_child(sb)


func _build_streets_grid(step_x: float, step_z: float, off_x: float, off_z: float) -> void:
	# 1. Dedicated Intersection Tiles (avenue_width x street_width) at every (gx, gz) crossing
	var inter_plane := PlaneMesh.new()
	inter_plane.size = Vector2(avenue_width, street_width)

	for gx in range(city_grid_x + 1):
		var ix: float = float(gx) * step_x - off_x - avenue_width * 0.5
		for gz in range(city_grid_z + 1):
			var iz: float = float(gz) * step_z - off_z - street_width * 0.5
			var tile := MeshInstance3D.new()
			tile.mesh = inter_plane
			tile.material_override = _mat_road_inter
			tile.position = Vector3(ix, 0.05, iz)
			_streets_root.add_child(tile)

	# 2. North-South Avenue Segments cleanly BETWEEN intersections (no overlap!)
	var ns_plane := PlaneMesh.new()
	ns_plane.size = Vector2(avenue_width, block_depth)

	for gx in range(city_grid_x + 1):
		var ave_x: float = float(gx) * step_x - off_x - avenue_width * 0.5
		for gz in range(city_grid_z):
			var seg_z: float = float(gz) * step_z - off_z + block_depth * 0.5
			var seg := MeshInstance3D.new()
			seg.mesh = ns_plane
			seg.material_override = _mat_road_ns
			seg.position = Vector3(ave_x, 0.05, seg_z)
			_streets_root.add_child(seg)

	# 3. East-West Street Segments cleanly BETWEEN intersections!
	# Note: PlaneMesh(street_width, block_width) rotated 90 deg around Y gives X=block_width, Z=street_width!
	var ew_plane := PlaneMesh.new()
	ew_plane.size = Vector2(street_width, block_width)

	for gz in range(city_grid_z + 1):
		var str_z: float = float(gz) * step_z - off_z - street_width * 0.5
		for gx in range(city_grid_x):
			var seg_x: float = float(gx) * step_x - off_x + block_width * 0.5
			var seg := MeshInstance3D.new()
			seg.mesh = ew_plane
			seg.material_override = _mat_road_ew
			seg.position = Vector3(seg_x, 0.05, str_z)
			seg.basis = Basis(Vector3.UP, PI * 0.5)
			_streets_root.add_child(seg)


func _build_block_sidewalk(center: Vector3, w: float, d: float) -> void:
	var curb_h: float = 0.125
	var curb_w: float = 0.25
	var sw_h: float = SIDEWALK_TOP_Y - 0.05 # 0.11m realistic NYC curb step

	# Inset sidewalk slab inside the curbs so zero coplanar faces z-fight with curbs!
	var sw := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(w - curb_w * 2.0, sw_h, d - curb_w * 2.0)
	sw.mesh = box
	sw.material_override = _mat_sidewalk
	sw.position = center + Vector3(0.0, 0.05 + sw_h * 0.5, 0.0) # top = SIDEWALK_TOP_Y (0.16)
	_streets_root.add_child(sw)

	var sb := StaticBody3D.new()
	sb.name = "SidewalkCollision"
	var col := CollisionShape3D.new()
	var cbox := BoxShape3D.new()
	cbox.size = Vector3(w, sw_h, d)
	col.shape = cbox
	col.position = center + Vector3(0.0, 0.05 + sw_h * 0.5, 0.0)
	sb.add_child(col)
	_streets_root.add_child(sb)

	# Granite Curb perimeter borders cleanly framing the inset sidewalk (sitting on y = 0.05)
	for sign_z in [-1.0, 1.0]:
		var curb_ns := MeshInstance3D.new()
		var b_ns := BoxMesh.new()
		b_ns.size = Vector3(w, curb_h, curb_w)
		curb_ns.mesh = b_ns
		curb_ns.material_override = _mat_curb
		curb_ns.position = center + Vector3(0.0, 0.05 + curb_h * 0.5, (d * 0.5 - curb_w * 0.5) * sign_z)
		_streets_root.add_child(curb_ns)

	for sign_x in [-1.0, 1.0]:
		var curb_ew := MeshInstance3D.new()
		var b_ew := BoxMesh.new()
		b_ew.size = Vector3(curb_w, curb_h, d - curb_w * 2.0)
		curb_ew.mesh = b_ew
		curb_ew.material_override = _mat_curb
		curb_ew.position = center + Vector3((w * 0.5 - curb_w * 0.5) * sign_x, 0.05 + curb_h * 0.5, 0.0)
		_streets_root.add_child(curb_ew)


# ---------------------------------------------------------------------------
# Block Buildings, Downloaded GLB Towers & Enterable Interiors
# ---------------------------------------------------------------------------

func _build_block_buildings(center: Vector3, w: float, d: float, rng: RandomNumberGenerator, gx: int, gz: int) -> void:
	# 1. Target Extraction Tower with Enterable Grand Lobby, Express Glass Elevator & Playable Rooftop Helipad
	if gx == 1 and gz == 1:
		_build_extraction_tower(center, w * 0.88, d * 0.88)
		return

	# 2. Times Square Mega-Jumbotron Tower (with enterable street-level lobby!)
	if gx == 2 and gz == 1:
		_build_times_square_tower(center, w * 0.90, d * 0.88)
		return

	# 3. Enterable Furnished 2-Story Police/Office Building with Working Secondary Elevator (gx=2, gz=3)
	if gx == 2 and gz == 3:
		_build_enterable_office_with_elevator(center, w * 0.84, d * 0.82)
		return

	# 4. Enterable Furnished Brownstone Apartment & Cafe (gx=3, gz=2)
	if gx == 3 and gz == 2:
		_build_enterable_house(center, w * 0.78, d * 0.76, "apartment")
		return

	# 5. Enterable Bodega / Tactical Supply Shop (gx=1, gz=2)
	if gx == 1 and gz == 2:
		_build_enterable_house(center, w * 0.76, d * 0.74, "shop")
		return

	# 6. Enterable Industrial Warehouse with Accessible Roof Stairs (gx=1, gz=3)
	if gx == 1 and gz == 3:
		_build_enterable_warehouse(center, w * 0.82, d * 0.80)
		return

	# 7. Landmark / District Buildings using REAL Downloaded GLB Skyscrapers & Architectural Models!
	if gx == 3 and gz == 3:
		_build_chrysler_tower(center, w * 0.86, d * 0.86)
		return
	elif gx == 3 and gz == 1:
		_build_glass_tower(center, w * 0.86, d * 0.86, rng, _mat_glass_gold, _mat_bb_google_pixel)
		return

	# District-based layout using downloaded Kenney GLB buildings (zero plain cube blocks!)
	if _level_theme == "industrial":
		_build_industrial_lot(center, w, d, rng)
	elif _level_theme == "dawn_skyline":
		_build_mixed_commercial_lot(center, w, d, rng)
	else:
		_build_manhattan_lot(center, w, d, rng)


func _build_manhattan_lot(center: Vector3, w: float, d: float, rng: RandomNumberGenerator) -> void:
	var roll: int = rng.randi_range(0, 2)
	if roll == 0:
		# Pair of sculpted Kenney skyscrapers side by side
		var sky_models: Array[String] = [
			"city_commercial/building-skyscraper-a.glb",
			"city_commercial/building-skyscraper-b.glb",
			"city_commercial/building-skyscraper-c.glb",
			"city_commercial/building-skyscraper-d.glb",
			"city_commercial/building-skyscraper-e.glb",
		]
		var lot_fp := Vector2(w * 0.42, d * 0.80)
		for sx in [-w * 0.23, w * 0.23]:
			var m_path: String = sky_models[rng.randi_range(0, sky_models.size() - 1)]
			var sc: float = rng.randf_range(17.5, 21.5)
			var b_pos: Vector3 = center + Vector3(sx, SIDEWALK_TOP_Y, 0.0)
			var rot_y: float = float(rng.randi_range(0, 3)) * 90.0
			_spawn_glb_building_with_collider(m_path, b_pos, rot_y, sc, lot_fp)
	elif roll == 1:
		# Commercial mid-rise cluster (clamped strictly inside sidewalk block)
		var com_models: Array[String] = [
			"city_commercial/building-a.glb", "city_commercial/building-b.glb",
			"city_commercial/building-d.glb", "city_commercial/building-e.glb",
			"city_commercial/building-g.glb", "city_commercial/building-h.glb",
			"city_commercial/building-j.glb"
		]
		var quad_fp := Vector2(w * 0.39, d * 0.36)
		for sx in [-w * 0.24, w * 0.24]:
			for sz in [-d * 0.22, d * 0.22]:
				var m_path: String = com_models[rng.randi_range(0, com_models.size() - 1)]
				var sc: float = rng.randf_range(14.0, 17.5)
				_spawn_glb_building_with_collider(m_path, center + Vector3(sx, SIDEWALK_TOP_Y, sz), float(rng.randi_range(0, 3)) * 90.0, sc, quad_fp)
	else:
		# Detailed Brownstones & commercial corner buildings
		var qw: float = w * 0.42
		var qd: float = d * 0.40
		var quad_fp := Vector2(qw * 0.90, qd * 0.90)
		_build_brownstone(center + Vector3(-qw * 0.54, SIDEWALK_TOP_Y, -qd * 0.54), qw * 0.88, qd * 0.88, rng)
		_build_brownstone(center + Vector3(qw * 0.54, SIDEWALK_TOP_Y, -qd * 0.54), qw * 0.88, qd * 0.88, rng)
		_spawn_glb_building_with_collider("city_commercial/building-c.glb", center + Vector3(-qw * 0.54, SIDEWALK_TOP_Y, qd * 0.54), 0.0, 16.0, quad_fp)
		_spawn_glb_building_with_collider("city_commercial/building-f.glb", center + Vector3(qw * 0.54, SIDEWALK_TOP_Y, qd * 0.54), 90.0, 16.0, quad_fp)


func _build_industrial_lot(center: Vector3, w: float, d: float, rng: RandomNumberGenerator) -> void:
	var ind_models: Array[String] = [
		"city_industrial/building-a.glb", "city_industrial/building-b.glb",
		"city_industrial/building-c.glb", "city_industrial/building-d.glb",
		"city_industrial/building-e.glb", "city_industrial/building-f.glb",
	]
	var lot_fp := Vector2(w * 0.40, d * 0.62)
	for sx in [-w * 0.24, w * 0.24]:
		var m_path: String = ind_models[rng.randi_range(0, ind_models.size() - 1)]
		var sc: float = rng.randf_range(10.5, 13.5)
		_spawn_glb_building_with_collider(m_path, center + Vector3(sx, SIDEWALK_TOP_Y, rng.randf_range(-3.0, 3.0)), float(rng.randi_range(0, 3)) * 90.0, sc, lot_fp)
	# Smokestack chimney & storage tank
	_spawn_glb_building_with_collider("city_industrial/chimney-large.glb", center + Vector3(0.0, SIDEWALK_TOP_Y, -d * 0.30), 0.0, 11.0, Vector2(12.0, 12.0))
	_spawn_glb_building_with_collider("city_industrial/detail-tank.glb", center + Vector3(0.0, SIDEWALK_TOP_Y, d * 0.30), 90.0, 9.5, Vector2(12.0, 12.0))


func _build_mixed_commercial_lot(center: Vector3, w: float, d: float, rng: RandomNumberGenerator) -> void:
	if rng.randf() < 0.5:
		var sub_models: Array[String] = [
			"city_suburban/building-type-a.glb", "city_suburban/building-type-b.glb",
			"city_suburban/building-type-c.glb", "city_suburban/building-type-d.glb",
			"city_suburban/building-type-e.glb", "city_suburban/building-type-f.glb",
		]
		var quad_fp := Vector2(w * 0.38, d * 0.36)
		for sx in [-w * 0.24, w * 0.24]:
			for sz in [-d * 0.22, d * 0.22]:
				var m_path: String = sub_models[rng.randi_range(0, sub_models.size() - 1)]
				_spawn_glb_building_with_collider(m_path, center + Vector3(sx, SIDEWALK_TOP_Y, sz), float(rng.randi_range(0, 3)) * 90.0, 11.5, quad_fp)
	else:
		_build_manhattan_lot(center, w, d, rng)


func _spawn_glb_building_with_collider(rel_path: String, world_pos: Vector3, rot_y_deg: float, sc: float, max_footprint: Vector2 = Vector2.ZERO) -> void:
	var inst := _spawn_glb(rel_path, _skyscrapers_root, world_pos, rot_y_deg, sc, true)
	if inst == null:
		return
	var ab := _compute_local_aabb(inst)
	var rot_mod: int = int(round(absf(rot_y_deg) / 90.0)) % 2
	var raw_w: float = ab.size.z if rot_mod == 1 else ab.size.x
	var raw_d: float = ab.size.x if rot_mod == 1 else ab.size.z

	# Clamp scale so building NEVER overhangs onto sidewalks/roads
	var eff_sc: float = sc
	if max_footprint.x > 0.1 and raw_w * eff_sc > max_footprint.x:
		eff_sc = minf(eff_sc, max_footprint.x / maxf(0.1, raw_w))
	if max_footprint.y > 0.1 and raw_d * eff_sc > max_footprint.y:
		eff_sc = minf(eff_sc, max_footprint.y / maxf(0.1, raw_d))

	# Recenter asymmetric GLB meshes around world_pos XZ & ground Y cleanly on SIDEWALK_TOP_Y
	var center_local := ab.get_center()
	var rot_basis := Basis(Vector3.UP, deg_to_rad(rot_y_deg))
	var xz_offset: Vector3 = rot_basis * Vector3(center_local.x * eff_sc, 0.0, center_local.z * eff_sc)
	inst.scale = Vector3(eff_sc, eff_sc, eff_sc)
	inst.position = world_pos - Vector3(xz_offset.x, ab.position.y * eff_sc, xz_offset.z)

	var size_world := ab.size * eff_sc
	var col_w: float = size_world.z if rot_mod == 1 else size_world.x
	var col_d: float = size_world.x if rot_mod == 1 else size_world.z
	_add_building_collider(world_pos + Vector3(0.0, size_world.y * 0.5, 0.0), Vector3(maxf(2.0, col_w), maxf(2.0, size_world.y), maxf(2.0, col_d)))


func _compute_local_aabb(node: Node) -> AABB:
	var total := AABB()
	var has := false
	var stack: Array = [[node, Transform3D.IDENTITY]]
	while stack.size() > 0:
		var item: Array = stack.pop_back()
		var n: Node = item[0]
		var xf: Transform3D = item[1]
		if n is Node3D and n != node:
			xf = xf * (n as Node3D).transform
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var a: AABB = xf * (n as MeshInstance3D).mesh.get_aabb()
			if not has:
				total = a
				has = true
			else:
				total = total.merge(a)
		for ch in n.get_children():
			stack.append([ch, xf])
	return total


# ---------------------------------------------------------------------------
# Target Extraction Tower (Enterable Lobby + Express Glass Elevator + Rooftop)
# ---------------------------------------------------------------------------

func _build_extraction_tower(pos: Vector3, w: float, d: float) -> void:
	var tower := Node3D.new()
	tower.name = "ExtractionTower"
	tower.position = pos
	_skyscrapers_root.add_child(tower)

	var roof_y: float = _rooftop_height
	var lobby_h: float = 6.2
	var door_w: float = 4.8
	var door_h: float = 4.2
	var lobby_d: float = 16.0
	var lobby_w: float = 22.0
	var front_z: float = d * 0.5 # facing +Z toward street
	var lobby_back_z: float = front_z - lobby_d

	# Elevator shaft coordinates placed cleanly inside rear half of lobby so:
	# - Ground floor has ~10m open grand lobby walkway straight from doorway to elevator
	# - Shaft rises cleanly unobstructed ALL THE WAY to the rooftop (no blocking ceilings/decks!)
	# - Rooftop doors open onto safe front terrace with guardrails around shaft opening!
	var elev_local_z: float = front_z - 12.6
	var shaft_hw: float = 2.85 # 5.7m wide opening (fits 4.2m cabin + call pedestals cleanly)
	var shaft_hd: float = 2.75 # 5.5m deep opening
	var shaft_z0: float = elev_local_z - shaft_hd
	var shaft_z1: float = elev_local_z + shaft_hd

	# 1. Ground Floor Enterable Lobby Interior (at front +Z side of tower)
	var lobby_center_world := pos + Vector3(0.0, SIDEWALK_TOP_Y, front_z - lobby_d * 0.5)
	_build_hollow_room(
		lobby_center_world,
		Vector3(lobby_w, lobby_h, lobby_d),
		door_w, door_h,
		Vector3(0.0, 0.0, 1.0), # Front doorway facing +Z
		_mat_granite_dark, _mat_interior_floor, _mat_interior_ceiling,
		true,
		false # Build ceiling around the elevator shaft opening below!
	)

	# Lobby ceiling slabs cut cleanly AROUND the elevator shaft opening (zero ceiling blocking shaft!)
	var ceil_y_local: float = lobby_h + 0.15
	var front_ceil_d: float = front_z - shaft_z1
	if front_ceil_d > 0.1:
		var fc_z_rel: float = (shaft_z1 + front_ceil_d * 0.5) - (front_z - lobby_d * 0.5)
		_add_interior_box(_interiors_root, lobby_center_world, Vector3(0.0, ceil_y_local, fc_z_rel), Vector3(lobby_w, 0.30, front_ceil_d), _mat_interior_ceiling, true)
	var back_ceil_d: float = shaft_z0 - lobby_back_z
	if back_ceil_d > 0.1:
		var bc_z_rel: float = (lobby_back_z + back_ceil_d * 0.5) - (front_z - lobby_d * 0.5)
		_add_interior_box(_interiors_root, lobby_center_world, Vector3(0.0, ceil_y_local, bc_z_rel), Vector3(lobby_w, 0.30, back_ceil_d), _mat_interior_ceiling, true)
	var side_ceil_w: float = lobby_w * 0.5 - shaft_hw
	if side_ceil_w > 0.1:
		var sc_z_rel: float = elev_local_z - (front_z - lobby_d * 0.5)
		for sx in [-1.0, 1.0]:
			_add_interior_box(_interiors_root, lobby_center_world, Vector3(sx * (shaft_hw + side_ceil_w * 0.5), ceil_y_local, sc_z_rel), Vector3(side_ceil_w, 0.30, shaft_hd * 2.0), _mat_interior_ceiling, true)

	# Furnish Lobby cleanly (keeping central path from entrance to elevator completely clear!)
	_place_furniture("furniture/desk.glb", lobby_center_world + Vector3(-6.8, 0.0, 1.2), 0.0, 2.2)
	_place_furniture("furniture/chairDesk.glb", lobby_center_world + Vector3(-6.8, 0.0, 0.0), 0.0, 2.0)
	_place_furniture("furniture/computerScreen.glb", lobby_center_world + Vector3(-6.6, 0.84, 1.3), 0.0, 2.0)
	_place_furniture("furniture/loungeSofa.glb", lobby_center_world + Vector3(6.8, 0.0, 2.5), -90.0, 2.2)
	_place_furniture("furniture/tableCoffee.glb", lobby_center_world + Vector3(4.5, 0.0, 2.5), 0.0, 2.0)
	_place_furniture("furniture/pottedPlant.glb", lobby_center_world + Vector3(-9.2, 0.0, 6.2), 0.0, 2.6)
	_place_furniture("furniture/pottedPlant.glb", lobby_center_world + Vector3(9.2, 0.0, 6.2), 0.0, 2.6)
	_place_furniture("furniture/rugRectangle.glb", lobby_center_world + Vector3(0.0, 0.02, 3.2), 0.0, 2.6)

	# Entrance Canopy & Glowing Guide Pillars outside front doorway
	_add_ground_lobby_canopy(tower, Vector3(0.0, SIDEWALK_TOP_Y, front_z), lobby_w * 0.72, lobby_h, _mat_granite_dark)
	var guide_mat := StandardMaterial3D.new()
	guide_mat.albedo_color = Color(0.15, 0.95, 0.45)
	guide_mat.emission_enabled = true
	guide_mat.emission = Color(0.15, 0.95, 0.45)
	guide_mat.emission_energy_multiplier = 3.5
	for gx_sign in [-1.0, 1.0]:
		_add_box(tower, Vector3(gx_sign * (door_w * 0.5 + 0.45), SIDEWALK_TOP_Y + 1.4, front_z + 0.4), Vector3(0.24, 2.8, 0.24), guide_mat)

	# 2. Main Solid Structural Core BEHIND Lobby (up to rooftop deck bottom)
	var deck_thick: float = 1.2
	var core_h: float = roof_y - deck_thick
	var back_d: float = d - lobby_d
	var back_z_local: float = -d * 0.5 + back_d * 0.5
	_add_box(tower, Vector3(0.0, core_h * 0.5, back_z_local), Vector3(w, core_h, back_d), _mat_limestone)
	_add_building_collider(pos + Vector3(0.0, core_h * 0.5, back_z_local), Vector3(w, core_h, back_d))
	_add_facade_mullions(tower, Vector3(0.0, core_h * 0.5, back_z_local), w, core_h, back_d, _mat_limestone, 6, 4)

	# Side wings flanking the lobby (left & right of lobby_w)
	var wing_w: float = (w - lobby_w) * 0.5
	if wing_w > 1.5:
		for sx in [-1.0, 1.0]:
			var wx_local: float = sx * (lobby_w * 0.5 + wing_w * 0.5)
			_add_box(tower, Vector3(wx_local, core_h * 0.5, front_z - lobby_d * 0.5), Vector3(wing_w, core_h, lobby_d), _mat_limestone)
			_add_building_collider(pos + Vector3(wx_local, core_h * 0.5, front_z - lobby_d * 0.5), Vector3(wing_w, core_h, lobby_d))

	# Upper tower body OVER lobby, cleanly split around the elevator shaft opening!
	var upper_base_y: float = SIDEWALK_TOP_Y + lobby_h + 0.30
	var upper_h: float = maxf(1.0, (roof_y - deck_thick) - upper_base_y)
	var upper_mid_y: float = upper_base_y + upper_h * 0.5
	if front_ceil_d > 0.2:
		var uf_z: float = shaft_z1 + front_ceil_d * 0.5
		_add_box(tower, Vector3(0.0, upper_mid_y, uf_z), Vector3(lobby_w, upper_h, front_ceil_d), _mat_window_office)
		_add_building_collider(pos + Vector3(0.0, upper_mid_y, uf_z), Vector3(lobby_w, upper_h, front_ceil_d))
	if back_ceil_d > 0.2:
		var ub_z: float = lobby_back_z + back_ceil_d * 0.5
		_add_box(tower, Vector3(0.0, upper_mid_y, ub_z), Vector3(lobby_w, upper_h, back_ceil_d), _mat_window_office)
		_add_building_collider(pos + Vector3(0.0, upper_mid_y, ub_z), Vector3(lobby_w, upper_h, back_ceil_d))
	if side_ceil_w > 0.2:
		for sx in [-1.0, 1.0]:
			var col_x: float = sx * (shaft_hw + side_ceil_w * 0.5)
			_add_box(tower, Vector3(col_x, upper_mid_y, elev_local_z), Vector3(side_ceil_w, upper_h, shaft_hd * 2.0), _mat_window_office)
			_add_building_collider(pos + Vector3(col_x, upper_mid_y, elev_local_z), Vector3(side_ceil_w, upper_h, shaft_hd * 2.0))

	# Wall Billboard on side of tower
	_add_wall_billboard(tower, Vector3(w * 0.5 + 0.35, 22.0, back_z_local), Vector2(back_d * 0.72, 11.0), _mat_bb_google_pixel, 90.0)

	# 3. Playable Rooftop Helipad Deck at y = roof_y (split cleanly around the elevator shaft opening!)
	var deck_w: float = w
	var deck_d: float = d
	var deck_y: float = roof_y - deck_thick * 0.5
	# Main Back Helipad Deck (-d/2 to shaft_z0)
	var back_deck_d: float = shaft_z0 - (-deck_d * 0.5)
	_add_box_with_collider(tower, pos, Vector3(0.0, deck_y, -deck_d * 0.5 + back_deck_d * 0.5), Vector3(deck_w, deck_thick, back_deck_d), _mat_helipad)
	# Front Terrace Deck (shaft_z1 to +d/2)
	var front_deck_d: float = (deck_d * 0.5) - shaft_z1
	if front_deck_d > 0.1:
		_add_box_with_collider(tower, pos, Vector3(0.0, deck_y, shaft_z1 + front_deck_d * 0.5), Vector3(deck_w, deck_thick, front_deck_d), _mat_helipad)
	# Left & Right Deck Strips flanking shaft opening
	var side_deck_w: float = deck_w * 0.5 - shaft_hw
	for sx in [-1.0, 1.0]:
		_add_box_with_collider(tower, pos, Vector3(sx * (shaft_hw + side_deck_w * 0.5), deck_y, elev_local_z), Vector3(side_deck_w, deck_thick, shaft_hd * 2.0), _mat_helipad)

	# Helipad Painted "H" Circle Markings on roof surface
	var h_bar_mat := StandardMaterial3D.new()
	h_bar_mat.albedo_color = Color(0.95, 0.78, 0.14)
	h_bar_mat.emission_enabled = true
	h_bar_mat.emission = Color(0.95, 0.78, 0.14)
	h_bar_mat.emission_energy_multiplier = 1.6
	var pad_center := Vector3(0.0, roof_y + 0.03, -4.0)
	_add_box(tower, pad_center + Vector3(-2.4, 0.0, 0.0), Vector3(0.7, 0.04, 6.2), h_bar_mat)
	_add_box(tower, pad_center + Vector3(2.4, 0.0, 0.0), Vector3(0.7, 0.04, 6.2), h_bar_mat)
	_add_box(tower, pad_center, Vector3(4.8, 0.04, 0.7), h_bar_mat)

	# Rooftop Shaft Safety Guardrails around Left, Right, Back edges of shaft hole (Front +Z stays open for doors!)
	var rail_h: float = 1.45
	var rail_t: float = 0.25
	_add_box_with_collider(tower, pos, Vector3(0.0, roof_y + rail_h * 0.5, shaft_z0 - rail_t * 0.5), Vector3(shaft_hw * 2.0 + rail_t * 2.0, rail_h, rail_t), _mat_metal_steel)
	for sx in [-1.0, 1.0]:
		_add_box_with_collider(tower, pos, Vector3(sx * (shaft_hw + rail_t * 0.5), roof_y + rail_h * 0.5, elev_local_z), Vector3(rail_t, rail_h, shaft_hd * 2.0), _mat_metal_steel)

	# Rooftop Perimeter Parapets (1.25m solid perimeter around entire roof — player can't fall off, zombies climb right over!)
	var par_h: float = 1.25
	var par_t: float = 0.55
	_add_box_with_collider(tower, pos, Vector3(0.0, roof_y + par_h * 0.5, -deck_d * 0.5 + par_t * 0.5), Vector3(deck_w, par_h, par_t), _mat_limestone)
	_add_box_with_collider(tower, pos, Vector3(0.0, roof_y + par_h * 0.5, deck_d * 0.5 - par_t * 0.5), Vector3(deck_w, par_h, par_t), _mat_limestone)
	_add_box_with_collider(tower, pos, Vector3(-deck_w * 0.5 + par_t * 0.5, roof_y + par_h * 0.5, 0.0), Vector3(par_t, par_h, deck_d - par_t * 2.0), _mat_limestone)
	_add_box_with_collider(tower, pos, Vector3(deck_w * 0.5 - par_t * 0.5, roof_y + par_h * 0.5, 0.0), Vector3(par_t, par_h, deck_d - par_t * 2.0), _mat_limestone)

	# Rooftop Cover Props (HVAC & Sandbags/Barrels)
	_add_hvac_chiller_unit(tower, Vector3(-deck_w * 0.30, roof_y, -deck_d * 0.25), Vector3(5.5, 2.2, 4.2))
	_spawn_glb("survival/barrel.glb", _skyscrapers_root, pos + Vector3(8.5, roof_y, 6.0), 0.0, 3.0, false)
	_spawn_glb("survival/box-large.glb", _skyscrapers_root, pos + Vector3(-8.5, roof_y, 6.0), 25.0, 2.8, false)

	# Iconic Stepped Empire Crown & Spire rising behind the helipad (-Z side)
	var crown_y: float = roof_y
	var crown_w: float = deck_w * 0.42
	var crown_d: float = 10.0
	var crown_z: float = -deck_d * 0.5 + crown_d * 0.5 + 1.0
	for step in range(4):
		var fac: float = 1.0 - float(step) * 0.18
		var sh: float = 5.0
		_add_box(tower, Vector3(0.0, crown_y + sh * 0.5, crown_z), Vector3(crown_w * fac, sh, crown_d * fac), _mat_limestone)
		crown_y += sh
	_add_spire(tower, Vector3(0.0, crown_y, crown_z), 36.0)

	# 4. REAL PHYSICAL EXPRESS ELEVATOR inside the unobstructed shaft!
	var elev_world_xz := pos + Vector3(0.0, 0.0, elev_local_z)
	var elev := PhysicalElevator.new()
	elev.elevator_name = "ЭКСПРЕСС-ЛИФТ НА КРЫШУ"
	elev.configure(
		elev_world_xz,
		[SIDEWALK_TOP_Y + 0.04, roof_y],
		["1 этаж (Лобби)", "Крыша (Вертолётная площадка)"],
		15.5,
		1.0, # doors face +Z (into lobby on ground floor & onto front terrace on rooftop!)
		_sound_synth,
		true
	)
	_elevators_root.add_child(elev)
	_elevators.append(elev)

	_target_tower_info = {
		"tower_center": pos,
		"tower_size": Vector3(w, roof_y, d),
		"lobby_entrance": pos + Vector3(0.0, SIDEWALK_TOP_Y + 0.04, front_z + 2.0),
		"elevator_pos": elev_world_xz + Vector3(0.0, SIDEWALK_TOP_Y + 0.04, 0.0),
		"elevator": elev,
		"rooftop_pos": pos + Vector3(0.0, roof_y, -4.0),
		"rooftop_y": roof_y,
		"rooftop_size": Vector2(deck_w, deck_d),
	}


func _add_box_with_collider(parent: Node3D, base_world: Vector3, local_pos: Vector3, size: Vector3, mat: Material) -> void:
	_add_box(parent, local_pos, size, mat)
	_add_building_collider(base_world + local_pos, size)


# ---------------------------------------------------------------------------
# Enterable Furnished Houses, Offices & Secondary Elevator
# ---------------------------------------------------------------------------

func _build_hollow_room(
	world_center: Vector3,
	room_size: Vector3,
	door_w: float,
	door_h: float,
	door_dir: Vector3, # (0,0,1) for +Z front, (0,0,-1) for -Z, (1,0,0) for +X, (-1,0,0) for -X
	ext_mat: Material,
	floor_mat: Material,
	ceil_mat: Material,
	add_light: bool = true,
	build_ceiling: bool = true,
	extra_door_dir: Vector3 = Vector3.ZERO
) -> void:
	var room := Node3D.new()
	room.name = "HollowRoom"
	room.position = world_center
	_interiors_root.add_child(room)

	var w: float = room_size.x
	var h: float = room_size.y
	var d: float = room_size.z
	var wt: float = 0.45

	# Floor slab
	_add_interior_box(room, world_center, Vector3(0.0, -0.15, 0.0), Vector3(w, 0.30, d), floor_mat, true)
	# Ceiling slab (optional when building custom shaft cutouts)
	if build_ceiling:
		_add_interior_box(room, world_center, Vector3(0.0, h + 0.15, 0.0), Vector3(w, 0.30, d), ceil_mat, true)

	# Build 4 walls (split wall with doorway on door_dir / extra_door_dir sides)
	var has_z_door: bool = absf(door_dir.z) > 0.5
	var has_extra_z: bool = absf(extra_door_dir.z) > 0.5
	for sz in [-1.0, 1.0]:
		var wz: float = sz * (d * 0.5 - wt * 0.5)
		if (has_z_door and signf(door_dir.z) == sz) or (has_extra_z and signf(extra_door_dir.z) == sz):
			_add_door_wall_z(room, world_center, w, h, wt, wz, door_w, door_h, ext_mat)
		else:
			_add_interior_box(room, world_center, Vector3(0.0, h * 0.5, wz), Vector3(w, h, wt), ext_mat, true)

	var has_x_door: bool = absf(door_dir.x) > 0.5
	var has_extra_x: bool = absf(extra_door_dir.x) > 0.5
	for sx in [-1.0, 1.0]:
		var wx: float = sx * (w * 0.5 - wt * 0.5)
		if (has_x_door and signf(door_dir.x) == sx) or (has_extra_x and signf(extra_door_dir.x) == sx):
			_add_door_wall_x(room, world_center, d - wt * 2.0, h, wt, wx, door_w, door_h, ext_mat)
		else:
			_add_interior_box(room, world_center, Vector3(wx, h * 0.5, 0.0), Vector3(wt, h, d - wt * 2.0), ext_mat, true)

	if add_light:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.90, 0.72)
		light.light_energy = 2.8
		light.omni_range = maxf(w, d) * 0.95
		light.shadow_enabled = false
		light.distance_fade_enabled = true
		light.distance_fade_begin = 42.0
		light.position = Vector3(0.0, h - 0.55, 0.0)
		room.add_child(light)


func _add_door_wall_z(room: Node3D, base_w: Vector3, wall_w: float, wall_h: float, wt: float, wz: float, door_w: float, door_h: float, mat: Material) -> void:
	var seg_w: float = maxf(0.5, (wall_w - door_w) * 0.5)
	for sx in [-1.0, 1.0]:
		var px: float = sx * (door_w * 0.5 + seg_w * 0.5)
		_add_interior_box(room, base_w, Vector3(px, wall_h * 0.5, wz), Vector3(seg_w, wall_h, wt), mat, true)
	var lintel_h: float = wall_h - door_h
	if lintel_h > 0.1:
		_add_interior_box(room, base_w, Vector3(0.0, door_h + lintel_h * 0.5, wz), Vector3(door_w, lintel_h, wt), mat, true)


func _add_door_wall_x(room: Node3D, base_w: Vector3, wall_d: float, wall_h: float, wt: float, wx: float, door_w: float, door_h: float, mat: Material) -> void:
	var seg_d: float = maxf(0.5, (wall_d - door_w) * 0.5)
	for sz in [-1.0, 1.0]:
		var pz: float = sz * (door_w * 0.5 + seg_d * 0.5)
		_add_interior_box(room, base_w, Vector3(wx, wall_h * 0.5, pz), Vector3(wt, wall_h, seg_d), mat, true)
	var lintel_h: float = wall_h - door_h
	if lintel_h > 0.1:
		_add_interior_box(room, base_w, Vector3(wx, door_h + lintel_h * 0.5, 0.0), Vector3(wt, lintel_h, door_w), mat, true)


func _add_interior_box(parent: Node3D, base_world: Vector3, local_pos: Vector3, size: Vector3, mat: Material, with_collider: bool) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = local_pos
	parent.add_child(mi)
	if with_collider:
		_add_building_collider(base_world + local_pos, size)


func _place_furniture(rel_path: String, world_pos: Vector3, rot_y_deg: float, sc: float, add_collider: bool = false) -> void:
	var ps: PackedScene = _load_glb(rel_path)
	if ps == null:
		return
	var inst: Node3D = ps.instantiate() as Node3D
	if inst == null:
		return
	var ab := _compute_local_aabb(inst)
	var center_xz := Vector3(ab.get_center().x, 0.0, ab.get_center().z) * sc
	# Rotate offset around Y
	var rot_rad := deg_to_rad(rot_y_deg)
	var rotated_off := Vector3(
		center_xz.x * cos(rot_rad) - center_xz.z * sin(rot_rad),
		0.0,
		center_xz.x * sin(rot_rad) + center_xz.z * cos(rot_rad)
	)
	inst.position = world_pos - rotated_off
	inst.rotation_degrees.y = rot_y_deg
	inst.scale = Vector3(sc, sc, sc)
	_disable_shadows_recursive(inst)
	_interiors_root.add_child(inst)

	if add_collider:
		var sx: float = maxf(0.4, ab.size.x * sc)
		var sy: float = maxf(0.4, ab.size.y * sc)
		var sz: float = maxf(0.4, ab.size.z * sc)
		var rot_mod: int = int(round(absf(rot_y_deg) / 90.0)) % 2
		_add_building_collider(world_pos + Vector3(0.0, sy * 0.5, 0.0), Vector3(sz if rot_mod == 1 else sx, sy, sx if rot_mod == 1 else sz))


func _build_enterable_office_with_elevator(center: Vector3, w: float, d: float) -> void:
	# Enterable Police/Office Hub with Furnished Interior AND a working 2-stop Elevator to its 16m rooftop overlook!
	var room_w: float = 22.0
	var room_d: float = 18.0
	var room_h: float = 5.2
	var roof_y_world: float = 16.0
	var origin := center + Vector3(0.0, SIDEWALK_TOP_Y, 0.0)
	var roof_y: float = roof_y_world - SIDEWALK_TOP_Y

	_build_hollow_room(origin, Vector3(room_w, room_h, room_d), 4.4, 3.6, Vector3(0.0, 0.0, -1.0), _mat_limestone, _mat_interior_floor, _mat_interior_ceiling, true, true, Vector3(1.0, 0.0, 0.0))

	# Partition wall inside office
	_add_interior_box(_interiors_root, origin, Vector3(-3.0, 2.2, 2.0), Vector3(8.0, 4.4, 0.35), _mat_interior_wall, true)

	# Office Furniture
	_place_furniture("furniture/desk.glb", origin + Vector3(-6.0, 0.0, -2.5), 0.0, 2.2, true)
	_place_furniture("furniture/chairDesk.glb", origin + Vector3(-6.0, 0.0, -3.7), 0.0, 2.0, false)
	_place_furniture("furniture/computerScreen.glb", origin + Vector3(-5.8, 0.84, -2.4), 180.0, 2.0, false)
	_place_furniture("furniture/bookcaseOpen.glb", origin + Vector3(-9.5, 0.0, 4.5), 90.0, 2.3, true)
	_place_furniture("furniture/loungeSofa.glb", origin + Vector3(6.8, 0.0, -2.0), -90.0, 2.2, true)
	_place_furniture("furniture/tableCoffee.glb", origin + Vector3(4.5, 0.0, -2.0), 0.0, 2.0, false)
	_place_furniture("furniture/pottedPlant.glb", origin + Vector3(9.0, 0.0, -6.8), 0.0, 2.4, false)
	_place_furniture("survival/box-large.glb", origin + Vector3(-7.0, 0.0, 6.2), 15.0, 2.5, true)
	_place_furniture("survival/barrel.glb", origin + Vector3(-4.5, 0.0, 6.5), 0.0, 2.8, true)

	# Interior Loot Spot
	_interior_loot_spots.append({"pos": origin + Vector3(-6.0, 0.05, 5.0), "type": "heavy_ammo"})
	_interior_loot_spots.append({"pos": origin + Vector3(5.5, 0.05, 4.0), "type": "medkit"})

	# Upper Floors Core + Roof Deck (top exactly at y = 16.0 world!)
	var upper_h: float = roof_y - (room_h + 0.30) - 0.80
	_add_box_with_collider(_skyscrapers_root, origin, Vector3(0.0, room_h + 0.30 + upper_h * 0.5, 0.0), Vector3(room_w, upper_h, room_d), _mat_window_office)
	_add_box_with_collider(_skyscrapers_root, origin, Vector3(0.0, roof_y - 0.4, 0.0), Vector3(room_w + 1.0, 0.8, room_d + 1.0), _mat_limestone)

	# Rooftop Parapets (with doorway gap on East +X side directly facing the elevator doors!)
	for sz in [-1.0, 1.0]:
		_add_box_with_collider(_skyscrapers_root, origin, Vector3(0.0, roof_y + 0.55, sz * (room_d * 0.5 + 0.2)), Vector3(room_w + 0.8, 1.1, 0.45), _mat_limestone)
	_add_box_with_collider(_skyscrapers_root, origin, Vector3(-room_w * 0.5 - 0.2, roof_y + 0.55, 0.0), Vector3(0.45, 1.1, room_d), _mat_limestone)
	var east_seg_d: float = (room_d - 4.8) * 0.5
	for sz in [-1.0, 1.0]:
		_add_box_with_collider(_skyscrapers_root, origin, Vector3(room_w * 0.5 + 0.2, roof_y + 0.55, sz * (2.4 + east_seg_d * 0.5)), Vector3(0.45, 1.1, east_seg_d), _mat_limestone)

	# Working 2-Stop Physical Elevator on the East (+X) side, rotated -90 deg so doors open -X straight onto the rooftop!
	var elev_xz := origin + Vector3(room_w * 0.5 + 3.05, 0.0, 0.0)
	var elev := PhysicalElevator.new()
	elev.elevator_name = "ОФИСНЫЙ ЛИФТ"
	elev.configure(
		elev_xz,
		[SIDEWALK_TOP_Y + 0.04, roof_y_world],
		["1 этаж (Улица/Офис)", "Крыша (Обзорная площадка 16м)"],
		7.5,
		1.0,
		_sound_synth,
		false,
		-90.0
	)
	_elevators_root.add_child(elev)
	_elevators.append(elev)

	# Roof awning & sign
	_spawn_glb("retro_urban/detail-awning-wide.glb", _skyscrapers_root, origin + Vector3(0.0, 3.6, -room_d * 0.5 - 1.2), 180.0, 4.2, false)


func _build_enterable_house(center: Vector3, w: float, d: float, kind: String) -> void:
	var origin := center + Vector3(0.0, SIDEWALK_TOP_Y, 0.0)
	var room_w: float = 16.0
	var room_d: float = 14.0
	var room_h: float = 4.6

	var wall_mat: Material = _mat_brick_brownstone if kind == "apartment" else _mat_granite_dark
	var fl_mat: Material = _mat_interior_wood if kind == "apartment" else _mat_interior_floor

	_build_hollow_room(origin, Vector3(room_w, room_h, room_d), 3.4, 3.2, Vector3(0.0, 0.0, 1.0), wall_mat, fl_mat, _mat_interior_ceiling, true)

	if kind == "apartment":
		# Living Room + Bedroom + Kitchenette
		_add_interior_box(_interiors_root, origin, Vector3(0.0, 2.0, -0.5), Vector3(7.0, 4.0, 0.3), _mat_interior_wall, true)
		_place_furniture("furniture/loungeSofa.glb", origin + Vector3(-4.5, 0.0, 3.2), 90.0, 2.1, true)
		_place_furniture("furniture/tableCoffee.glb", origin + Vector3(-2.5, 0.0, 3.2), 0.0, 2.0, false)
		_place_furniture("furniture/televisionModern.glb", origin + Vector3(-1.0, 0.0, 1.2), 0.0, 2.2, true)
		_place_furniture("furniture/rugRectangle.glb", origin + Vector3(-3.2, 0.02, 3.2), 0.0, 2.2, false)
		_place_furniture("furniture/bedDouble.glb", origin + Vector3(-4.8, 0.0, -4.5), 0.0, 2.2, true)
		_place_furniture("furniture/kitchenFridge.glb", origin + Vector3(6.2, 0.0, -5.2), 180.0, 2.2, true)
		_place_furniture("furniture/kitchenCabinet.glb", origin + Vector3(4.5, 0.0, -5.2), 180.0, 2.2, true)
		_place_furniture("furniture/table.glb", origin + Vector3(4.5, 0.0, 2.5), 0.0, 2.1, true)
		_place_furniture("furniture/lampRoundFloor.glb", origin + Vector3(-6.5, 0.0, -5.5), 0.0, 2.1, false)
		_interior_loot_spots.append({"pos": origin + Vector3(-4.5, 0.05, -2.0), "type": "medkit"})
		# Upper floors facade above enterable ground apartment
		_add_box_with_collider(_skyscrapers_root, origin, Vector3(0.0, room_h + 0.30 + 7.5, 0.0), Vector3(room_w, 15.0, room_d), _mat_window_residential)
		_add_cornice(_skyscrapers_root, origin - center + Vector3(0.0, room_h + 0.30 + 15.0, 0.0), room_w, room_d, 0.8)
		_spawn_glb("retro_urban/balcony-type-a.glb", _skyscrapers_root, origin + Vector3(0.0, 7.2, room_d * 0.5 + 0.5), 0.0, 3.8, false)
	else:
		# Tactical Corner Bodega / Supply Shop
		_place_furniture("furniture/desk.glb", origin + Vector3(-4.5, 0.0, -2.8), 0.0, 2.2, true)
		_place_furniture("furniture/bookcaseOpen.glb", origin + Vector3(5.8, 0.0, -4.5), 180.0, 2.3, true)
		_place_furniture("furniture/bookcaseOpen.glb", origin + Vector3(5.8, 0.0, 0.0), 180.0, 2.3, true)
		_place_furniture("furniture/cardboardBoxOpen.glb", origin + Vector3(3.0, 0.0, 3.0), 30.0, 2.4, true)
		_place_furniture("survival/barrel.glb", origin + Vector3(-5.5, 0.0, 3.8), 0.0, 2.8, true)
		_place_furniture("survival/box-large.glb", origin + Vector3(0.0, 0.0, -4.5), 0.0, 2.5, true)
		_interior_loot_spots.append({"pos": origin + Vector3(0.0, 0.05, -1.5), "type": "heavy_ammo"})
		_interior_loot_spots.append({"pos": origin + Vector3(4.0, 0.05, 4.0), "type": "ammo"})
		_spawn_glb("retro_urban/detail-awning-wide.glb", _skyscrapers_root, origin + Vector3(0.0, 3.6, room_d * 0.5 + 1.2), 0.0, 4.5, false)
		_add_box_with_collider(_skyscrapers_root, origin, Vector3(0.0, room_h + 0.30 + 6.0, 0.0), Vector3(room_w, 12.0, room_d), _mat_window_residential)


func _build_enterable_warehouse(center: Vector3, w: float, d: float) -> void:
	var origin := center + Vector3(0.0, SIDEWALK_TOP_Y, 0.0)
	var room_w: float = 24.0
	var room_d: float = 18.0
	var room_h: float = 6.0

	_build_hollow_room(origin, Vector3(room_w, room_h, room_d), 5.0, 4.2, Vector3(1.0, 0.0, 0.0), _mat_metal_dark, _mat_interior_floor, _mat_metal_steel, true)
	_place_furniture("survival/box-large.glb", origin + Vector3(-6.5, 0.0, -4.5), 0.0, 3.0, true)
	_place_furniture("survival/box-large.glb", origin + Vector3(-6.5, 0.0, 3.5), 45.0, 3.0, true)
	_place_furniture("survival/barrel.glb", origin + Vector3(-2.0, 0.0, -5.5), 0.0, 3.2, true)
	_place_furniture("survival/barrel.glb", origin + Vector3(-0.5, 0.0, -5.5), 0.0, 3.2, true)
	_place_furniture("furniture/desk.glb", origin + Vector3(4.0, 0.0, -6.2), 0.0, 2.2, true)
	_interior_loot_spots.append({"pos": origin + Vector3(-4.0, 0.05, 0.0), "type": "medkit"})
	_interior_loot_spots.append({"pos": origin + Vector3(2.0, 0.05, 4.5), "type": "heavy_ammo"})

	# Exterior walkable steel ramp leading right onto the 6.3m warehouse roof!
	var ramp_len: float = 16.0
	var ramp_h: float = room_h + 0.30
	var ramp_ang: float = atan2(ramp_h, ramp_len)
	var ramp_hyp: float = sqrt(ramp_len * ramp_len + ramp_h * ramp_h)
	var ramp_pos := origin + Vector3(-room_w * 0.5 + ramp_len * 0.5, ramp_h * 0.5, room_d * 0.5 + 1.8)
	var ramp_mi := MeshInstance3D.new()
	var rb := BoxMesh.new()
	rb.size = Vector3(ramp_hyp, 0.35, 3.0)
	ramp_mi.mesh = rb
	ramp_mi.material_override = _mat_metal_steel
	ramp_mi.position = ramp_pos
	ramp_mi.rotation.z = ramp_ang
	_interiors_root.add_child(ramp_mi)

	var ramp_sb := StaticBody3D.new()
	var ramp_col := CollisionShape3D.new()
	var rbox := BoxShape3D.new()
	rbox.size = rb.size
	ramp_col.shape = rbox
	ramp_sb.position = ramp_pos
	ramp_sb.rotation.z = ramp_ang
	ramp_sb.add_child(ramp_col)
	_interiors_root.add_child(ramp_sb)


# ---------------------------------------------------------------------------
# Detailed Skyscraper Landmarks (Times Square, Chrysler, Glass Tower, Brownstones)
# ---------------------------------------------------------------------------

func _build_chrysler_tower(pos: Vector3, w: float, d: float) -> void:
	var tower := Node3D.new()
	tower.name = "ChryslerTower"
	tower.position = pos
	_skyscrapers_root.add_child(tower)

	var cur_y: float = 0.0
	var base_h: float = 42.0
	_add_box(tower, Vector3(0.0, cur_y + base_h * 0.5, 0.0), Vector3(w, base_h, d), _mat_limestone)
	_add_building_collider(pos + Vector3(0.0, 95.0, 0.0), Vector3(w, 190.0, d))
	_add_ground_lobby_canopy(tower, Vector3(0.0, 0.0, d * 0.5), w * 0.45, 6.8, _mat_granite_dark)
	_add_wall_billboard(tower, Vector3(w * 0.5 + 0.35, 18.0, 0.0), Vector2(d * 0.70, 10.0), _mat_bb_google_search, 90.0)
	_add_cornice(tower, Vector3(0.0, cur_y + base_h, 0.0), w, d, 1.2)
	_add_facade_mullions(tower, Vector3(0.0, cur_y + base_h * 0.5, 0.0), w, base_h, d, _mat_limestone, 7, 5)
	cur_y += base_h

	var w1: float = w * 0.82
	var d1: float = d * 0.82
	var h1: float = 70.0
	_add_box(tower, Vector3(0.0, cur_y + h1 * 0.5, 0.0), Vector3(w1, h1, d1), _mat_window_office)
	_add_cornice(tower, Vector3(0.0, cur_y + h1, 0.0), w1, d1, 1.0)
	_add_facade_mullions(tower, Vector3(0.0, cur_y + h1 * 0.5, 0.0), w1, h1, d1, _mat_limestone, 6, 4)
	cur_y += h1

	var w2: float = w1 * 0.75
	var d2: float = d1 * 0.75
	var h2: float = 70.0
	_add_box(tower, Vector3(0.0, cur_y + h2 * 0.5, 0.0), Vector3(w2, h2, d2), _mat_window_office)
	_add_cornice(tower, Vector3(0.0, cur_y + h2, 0.0), w2, d2, 1.0)
	cur_y += h2

	for step in range(6):
		var factor: float = 1.0 - float(step) * 0.16
		var step_h: float = 5.0
		_add_box(tower, Vector3(0.0, cur_y + step_h * 0.5, 0.0), Vector3(w2 * factor, step_h, d2 * factor), _mat_spire_metal)
		_add_cornice(tower, Vector3(0.0, cur_y + step_h, 0.0), w2 * factor, d2 * factor, 0.5)
		cur_y += step_h

	_add_spire(tower, Vector3(0.0, cur_y, 0.0), 42.0)


func _build_glass_tower(pos: Vector3, w: float, d: float, rng: RandomNumberGenerator, glass_mat: Material, feature_bb_mat: Material) -> void:
	var tower := Node3D.new()
	tower.name = "GlassModernTower"
	tower.position = pos
	_skyscrapers_root.add_child(tower)

	var total_h: float = rng.randf_range(160.0, 210.0)
	_add_ground_lobby_canopy(tower, Vector3(0.0, 0.0, d * 0.5), w * 0.6, 7.0, _mat_granite_dark)
	_add_box(tower, Vector3(0.0, total_h * 0.5, 0.0), Vector3(w, total_h, d), glass_mat)
	_add_box(tower, Vector3(0.0, total_h * 0.5, 0.0), Vector3(w * 0.94, total_h * 0.99, d * 0.94), _mat_window_office)
	_add_building_collider(pos + Vector3(0.0, total_h * 0.5, 0.0), Vector3(w, total_h, d))
	_add_facade_mullions(tower, Vector3(0.0, total_h * 0.5, 0.0), w, total_h, d, _mat_metal_steel, 6, 5)

	if feature_bb_mat == _mat_bb_google_gemini_vert:
		_add_wall_billboard(tower, Vector3(0.0, total_h * 0.45, d * 0.5 + 0.4), Vector2(18.0, 52.0), feature_bb_mat, 0.0)
	elif feature_bb_mat != null:
		_add_wall_billboard(tower, Vector3(0.0, 24.0, d * 0.5 + 0.4), Vector2(w * 0.75, 14.0), feature_bb_mat, 0.0)

	var pent_h: float = 16.0
	_add_box(tower, Vector3(0.0, total_h + pent_h * 0.5, 0.0), Vector3(w * 0.62, pent_h, d * 0.62), _mat_metal_dark)
	_add_hvac_chiller_unit(tower, Vector3(-w * 0.18, total_h + pent_h, -d * 0.18), Vector3(8.0, 3.5, 6.0))
	_add_antenna_communications_mast(tower, Vector3(w * 0.15, total_h + pent_h, d * 0.15), 22.0)
	_add_spire(tower, Vector3(0.0, total_h + pent_h, 0.0), 30.0)


func _build_brownstone(pos: Vector3, w: float, d: float, rng: RandomNumberGenerator) -> void:
	var building := Node3D.new()
	building.name = "ManhattanBrownstone"
	building.position = pos
	_skyscrapers_root.add_child(building)

	var h: float = rng.randf_range(22.0, 34.0)
	_add_box(building, Vector3(0.0, h * 0.5, 0.0), Vector3(w, h, d), _mat_brick_brownstone)
	_add_box(building, Vector3(0.0, h * 0.5, 0.0), Vector3(w * 0.98, h * 0.98, d * 0.98), _mat_window_residential)
	_add_building_collider(pos + Vector3(0.0, h * 0.5, 0.0), Vector3(w, h, d))
	_add_cornice(building, Vector3(0.0, h, 0.0), w, d, 0.9)

	_spawn_glb("retro_urban/detail-awning-wide.glb", _skyscrapers_root, pos + Vector3(w * 0.18, 3.6, d * 0.5 + 1.0), 0.0, 3.6, false)
	_spawn_glb("retro_urban/balcony-type-a.glb", _skyscrapers_root, pos + Vector3(0.0, 7.5, d * 0.5 + 0.5), 0.0, 3.6, false)
	_spawn_glb("retro_urban/balcony-type-a.glb", _skyscrapers_root, pos + Vector3(0.0, 14.5, d * 0.5 + 0.5), 0.0, 3.6, false)
	_add_detailed_water_tower(building, Vector3(0.0, h, 0.0))


func _build_times_square_tower(pos: Vector3, w: float, d: float) -> void:
	var tower := Node3D.new()
	tower.name = "TimesSquareTower"
	tower.position = pos
	_skyscrapers_root.add_child(tower)

	var h: float = 165.0
	_add_ground_lobby_canopy(tower, Vector3(0.0, 0.0, d * 0.5), w * 0.65, 8.0, _mat_granite_dark)
	_add_box(tower, Vector3(0.0, h * 0.5, 0.0), Vector3(w, h, d), _mat_window_office)
	_add_building_collider(pos + Vector3(0.0, h * 0.5, 0.0), Vector3(w, h, d))
	_add_cornice(tower, Vector3(0.0, h, 0.0), w, d, 1.2)
	_add_facade_mullions(tower, Vector3(0.0, h * 0.5, 0.0), w, h, d, _mat_limestone, 8, 6)

	_add_wall_billboard(tower, Vector3(0.0, 20.0, d * 0.5 + 0.45), Vector2(w * 0.85, 16.0), _mat_bb_google_pixel, 0.0)
	_add_wall_billboard(tower, Vector3(w * 0.5 + 0.45, 20.0, 0.0), Vector2(d * 0.82, 16.0), _mat_bb_nasdaq, 90.0)
	_add_wall_billboard(tower, Vector3(0.0, 42.0, d * 0.5 + 0.45), Vector2(w * 0.82, 15.0), _mat_bb_google_search, 0.0)
	_add_wall_billboard(tower, Vector3(w * 0.5 + 0.45, 42.0, 0.0), Vector2(d * 0.82, 15.0), _mat_bb_broadway, 90.0)
	_add_wall_billboard(tower, Vector3(0.0, 42.0, -d * 0.5 - 0.45), Vector2(w * 0.82, 15.0), _mat_bb_nike, 180.0)
	_add_wall_billboard(tower, Vector3(-w * 0.5 - 0.45, 42.0, 0.0), Vector2(d * 0.82, 15.0), _mat_bb_coca_cola, -90.0)
	_add_wall_billboard(tower, Vector3(0.0, 92.0, d * 0.5 + 0.45), Vector2(20.0, 52.0), _mat_bb_google_gemini_vert, 0.0)
	_add_wall_billboard(tower, Vector3(0.0, 92.0, -d * 0.5 - 0.45), Vector2(18.0, 48.0), _mat_bb_coca_cola_vert, 180.0)

	var pent_h: float = 16.0
	_add_box(tower, Vector3(0.0, h + pent_h * 0.5, 0.0), Vector3(w * 0.55, pent_h, d * 0.55), _mat_metal_dark)
	_add_hvac_chiller_unit(tower, Vector3(-w * 0.16, h + pent_h, -d * 0.16), Vector3(8.0, 3.5, 6.0))
	_add_detailed_water_tower(tower, Vector3(w * 0.16, h + pent_h, d * 0.16))
	_add_spire(tower, Vector3(0.0, h + pent_h, 0.0), 36.0)


# ---------------------------------------------------------------------------
# Central Park with Real Downloaded Trees & Benches
# ---------------------------------------------------------------------------

func _build_central_park(center: Vector3, w: float, d: float) -> void:
	var park := Node3D.new()
	park.name = "CentralParkBlock"
	park.position = center
	_park_root.add_child(park)

	var base_y: float = SIDEWALK_TOP_Y
	var grass := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(w * 0.94, 0.04, d * 0.94)
	grass.mesh = box
	grass.material_override = _mat_park_grass
	grass.position.y = base_y + 0.02 # top = base_y + 0.04 (0.20)
	park.add_child(grass)

	var wall_h: float = 0.85
	var wall_thick: float = 0.4
	# Leave pathway openings at the center of each wall!
	var gap: float = 5.4
	for sign_z in [-1.0, 1.0]:
		var seg_w: float = (w * 0.92 - gap) * 0.5
		for sx in [-1.0, 1.0]:
			var wns := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(seg_w, wall_h, wall_thick)
			wns.mesh = b
			wns.material_override = _mat_park_wall
			wns.position = Vector3(sx * (gap * 0.5 + seg_w * 0.5), base_y + 0.04 + wall_h * 0.5, (d * 0.47 - wall_thick * 0.5) * sign_z)
			park.add_child(wns)

	for sign_x in [-1.0, 1.0]:
		var seg_d: float = (d * 0.92 - gap) * 0.5
		for sz in [-1.0, 1.0]:
			var wew := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(wall_thick, wall_h, seg_d)
			wew.mesh = b
			wew.material_override = _mat_park_wall
			wew.position = Vector3((w * 0.47 - wall_thick * 0.5) * sign_x, base_y + 0.04 + wall_h * 0.5, sz * (gap * 0.5 + seg_d * 0.5))
			park.add_child(wew)

	var path_x := MeshInstance3D.new()
	var pm_x := BoxMesh.new()
	pm_x.size = Vector3(w * 0.94, 0.06, 4.8)
	path_x.mesh = pm_x
	path_x.material_override = _mat_park_path
	path_x.position.y = base_y + 0.03 # top = base_y + 0.06 (0.22)
	park.add_child(path_x)

	# Split North-South path into two segments outside path_x so zero Z-fighting at center cross!
	var pz_seg_len: float = (d * 0.94 - 4.8) * 0.5
	if pz_seg_len > 0.2:
		var pm_z := BoxMesh.new()
		pm_z.size = Vector3(4.8, 0.06, pz_seg_len)
		for sz in [-1.0, 1.0]:
			var path_z := MeshInstance3D.new()
			path_z.mesh = pm_z
			path_z.material_override = _mat_park_path
			path_z.position = Vector3(0.0, base_y + 0.03, sz * (2.4 + pz_seg_len * 0.5))
			park.add_child(path_z)

	# Downloaded GLB Benches along pathways
	for bx in [-w * 0.22, w * 0.22]:
		_spawn_glb("retro_urban/detail-bench.glb", park, Vector3(bx, base_y + 0.04, -3.4), 0.0, 3.2, false)
		_spawn_glb("retro_urban/detail-bench.glb", park, Vector3(bx, base_y + 0.04, 3.4), 180.0, 3.2, false)

	# Downloaded GLB Trees & Shrubs
	var tree_models: Array[String] = [
		"retro_urban/tree-park-large.glb",
		"retro_urban/tree-large.glb",
		"retro_urban/tree-pine-large.glb",
		"city_suburban/tree-large.glb",
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 88776655
	for i in range(28):
		var tx: float = rng.randf_range(-w * 0.41, w * 0.41)
		var tz: float = rng.randf_range(-d * 0.41, d * 0.41)
		if absf(tx) < 4.2 or absf(tz) < 4.2:
			continue
		var m_path: String = tree_models[rng.randi_range(0, tree_models.size() - 1)]
		var sc: float = rng.randf_range(5.2, 7.2)
		_spawn_glb(m_path, park, Vector3(tx, base_y + 0.04, tz), rng.randf_range(0.0, 360.0), sc, false)
		if rng.randf() > 0.55:
			_spawn_glb("retro_urban/tree-shrub.glb", park, Vector3(tx + 2.2, base_y + 0.04, tz + 1.5), rng.randf_range(0.0, 360.0), 4.0, false)


# ---------------------------------------------------------------------------
# World Quarantine Boundaries
# ---------------------------------------------------------------------------

func _build_world_boundaries() -> void:
	var min_x: float = _world_bounds.position.x
	var max_x: float = _world_bounds.end.x
	var min_z: float = _world_bounds.position.y
	var max_z: float = _world_bounds.end.y
	var span_x: float = _world_bounds.size.x
	var span_z: float = _world_bounds.size.y
	var cx: float = min_x + span_x * 0.5
	var cz: float = min_z + span_z * 0.5

	# 4 Invisible tall StaticBody3D boundary walls (y = -20..300m) so player & zombies never leave map at any altitude
	var wall_h: float = 320.0
	var wall_t: float = 4.0
	_add_building_collider(Vector3(cx, 140.0, min_z - wall_t * 0.5), Vector3(span_x + 24.0, wall_h, wall_t))
	_add_building_collider(Vector3(cx, 140.0, max_z + wall_t * 0.5), Vector3(span_x + 24.0, wall_h, wall_t))
	_add_building_collider(Vector3(min_x - wall_t * 0.5, 140.0, cz), Vector3(wall_t, wall_h, span_z + 24.0))
	_add_building_collider(Vector3(max_x + wall_t * 0.5, 140.0, cz), Vector3(wall_t, wall_h, span_z + 24.0))

	# Continuous Gap-Free Quarantine Concrete Barriers + Tall Fortified Fence along all 4 perimeter edges!
	var step: float = 2.62
	var idx_x: int = 0
	var x_pos: float = min_x + 1.3
	while x_pos <= max_x - 0.8:
		_spawn_glb("retro_urban/detail-barrier-strong-type-a.glb", _boundary_root, Vector3(x_pos, 0.05, min_z + 0.45), 0.0, 4.2, false)
		_spawn_glb("retro_urban/detail-barrier-strong-type-a.glb", _boundary_root, Vector3(x_pos, 0.05, max_z - 0.45), 180.0, 4.2, false)
		_spawn_glb("survival/fence-fortified.glb", _boundary_root, Vector3(x_pos, 0.05, min_z - 0.25), 0.0, 5.4, false)
		_spawn_glb("survival/fence-fortified.glb", _boundary_root, Vector3(x_pos, 0.05, max_z + 0.25), 180.0, 5.4, false)
		if idx_x % 5 == 0:
			_spawn_glb("cars/cone.glb", _boundary_root, Vector3(x_pos, 0.05, min_z + 1.6), 0.0, 1.8, false)
			_spawn_glb("cars/cone.glb", _boundary_root, Vector3(x_pos, 0.05, max_z - 1.6), 0.0, 1.8, false)
		if idx_x % 10 == 0:
			_add_boundary_beacon(Vector3(x_pos, 0.05, min_z + 0.2))
			_add_boundary_beacon(Vector3(x_pos, 0.05, max_z - 0.2))
		idx_x += 1
		x_pos += step

	var idx_z: int = 0
	var z_pos: float = min_z + 1.3
	while z_pos <= max_z - 0.8:
		_spawn_glb("retro_urban/detail-barrier-strong-type-a.glb", _boundary_root, Vector3(min_x + 0.45, 0.05, z_pos), 90.0, 4.2, false)
		_spawn_glb("retro_urban/detail-barrier-strong-type-a.glb", _boundary_root, Vector3(max_x - 0.45, 0.05, z_pos), -90.0, 4.2, false)
		_spawn_glb("survival/fence-fortified.glb", _boundary_root, Vector3(min_x - 0.25, 0.05, z_pos), 90.0, 5.4, false)
		_spawn_glb("survival/fence-fortified.glb", _boundary_root, Vector3(max_x + 0.25, 0.05, z_pos), -90.0, 5.4, false)
		if idx_z % 5 == 0:
			_spawn_glb("cars/cone.glb", _boundary_root, Vector3(min_x + 1.6, 0.05, z_pos), 0.0, 1.8, false)
			_spawn_glb("cars/cone.glb", _boundary_root, Vector3(max_x - 1.6, 0.05, z_pos), 0.0, 1.8, false)
		if idx_z % 10 == 0:
			_add_boundary_beacon(Vector3(min_x + 0.2, 0.05, z_pos))
			_add_boundary_beacon(Vector3(max_x - 0.2, 0.05, z_pos))
		idx_z += 1
		z_pos += step


func _add_boundary_beacon(pos: Vector3) -> void:
	var post := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.24, 3.2, 0.24)
	post.mesh = pm
	post.material_override = _mat_metal_dark
	post.position = pos + Vector3(0.0, 1.6, 0.0)
	_boundary_root.add_child(post)

	var lamp := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.36, 0.36, 0.36)
	lamp.mesh = lm
	lamp.material_override = _mat_beacon_red
	lamp.position = pos + Vector3(0.0, 3.3, 0.0)
	_boundary_root.add_child(lamp)


# ---------------------------------------------------------------------------
# Traffic Lights & Moving Downloaded GLB Vehicles
# ---------------------------------------------------------------------------

func _build_traffic_lights(step_x: float, step_z: float, off_x: float, off_z: float) -> void:
	for gx in range(city_grid_x):
		for gz in range(city_grid_z):
			var bx: float = float(gx) * step_x - off_x + block_width * 0.5
			var bz: float = float(gz) * step_z - off_z + block_depth * 0.5
			# Place poles solidly on sidewalk corners overhanging into adjacent street/avenue!
			_spawn_traffic_signal(Vector3(bx - block_width * 0.5 + 1.1, SIDEWALK_TOP_Y, bz + block_depth * 0.5 - 1.1), true)
			_spawn_traffic_signal(Vector3(bx + block_width * 0.5 - 1.1, SIDEWALK_TOP_Y, bz - block_depth * 0.5 + 1.1), false)


func _spawn_traffic_signal(pos: Vector3, is_north_south: bool) -> void:
	var tl_node := Node3D.new()
	tl_node.position = pos
	_traffic_lights_root.add_child(tl_node)

	var pole := MeshInstance3D.new()
	var p_mesh := CylinderMesh.new()
	p_mesh.top_radius = 0.08
	p_mesh.bottom_radius = 0.12
	p_mesh.height = 5.2
	p_mesh.radial_segments = 8
	p_mesh.rings = 1
	pole.mesh = p_mesh
	pole.material_override = _mat_taxi_yellow_pole
	pole.position.y = 2.6
	tl_node.add_child(pole)

	var arm := MeshInstance3D.new()
	var a_mesh := BoxMesh.new()
	a_mesh.size = Vector3(0.15, 0.15, 3.5) if is_north_south else Vector3(3.5, 0.15, 0.15)
	arm.mesh = a_mesh
	arm.material_override = _mat_taxi_yellow_pole
	arm.position = Vector3(0.0, 5.0, 1.75) if is_north_south else Vector3(1.75, 5.0, 0.0)
	tl_node.add_child(arm)

	var box := MeshInstance3D.new()
	var b_mesh := BoxMesh.new()
	b_mesh.size = Vector3(0.4, 1.2, 0.35) if is_north_south else Vector3(0.35, 1.2, 0.4)
	box.mesh = b_mesh
	box.material_override = _mat_taxi_yellow_pole
	box.position = Vector3(0.0, 4.8, 3.2) if is_north_south else Vector3(3.2, 4.8, 0.0)
	tl_node.add_child(box)

	var prefix: String = "ns_" if is_north_south else "ew_"
	for spec in [
		{"name": "red", "dy": 0.35, "mat": _mat_tl_red_on},
		{"name": "yel", "dy": 0.0, "mat": _mat_tl_off},
		{"name": "grn", "dy": -0.35, "mat": _mat_tl_off},
	]:
		var lens := MeshInstance3D.new()
		lens.name = prefix + spec["name"]
		lens.mesh = _shared_lens_mesh
		lens.material_override = spec["mat"]
		lens.position = box.position + Vector3(0.0, spec["dy"], -0.16 if is_north_south else 0.0)
		tl_node.add_child(lens)


func _update_traffic_lights(delta: float) -> void:
	_traffic_cycle_timer += delta
	var cycle: float = fmod(_traffic_cycle_timer, 32.0)
	var prev_state: int = _traffic_state

	if cycle < 13.0:
		_traffic_state = 0
	elif cycle < 16.0:
		_traffic_state = 1
	elif cycle < 29.0:
		_traffic_state = 2
	else:
		_traffic_state = 3

	if _traffic_state != prev_state or _traffic_cycle_timer < 0.2:
		if is_instance_valid(_tl_batch_ns_red):
			_tl_batch_ns_red.material_override = _mat_tl_red_on if (_traffic_state >= 2) else _mat_tl_off
			_tl_batch_ns_yel.material_override = _mat_tl_yellow_on if (_traffic_state == 1) else _mat_tl_off
			_tl_batch_ns_grn.material_override = _mat_tl_green_on if (_traffic_state == 0) else _mat_tl_off
			_tl_batch_ew_red.material_override = _mat_tl_red_on if (_traffic_state <= 1) else _mat_tl_off
			_tl_batch_ew_yel.material_override = _mat_tl_yellow_on if (_traffic_state == 3) else _mat_tl_off
			_tl_batch_ew_grn.material_override = _mat_tl_green_on if (_traffic_state == 2) else _mat_tl_off


func _populate_city_life(step_x: float, step_z: float, off_x: float, off_z: float, rng: RandomNumberGenerator) -> void:
	# 1. Moving Real GLB Vehicles on Avenues (North-South)
	for gx in range(city_grid_x + 1):
		var ave_x: float = float(gx) * step_x - off_x - avenue_width * 0.5
		_spawn_moving_vehicle(Vector3(ave_x + 5.0, 0.05, rng.randf_range(-off_z, off_z)), 0.0, true, rng)
		_spawn_moving_vehicle(Vector3(ave_x - 5.0, 0.05, rng.randf_range(-off_z, off_z)), 180.0, true, rng)

	# 2. Moving Real GLB Vehicles on Cross Streets (East-West)
	for gz in range(city_grid_z + 1):
		var str_z: float = float(gz) * step_z - off_z - street_width * 0.5
		_spawn_moving_vehicle(Vector3(rng.randf_range(-off_x, off_x), 0.05, str_z + 4.0), -90.0, false, rng)
		_spawn_moving_vehicle(Vector3(rng.randf_range(-off_x, off_x), 0.05, str_z - 4.0), 90.0, false, rng)

	# 3. Curbside Parked GLB Vehicles (Police, Ambulances, Taxis, Sedans, Firetrucks, Cargo Trucks)
	var parked_models: Array[String] = [
		"cars/taxi.glb", "cars/police.glb", "cars/ambulance.glb",
		"cars/sedan.glb", "cars/suv-luxury.glb", "cars/delivery.glb", "cars/firetruck.glb"
	]
	for gx in range(city_grid_x):
		var ave_x: float = float(gx) * step_x - off_x - avenue_width * 0.5 + 10.2
		for i in range(2):
			var pz: float = rng.randf_range(-off_z + 18.0, off_z - 18.0)
			var m_path: String = parked_models[rng.randi_range(0, parked_models.size() - 1)]
			_spawn_static_glb_car(m_path, Vector3(ave_x, 0.05, pz), 180.0 if (i % 2 == 0) else 0.0)

	# 4. Animated Pedestrians along Sidewalks
	for gx in range(city_grid_x):
		for gz in range(city_grid_z):
			var bx: float = float(gx) * step_x - off_x + block_width * 0.5
			var bz: float = float(gz) * step_z - off_z + block_depth * 0.5
			_spawn_pedestrian(Vector3(bx + rng.randf_range(-block_width * 0.35, block_width * 0.35), SIDEWALK_TOP_Y, bz - block_depth * 0.46), rng)

	# 5. Streetlights with Street Name Signs (1 OmniLight per intersection corner)
	for gx in range(city_grid_x):
		for gz in range(city_grid_z):
			var bx: float = float(gx) * step_x - off_x + block_width * 0.5
			var bz: float = float(gz) * step_z - off_z + block_depth * 0.5
			_spawn_streetlight(Vector3(bx - block_width * 0.48, SIDEWALK_TOP_Y, bz - block_depth * 0.48), true, true)
			_spawn_streetlight(Vector3(bx + block_width * 0.48, SIDEWALK_TOP_Y, bz - block_depth * 0.48), false, false)
			_spawn_streetlight(Vector3(bx - block_width * 0.48, SIDEWALK_TOP_Y, bz + block_depth * 0.48), false, false)
			_spawn_streetlight(Vector3(bx + block_width * 0.48, SIDEWALK_TOP_Y, bz + block_depth * 0.48), true, false)

	# 6. LinkNYC Kiosks, Dumpsters & Urban Street Props along East Sidewalk Edges (clear of building lobbies!)
	for gx in range(city_grid_x):
		var kx: float = float(gx) * step_x - off_x + block_width - 1.8
		_spawn_linknyc_kiosk(Vector3(kx, SIDEWALK_TOP_Y, -off_z + step_z * 0.35))
		_spawn_linknyc_kiosk(Vector3(kx, SIDEWALK_TOP_Y, -off_z + step_z * 2.35))
		_spawn_glb("retro_urban/detail-dumpster-open.glb", _props_root, Vector3(kx - 1.0, SIDEWALK_TOP_Y, -off_z + step_z * 1.25), 90.0, 2.8, false)
		_spawn_glb("retro_urban/detail-dumpster-closed.glb", _props_root, Vector3(kx - 1.0, SIDEWALK_TOP_Y, -off_z + step_z * 3.25), 90.0, 2.8, false)

	# 7. Subway Entrances along East sidewalk edge
	_spawn_subway_entrance(Vector3(step_x * 2.0 - off_x + block_width - 2.0, SIDEWALK_TOP_Y, step_z * 0.5 - off_z))
	_spawn_subway_entrance(Vector3(step_x * 3.0 - off_x + block_width - 2.0, SIDEWALK_TOP_Y, step_z * 1.5 - off_z))

	# 8. Fire Hydrants along East sidewalk curb
	for gx in range(city_grid_x):
		var fx: float = float(gx) * step_x - off_x + block_width - 1.1
		_spawn_fire_hydrant(Vector3(fx, SIDEWALK_TOP_Y, -off_z + step_z * 0.5))
		_spawn_fire_hydrant(Vector3(fx, SIDEWALK_TOP_Y, -off_z + step_z * 2.5))

	# 9. Rising Street Steam Vents
	_spawn_steam_vent(Vector3(-off_x + step_x * 1.5 - avenue_width * 0.5, 0.05, -off_z + step_z * 1.2))
	_spawn_steam_vent(Vector3(-off_x + step_x * 2.5 - avenue_width * 0.5, 0.05, -off_z + step_z * 2.8))
	_spawn_steam_vent(Vector3(-off_x + step_x * 0.5 - avenue_width * 0.5, 0.05, -off_z + step_z * 3.4))


func _spawn_moving_vehicle(pos: Vector3, heading_deg: float, is_ns: bool, rng: RandomNumberGenerator) -> void:
	var veh := Node3D.new()
	veh.position = pos
	veh.rotation_degrees.y = heading_deg
	_vehicles_root.add_child(veh)

	var car_models: Array[String] = [
		"cars/taxi.glb", "cars/taxi.glb", "cars/police.glb",
		"cars/sedan.glb", "cars/sedan-sports.glb", "cars/suv.glb",
		"cars/suv-luxury.glb", "cars/ambulance.glb", "cars/delivery.glb"
	]
	var chosen: String = car_models[rng.randi_range(0, car_models.size() - 1)]
	var sc: float = 1.55
	if "delivery" in chosen or "ambulance" in chosen:
		sc = 1.62
	# Rotate GLB 180 deg because Kenney cars face +Z while Godot forward is -Z, and lift so tires sit cleanly on road!
	var car_inst := _spawn_glb(chosen, veh, Vector3.ZERO, 180.0, sc, false)
	if car_inst:
		var ab := _compute_local_aabb(car_inst)
		car_inst.position.y = -ab.position.y * sc

	# Glowing emissive headlights (zero dynamic SpotLight3D overhead per car!)
	for lx in [-0.75, 0.75]:
		var hl := MeshInstance3D.new()
		var hb := BoxMesh.new()
		hb.size = Vector3(0.32, 0.16, 0.08)
		hl.mesh = hb
		hl.material_override = _mat_taxi_light
		hl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hl.position = Vector3(lx, 0.65, -2.25)
		veh.add_child(hl)

	var cruise_spd: float = rng.randf_range(12.0, 17.0)
	_moving_vehicles.append({
		"node": veh,
		"speed": cruise_spd,
		"max_speed": cruise_spd,
		"is_ns": is_ns,
		"heading": heading_deg
	})


func _spawn_static_glb_car(rel_path: String, pos: Vector3, heading_deg: float) -> void:
	var car := Node3D.new()
	car.position = pos
	car.rotation_degrees.y = heading_deg
	_static_cars_root.add_child(car)
	var sc: float = 1.58
	var car_inst := _spawn_glb(rel_path, car, Vector3.ZERO, 180.0, sc, false)
	if car_inst:
		var ab := _compute_local_aabb(car_inst)
		car_inst.position.y = -ab.position.y * sc
	var rot_mod: int = int(round(absf(heading_deg) / 90.0)) % 2
	_add_building_collider(pos + Vector3(0.0, 0.95, 0.0), Vector3(4.6 if rot_mod == 1 else 2.2, 1.9, 2.2 if rot_mod == 1 else 4.6))


func _update_vehicles(delta: float) -> void:
	var total_step_x: float = block_width + avenue_width
	var total_step_z: float = block_depth + street_width
	var min_x: float = _world_bounds.position.x + 4.0
	var max_x: float = _world_bounds.end.x - 4.0
	var min_z: float = _world_bounds.position.y + 4.0
	var max_z: float = _world_bounds.end.y - 4.0

	var ns_stop: bool = (_traffic_state != 0)
	var ew_stop: bool = (_traffic_state != 2)

	for v in _moving_vehicles:
		var node: Node3D = v["node"]
		if not is_instance_valid(node):
			continue

		var is_ns: bool = bool(v["is_ns"])
		var should_stop: bool = false

		if is_ns:
			var cur_z: float = node.position.z
			var heading_north: bool = (absf(float(v["heading"])) < 1.0)
			for gz in range(city_grid_z + 1):
				var str_z: float = float(gz) * total_step_z - (float(city_grid_z) * total_step_z) * 0.5 - street_width * 0.5
				var dist: float = (cur_z - str_z) if heading_north else (str_z - cur_z)
				if dist > 2.0 and dist < 17.0 and ns_stop:
					should_stop = true
					break
		else:
			var cur_x: float = node.position.x
			var heading_east: bool = (float(v["heading"]) < 0.0)
			for gx in range(city_grid_x + 1):
				var ave_x: float = float(gx) * total_step_x - (float(city_grid_x) * total_step_x) * 0.5 - avenue_width * 0.5
				var dist: float = (ave_x - cur_x) if heading_east else (cur_x - ave_x)
				if dist > 2.0 and dist < 17.0 and ew_stop:
					should_stop = true
					break

		var target_spd: float = 0.0 if should_stop else float(v["max_speed"])
		v["speed"] = move_toward(float(v["speed"]), target_spd, 18.0 * delta)

		var forward: Vector3 = -node.transform.basis.z
		node.position += forward * float(v["speed"]) * delta

		if node.position.z > max_z:
			node.position.z = min_z
		elif node.position.z < min_z:
			node.position.z = max_z
		if node.position.x > max_x:
			node.position.x = min_x
		elif node.position.x < min_x:
			node.position.x = max_x


# ---------------------------------------------------------------------------
# Pedestrians, Steam, Props & Architectural Helpers
# ---------------------------------------------------------------------------

func _spawn_pedestrian(pos: Vector3, rng: RandomNumberGenerator) -> void:
	var ped := Node3D.new()
	ped.position = pos
	_pedestrians_root.add_child(ped)

	var coat_mat: StandardMaterial3D = _shared_ped_coat_mats[rng.randi_range(0, _shared_ped_coat_mats.size() - 1)]
	var torso := MeshInstance3D.new()
	torso.mesh = _shared_ped_torso_mesh
	torso.material_override = coat_mat
	torso.position.y = 1.1
	ped.add_child(torso)

	var head := MeshInstance3D.new()
	head.mesh = _shared_ped_head_mesh
	head.material_override = _shared_ped_head_mat
	head.position.y = 1.7
	ped.add_child(head)

	var leg_l := MeshInstance3D.new()
	leg_l.mesh = _shared_ped_leg_mesh
	leg_l.material_override = _shared_ped_pants_mat
	leg_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	leg_l.position = Vector3(-0.14, 0.38, 0.0)
	ped.add_child(leg_l)

	var leg_r := MeshInstance3D.new()
	leg_r.mesh = _shared_ped_leg_mesh
	leg_r.material_override = _shared_ped_pants_mat
	leg_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	leg_r.position = Vector3(0.14, 0.38, 0.0)
	ped.add_child(leg_r)

	var walk_dir: float = 1.0 if rng.randf() > 0.5 else -1.0
	_pedestrians.append({
		"node": ped,
		"leg_l": leg_l,
		"leg_r": leg_r,
		"dir": walk_dir,
		"speed": rng.randf_range(1.6, 2.4),
		"anim_phase": rng.randf() * TAU
	})


func _update_pedestrians(delta: float) -> void:
	for p in _pedestrians:
		var node: Node3D = p["node"]
		if not is_instance_valid(node):
			continue
		p["anim_phase"] += delta * 7.0 * float(p["speed"])
		var phase: float = float(p["anim_phase"])
		var spd: float = float(p["speed"]) * float(p["dir"])
		node.position.x += spd * delta
		var leg_l: MeshInstance3D = p["leg_l"]
		var leg_r: MeshInstance3D = p["leg_r"]
		if is_instance_valid(leg_l) and is_instance_valid(leg_r):
			leg_l.rotation.x = sin(phase) * 0.45
			leg_r.rotation.x = -sin(phase) * 0.45
		if node.position.x > _world_bounds.end.x - 16.0 or node.position.x < _world_bounds.position.x + 16.0:
			p["dir"] = -float(p["dir"])
			node.rotation_degrees.y = 0.0 if float(p["dir"]) > 0.0 else 180.0


func _spawn_steam_vent(pos: Vector3) -> void:
	var vent := Node3D.new()
	vent.name = "SteamVent"
	vent.position = pos
	_props_root.add_child(vent)

	var pipe := MeshInstance3D.new()
	var p_mesh := CylinderMesh.new()
	p_mesh.top_radius = 0.30
	p_mesh.bottom_radius = 0.33
	p_mesh.height = 2.2
	p_mesh.radial_segments = 10
	p_mesh.rings = 1
	pipe.mesh = p_mesh
	pipe.material_override = _mat_steam_pipe
	pipe.position.y = 1.1
	vent.add_child(pipe)

	for i in range(4):
		_add_steam_puff(pos + Vector3(0.0, 2.3 + float(i) * 0.7, 0.0))


func _add_steam_puff(pos: Vector3) -> void:
	var puff := MeshInstance3D.new()
	puff.mesh = _shared_steam_mesh
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.90, 0.92, 0.96, 0.16)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material_override = mat
	puff.position = pos
	_steam_root.add_child(puff)

	_steam_puffs.append({"node": puff, "mat": mat, "life": 0.0, "max_life": 2.2, "origin": pos})


func _update_steam(delta: float) -> void:
	for i in range(_steam_puffs.size() - 1, -1, -1):
		var item: Dictionary = _steam_puffs[i]
		var puff: MeshInstance3D = item["node"]
		if not is_instance_valid(puff):
			_steam_puffs.remove_at(i)
			continue
		item["life"] += delta
		var t: float = float(item["life"]) / float(item["max_life"])
		if t >= 1.0:
			item["life"] = 0.0
			t = 0.0
			puff.position = item["origin"]
		puff.position.y += delta * 1.8
		puff.position.x += delta * 0.35
		var scale_val: float = 0.8 + t * 1.4
		puff.scale = Vector3(scale_val, scale_val, scale_val)
		var mat: StandardMaterial3D = item["mat"]
		mat.albedo_color.a = (1.0 - t) * 0.18


func _spawn_linknyc_kiosk(pos: Vector3) -> void:
	var kiosk := Node3D.new()
	kiosk.name = "LinkNYC_Kiosk"
	kiosk.position = pos
	_props_root.add_child(kiosk)

	var body := MeshInstance3D.new()
	var b_mesh := BoxMesh.new()
	b_mesh.size = Vector3(0.95, 2.8, 0.30)
	body.mesh = b_mesh
	body.material_override = _mat_kiosk_body
	body.position.y = 1.4
	kiosk.add_child(body)

	for sz in [-1.0, 1.0]:
		var screen := MeshInstance3D.new()
		var q_mesh := QuadMesh.new()
		q_mesh.size = Vector2(0.85, 2.2)
		screen.mesh = q_mesh
		screen.material_override = _mat_kiosk_screen
		screen.position = Vector3(0.0, 1.45, 0.16 * sz)
		screen.rotation_degrees.y = 0.0 if sz > 0.0 else 180.0
		kiosk.add_child(screen)


func _spawn_streetlight(pos: Vector3, with_street_signs: bool, with_light: bool = true) -> void:
	var post := Node3D.new()
	post.position = pos
	_lights_root.add_child(post)

	_spawn_glb("retro_urban/detail-light-single.glb", post, Vector3.ZERO, 0.0, 6.0, false)

	if with_light:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.94, 0.80)
		light.light_energy = 3.2
		light.omni_range = 24.0
		light.omni_attenuation = 1.35
		light.shadow_enabled = false
		light.distance_fade_enabled = true
		light.distance_fade_begin = 52.0
		light.distance_fade_length = 18.0
		light.position = Vector3(0.0, 5.5, 0.45)
		post.add_child(light)
		_street_lights.append(light)

	if with_street_signs:
		var sign := MeshInstance3D.new()
		var s_mesh := BoxMesh.new()
		s_mesh.size = Vector3(1.2, 0.28, 0.04)
		sign.mesh = s_mesh
		sign.material_override = _mat_street_signs
		sign.position = Vector3(0.4, 4.4, 0.0)
		post.add_child(sign)


func _spawn_subway_entrance(pos: Vector3) -> void:
	var sub := Node3D.new()
	sub.name = "SubwayEntrance"
	sub.position = pos
	_props_root.add_child(sub)

	var rail := MeshInstance3D.new()
	var r_mesh := BoxMesh.new()
	r_mesh.size = Vector3(2.8, 1.2, 5.5)
	rail.mesh = r_mesh
	rail.material_override = _mat_subway_green
	rail.position.y = 0.6
	sub.add_child(rail)

	var stair := MeshInstance3D.new()
	var s_mesh := BoxMesh.new()
	s_mesh.size = Vector3(2.4, 0.2, 5.1)
	stair.mesh = s_mesh
	stair.material_override = _mat_metal_dark
	stair.position.y = 1.15
	sub.add_child(stair)

	for lx in [-1.4, 1.4]:
		var post := MeshInstance3D.new()
		var p_mesh := CylinderMesh.new()
		p_mesh.top_radius = 0.04
		p_mesh.bottom_radius = 0.06
		p_mesh.height = 2.5
		p_mesh.radial_segments = 8
		p_mesh.rings = 1
		post.mesh = p_mesh
		post.material_override = _mat_subway_green
		post.position = Vector3(lx, 1.25, -2.6)
		sub.add_child(post)

		var globe := MeshInstance3D.new()
		var g_mesh := SphereMesh.new()
		g_mesh.radius = 0.25
		g_mesh.height = 0.5
		g_mesh.radial_segments = 10
		g_mesh.rings = 5
		globe.mesh = g_mesh
		globe.material_override = _mat_subway_globe
		globe.position = Vector3(lx, 2.5, -2.6)
		sub.add_child(globe)


func _spawn_fire_hydrant(pos: Vector3) -> void:
	var fh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.16
	cyl.bottom_radius = 0.20
	cyl.height = 0.75
	cyl.radial_segments = 8
	cyl.rings = 1
	fh.mesh = cyl
	fh.material_override = _mat_fire_hydrant
	fh.position = pos + Vector3(0.0, 0.38, 0.0)
	_props_root.add_child(fh)


func _add_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _add_cornice(parent: Node3D, pos: Vector3, w: float, d: float, h: float) -> void:
	var cornice := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(w + 1.2, h, d + 1.2)
	cornice.mesh = box
	cornice.material_override = _mat_limestone
	cornice.position = pos + Vector3(0.0, h * 0.5, 0.0)
	parent.add_child(cornice)


func _add_facade_mullions(parent: Node3D, pos: Vector3, w: float, h: float, d: float, mat: Material, count_x: int, count_z: int) -> void:
	var fin_thick: float = 0.35
	var fin_depth: float = 0.40
	for i in range(1, count_x):
		var fx: float = -w * 0.5 + float(i) * (w / float(count_x))
		for sz in [-1.0, 1.0]:
			var fin := MeshInstance3D.new()
			var f_box := BoxMesh.new()
			f_box.size = Vector3(fin_thick, h, fin_depth)
			fin.mesh = f_box
			fin.material_override = mat
			fin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fin.position = pos + Vector3(fx, 0.0, (d * 0.5 + fin_depth * 0.5) * sz)
			parent.add_child(fin)
	for j in range(1, count_z):
		var fz: float = -d * 0.5 + float(j) * (d / float(count_z))
		for sx in [-1.0, 1.0]:
			var fin := MeshInstance3D.new()
			var f_box := BoxMesh.new()
			f_box.size = Vector3(fin_depth, h, fin_thick)
			fin.mesh = f_box
			fin.material_override = mat
			fin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fin.position = pos + Vector3((w * 0.5 + fin_depth * 0.5) * sx, 0.0, fz)
			parent.add_child(fin)


func _add_ground_lobby_canopy(parent: Node3D, pos: Vector3, width: float, height: float, pier_mat: Material) -> void:
	var lobby_root := Node3D.new()
	lobby_root.position = pos
	parent.add_child(lobby_root)

	for px in [-width * 0.5, width * 0.5]:
		var pier := MeshInstance3D.new()
		var p_box := BoxMesh.new()
		p_box.size = Vector3(1.4, height, 1.4)
		pier.mesh = p_box
		pier.material_override = pier_mat
		pier.position = Vector3(px, height * 0.5, 0.2)
		lobby_root.add_child(pier)

	var canopy := MeshInstance3D.new()
	var c_box := BoxMesh.new()
	c_box.size = Vector3(width * 0.72, 0.45, 3.2)
	canopy.mesh = c_box
	canopy.material_override = _mat_brass_gold
	canopy.position = Vector3(0.0, height * 0.72, 1.5)
	lobby_root.add_child(canopy)


func _add_wall_billboard(parent: Node3D, pos: Vector3, size: Vector2, mat: Material, rot_deg_y: float) -> void:
	var bb_node := Node3D.new()
	bb_node.position = pos
	bb_node.rotation_degrees.y = rot_deg_y
	parent.add_child(bb_node)

	var frame := MeshInstance3D.new()
	var f_box := BoxMesh.new()
	f_box.size = Vector3(size.x + 0.8, size.y + 0.8, 0.3)
	frame.mesh = f_box
	frame.material_override = _mat_metal_dark
	bb_node.add_child(frame)

	var screen := MeshInstance3D.new()
	var q_mesh := QuadMesh.new()
	q_mesh.size = size
	screen.mesh = q_mesh
	screen.material_override = mat
	screen.position.z = 0.16
	bb_node.add_child(screen)


func _add_spire(parent: Node3D, pos: Vector3, height: float) -> void:
	var spire := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.1
	cyl.bottom_radius = 1.3
	cyl.height = height
	cyl.radial_segments = 10
	cyl.rings = 1
	spire.mesh = cyl
	spire.material_override = _mat_spire_metal
	spire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spire.position = pos + Vector3(0.0, height * 0.5, 0.0)
	parent.add_child(spire)

	var beacon := MeshInstance3D.new()
	var b_mesh := SphereMesh.new()
	b_mesh.radius = 0.7
	b_mesh.height = 1.4
	b_mesh.radial_segments = 8
	b_mesh.rings = 4
	beacon.mesh = b_mesh
	beacon.material_override = _mat_beacon_red
	beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beacon.position = pos + Vector3(0.0, height + 0.7, 0.0)
	parent.add_child(beacon)
	_beacon_lights.append(beacon)


func _add_detailed_water_tower(parent: Node3D, pos: Vector3) -> void:
	var wt := Node3D.new()
	wt.name = "WaterTower"
	wt.position = pos
	parent.add_child(wt)

	var leg_mesh := BoxMesh.new()
	leg_mesh.size = Vector3(0.24, 3.2, 0.24)
	for lx in [-1.5, 1.5]:
		for lz in [-1.5, 1.5]:
			var leg := MeshInstance3D.new()
			leg.mesh = leg_mesh
			leg.material_override = _mat_water_tower_iron
			leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			leg.position = Vector3(lx, 1.6, lz)
			wt.add_child(leg)

	var tank := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 2.4
	cyl.bottom_radius = 2.4
	cyl.height = 4.2
	cyl.radial_segments = 12
	cyl.rings = 1
	tank.mesh = cyl
	tank.material_override = _mat_water_tower_wood
	tank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tank.position.y = 5.3
	wt.add_child(tank)

	var roof := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.05
	cone.bottom_radius = 2.55
	cone.height = 1.6
	cone.radial_segments = 12
	cone.rings = 1
	roof.mesh = cone
	roof.material_override = _mat_water_tower_wood
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	roof.position.y = 8.2
	wt.add_child(roof)


func _add_hvac_chiller_unit(parent: Node3D, pos: Vector3, size: Vector3) -> void:
	var hvac := Node3D.new()
	hvac.name = "HVAC_Chiller"
	hvac.position = pos
	parent.add_child(hvac)

	var box := MeshInstance3D.new()
	var b_mesh := BoxMesh.new()
	b_mesh.size = size
	box.mesh = b_mesh
	box.material_override = _mat_metal_steel
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	box.position.y = size.y * 0.5
	hvac.add_child(box)


func _add_antenna_communications_mast(parent: Node3D, pos: Vector3, height: float) -> void:
	var mast := Node3D.new()
	mast.position = pos
	parent.add_child(mast)

	var pole := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.06
	cyl.bottom_radius = 0.30
	cyl.height = height
	cyl.radial_segments = 8
	cyl.rings = 1
	pole.mesh = cyl
	pole.material_override = _mat_metal_steel
	pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pole.position.y = height * 0.5
	mast.add_child(pole)

	var beacon := MeshInstance3D.new()
	var b_mesh := SphereMesh.new()
	b_mesh.radius = 0.4
	b_mesh.height = 0.8
	b_mesh.radial_segments = 8
	b_mesh.rings = 4
	beacon.mesh = b_mesh
	beacon.material_override = _mat_beacon_red
	beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beacon.position = Vector3(0.0, height + 0.4, 0.0)
	mast.add_child(beacon)
	_beacon_lights.append(beacon)
