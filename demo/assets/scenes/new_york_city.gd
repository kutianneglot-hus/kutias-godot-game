@tool
extends Node3D
class_name NewYorkCity

## New York City (Manhattan) Living City Simulation
## Features:
## - Real Google Billboards (Google Pixel 9 Pro, Google Search, Google Gemini AI)
## - Times Square Mega-Jumbotrons (NASDAQ, Coca-Cola, Broadway, Nike)
## - Architectural Realism: Grand Lobbies, Facade Mullions, Setback Cornices, Detailed Rooftops
## - Authentic NYC Rooftops: Cedar Water Towers with Iron Hoops, HVAC Chillers with Fans, Elevator Penthouses
## - Detailed Brownstones: Front Stoops, 3D Fire Escapes, Storefront Bodegas & Awnings
## - Realistic Vehicles: NYC Yellow Cabs with Rims & Roof Signs, MTA City Buses with LED Matrix, Sedans
## - Street Life: LinkNYC Digital Kiosks, Green NYC Street Signs, Subway Entrances, Hydrants, Steam Vents
## - Dynamic Traffic AI, 4-Phase Traffic Lights, Animated Pedestrians, Day/Night Sky3D Lighting

@export var city_grid_x: int = 5
@export var city_grid_z: int = 5
@export var block_width: float = 72.0
@export var block_depth: float = 52.0
@export var avenue_width: float = 26.0
@export var street_width: float = 20.0
@export var sidewalk_width: float = 3.8

# Core Materials
var _mat_asphalt: ShaderMaterial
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
var _mat_lobby_interior: StandardMaterial3D

# Vehicle Materials
var _mat_taxi_yellow: StandardMaterial3D
var _mat_taxi_black: StandardMaterial3D
var _mat_taxi_glass: StandardMaterial3D
var _mat_taxi_light: StandardMaterial3D
var _mat_taxi_red: StandardMaterial3D
var _mat_wheel_rubber: StandardMaterial3D
var _mat_wheel_rim: StandardMaterial3D
var _mat_bus_blue: StandardMaterial3D
var _mat_bus_white: StandardMaterial3D
var _mat_car_silver: StandardMaterial3D
var _mat_car_burgundy: StandardMaterial3D
var _mat_car_navy: StandardMaterial3D

# Rooftop & Park Materials
var _mat_water_tower_wood: StandardMaterial3D
var _mat_water_tower_iron: StandardMaterial3D
var _mat_spire_metal: StandardMaterial3D
var _mat_beacon_red: StandardMaterial3D
var _mat_park_grass: StandardMaterial3D
var _mat_park_path: StandardMaterial3D
var _mat_park_wall: StandardMaterial3D
var _mat_tree_trunk: StandardMaterial3D
var _mat_tree_leaves: StandardMaterial3D

# Street Props Materials
var _mat_street_lamp: StandardMaterial3D
var _mat_subway_green: StandardMaterial3D
var _mat_subway_globe: StandardMaterial3D
var _mat_steam_pipe: StandardMaterial3D
var _mat_fire_hydrant: StandardMaterial3D
var _mat_kiosk_body: StandardMaterial3D

# Traffic Light Materials
var _mat_tl_red_on: StandardMaterial3D
var _mat_tl_yellow_on: StandardMaterial3D
var _mat_tl_green_on: StandardMaterial3D
var _mat_tl_off: StandardMaterial3D

# Billboard Shader & Materials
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
var _mat_bus_dest: ShaderMaterial
var _mat_bedrock: StandardMaterial3D
var _shared_awning_mats: Array[StandardMaterial3D] = []
var _shared_ped_coat_mats: Array[StandardMaterial3D] = []
var _shared_ped_head_mat: StandardMaterial3D
var _shared_ped_pants_mat: StandardMaterial3D
var _shared_tire_mesh: CylinderMesh
var _shared_rim_mesh: CylinderMesh
var _shared_tire_bus_mesh: CylinderMesh
var _shared_rim_bus_mesh: CylinderMesh
var _shared_lens_mesh: SphereMesh
var _shared_ped_torso_mesh: BoxMesh
var _shared_ped_head_mesh: SphereMesh
var _shared_ped_leg_mesh: BoxMesh
var _shared_steam_mesh: SphereMesh

# Scene Tree Roots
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
var _colliders_root: StaticBody3D

# Dynamic Simulation State
var _beacon_lights: Array[MeshInstance3D] = []
var _street_lights: Array[OmniLight3D] = []
var _traffic_light_nodes: Array[Dictionary] = []
var _tl_batch_ns_red: MeshInstance3D = null
var _tl_batch_ns_yel: MeshInstance3D = null
var _tl_batch_ns_grn: MeshInstance3D = null
var _tl_batch_ew_red: MeshInstance3D = null
var _tl_batch_ew_yel: MeshInstance3D = null
var _tl_batch_ew_grn: MeshInstance3D = null
var _moving_vehicles: Array[Dictionary] = []
var _pedestrians: Array[Dictionary] = []
var _steam_puffs: Array[Dictionary] = []

var _traffic_cycle_timer: float = 0.0
var _beacon_timer: float = 0.0
var _sky3d_node: Node = null
var _last_beacon_active: int = -1
var _last_night_state: int = -1

# Traffic light state: 0 = NS Green, 1 = NS Yellow, 2 = EW Green, 3 = EW Yellow
var _traffic_state: int = 0


func _ready() -> void:
	_init_materials()
	_build_city()
	_find_sky3d()


func _physics_process(delta: float) -> void:
	_update_traffic_lights(delta)
	_update_vehicles(delta)
	_update_pedestrians(delta)
	_update_steam(delta)


func _process(delta: float) -> void:
	# 1. Aviation Warning Beacons (blink via single shared material emission toggle)
	_beacon_timer += delta * 2.5
	var beacon_active: int = 1 if fmod(_beacon_timer, 2.0) < 1.0 else 0
	if beacon_active != _last_beacon_active:
		_last_beacon_active = beacon_active
		if _mat_beacon_red:
			_mat_beacon_red.emission_energy_multiplier = 12.0 if beacon_active == 1 else 0.0

	# 2. Day/Night Streetlight Adjustments (only update when day/night state changes)
	if not is_instance_valid(_sky3d_node):
		_find_sky3d()

	if is_instance_valid(_sky3d_node):
		var time_val: float = _sky3d_node.get("current_time") if "current_time" in _sky3d_node else 12.0
		var night_state: int = 1 if (time_val < 6.2 or time_val > 18.8) else 0
		if night_state != _last_night_state:
			_last_night_state = night_state
			var night_factor: float = 1.0 if night_state == 1 else 0.05
			for light in _street_lights:
				if is_instance_valid(light):
					light.light_energy = 3.0 * night_factor


func _find_sky3d() -> void:
	_sky3d_node = get_node_or_null("../Sky3D")
	if _sky3d_node == null:
		var parent = get_parent()
		if parent:
			_sky3d_node = parent.get_node_or_null("Sky3D")


# ---------------------------------------------------------------------------
# Texture & Material Initialization
# ---------------------------------------------------------------------------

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
	var sm: ShaderMaterial = ShaderMaterial.new()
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
	# Shaders
	var road_shader: Shader = load("res://demo/assets/shaders/road.gdshader")
	var facade_shader: Shader = load("res://demo/assets/shaders/skyscraper_facade.gdshader")
	_shader_billboard = load("res://demo/assets/shaders/real_billboard.gdshader")

	# Road Asphalt
	_mat_asphalt = ShaderMaterial.new()
	_mat_asphalt.shader = road_shader
	_mat_asphalt.set_shader_parameter("asphalt_color", Color(0.10, 0.10, 0.12))
	_mat_asphalt.set_shader_parameter("uv_length", 26.0)
	_mat_asphalt.set_shader_parameter("wetness", 0.50)

	# Sidewalk & Curbs
	_mat_sidewalk = StandardMaterial3D.new()
	_mat_sidewalk.albedo_color = Color(0.68, 0.69, 0.70)
	_mat_sidewalk.roughness = 0.85

	_mat_curb = StandardMaterial3D.new()
	_mat_curb.albedo_color = Color(0.45, 0.46, 0.48)
	_mat_curb.roughness = 0.90

	# Skyscraper Facade Materials
	_mat_window_office = ShaderMaterial.new()
	_mat_window_office.shader = facade_shader
	_mat_window_office.set_shader_parameter("wall_color", Color(0.14, 0.15, 0.18))
	_mat_window_office.set_shader_parameter("window_lit_color", Color(1.0, 0.88, 0.58))
	_mat_window_office.set_shader_parameter("window_cool_color", Color(0.72, 0.88, 1.0))
	_mat_window_office.set_shader_parameter("window_scale_x", 3.0)
	_mat_window_office.set_shader_parameter("window_scale_y", 6.0)
	_mat_window_office.set_shader_parameter("night_emission_boost", 3.0)

	_mat_window_residential = ShaderMaterial.new()
	_mat_window_residential.shader = facade_shader
	_mat_window_residential.set_shader_parameter("wall_color", Color(0.25, 0.20, 0.18))
	_mat_window_residential.set_shader_parameter("window_lit_color", Color(1.0, 0.82, 0.48))
	_mat_window_residential.set_shader_parameter("window_cool_color", Color(0.9, 0.9, 0.9))
	_mat_window_residential.set_shader_parameter("window_scale_x", 2.2)
	_mat_window_residential.set_shader_parameter("window_scale_y", 4.0)
	_mat_window_residential.set_shader_parameter("night_emission_boost", 2.4)

	# Tower Glass
	_mat_glass_tower = StandardMaterial3D.new()
	_mat_glass_tower.albedo_color = Color(0.10, 0.22, 0.36, 0.92)
	_mat_glass_tower.metallic = 0.95
	_mat_glass_tower.roughness = 0.05
	_mat_glass_tower.emission_enabled = true
	_mat_glass_tower.emission = Color(0.12, 0.32, 0.50)
	_mat_glass_tower.emission_energy_multiplier = 0.45

	_mat_glass_gold = StandardMaterial3D.new()
	_mat_glass_gold.albedo_color = Color(0.35, 0.27, 0.12, 0.92)
	_mat_glass_gold.metallic = 0.95
	_mat_glass_gold.roughness = 0.07
	_mat_glass_gold.emission_enabled = true
	_mat_glass_gold.emission = Color(0.45, 0.32, 0.10)
	_mat_glass_gold.emission_energy_multiplier = 0.40

	# Architectural Masonry & Metals
	_mat_brick_brownstone = StandardMaterial3D.new()
	_mat_brick_brownstone.albedo_color = Color(0.46, 0.22, 0.17)
	_mat_brick_brownstone.roughness = 0.92

	_mat_limestone = StandardMaterial3D.new()
	_mat_limestone.albedo_color = Color(0.76, 0.74, 0.70)
	_mat_limestone.roughness = 0.65

	_mat_granite_dark = StandardMaterial3D.new()
	_mat_granite_dark.albedo_color = Color(0.12, 0.13, 0.15)
	_mat_granite_dark.metallic = 0.3
	_mat_granite_dark.roughness = 0.25

	_mat_metal_dark = StandardMaterial3D.new()
	_mat_metal_dark.albedo_color = Color(0.12, 0.12, 0.14)
	_mat_metal_dark.metallic = 0.85
	_mat_metal_dark.roughness = 0.35

	_mat_metal_steel = StandardMaterial3D.new()
	_mat_metal_steel.albedo_color = Color(0.55, 0.58, 0.62)
	_mat_metal_steel.metallic = 0.90
	_mat_metal_steel.roughness = 0.28

	_mat_brass_gold = StandardMaterial3D.new()
	_mat_brass_gold.albedo_color = Color(0.85, 0.70, 0.28)
	_mat_brass_gold.metallic = 0.92
	_mat_brass_gold.roughness = 0.20

	_mat_lobby_interior = StandardMaterial3D.new()
	_mat_lobby_interior.albedo_color = Color(0.95, 0.88, 0.75)
	_mat_lobby_interior.emission_enabled = true
	_mat_lobby_interior.emission = Color(1.0, 0.86, 0.65)
	_mat_lobby_interior.emission_energy_multiplier = 2.2

	# Vehicles
	_mat_taxi_yellow = StandardMaterial3D.new()
	_mat_taxi_yellow.albedo_color = Color(0.98, 0.75, 0.05)
	_mat_taxi_yellow.metallic = 0.35
	_mat_taxi_yellow.roughness = 0.20

	_mat_taxi_black = StandardMaterial3D.new()
	_mat_taxi_black.albedo_color = Color(0.08, 0.08, 0.09)
	_mat_taxi_black.roughness = 0.6

	_mat_taxi_glass = StandardMaterial3D.new()
	_mat_taxi_glass.albedo_color = Color(0.05, 0.07, 0.10)
	_mat_taxi_glass.metallic = 0.90
	_mat_taxi_glass.roughness = 0.08

	_mat_taxi_light = StandardMaterial3D.new()
	_mat_taxi_light.albedo_color = Color(1.0, 0.96, 0.85)
	_mat_taxi_light.emission_enabled = true
	_mat_taxi_light.emission = Color(1.0, 0.96, 0.85)
	_mat_taxi_light.emission_energy_multiplier = 5.0

	_mat_taxi_red = StandardMaterial3D.new()
	_mat_taxi_red.albedo_color = Color(0.98, 0.05, 0.05)
	_mat_taxi_red.emission_enabled = true
	_mat_taxi_red.emission = Color(0.98, 0.05, 0.05)
	_mat_taxi_red.emission_energy_multiplier = 5.0

	_mat_wheel_rubber = StandardMaterial3D.new()
	_mat_wheel_rubber.albedo_color = Color(0.12, 0.12, 0.13)
	_mat_wheel_rubber.roughness = 0.90

	_mat_wheel_rim = StandardMaterial3D.new()
	_mat_wheel_rim.albedo_color = Color(0.82, 0.84, 0.88)
	_mat_wheel_rim.metallic = 0.92
	_mat_wheel_rim.roughness = 0.18

	_mat_bus_blue = StandardMaterial3D.new()
	_mat_bus_blue.albedo_color = Color(0.06, 0.32, 0.72)
	_mat_bus_blue.roughness = 0.3

	_mat_bus_white = StandardMaterial3D.new()
	_mat_bus_white.albedo_color = Color(0.94, 0.94, 0.96)
	_mat_bus_white.roughness = 0.3

	_mat_car_silver = StandardMaterial3D.new()
	_mat_car_silver.albedo_color = Color(0.75, 0.76, 0.78)
	_mat_car_silver.metallic = 0.88
	_mat_car_silver.roughness = 0.18

	_mat_car_burgundy = StandardMaterial3D.new()
	_mat_car_burgundy.albedo_color = Color(0.40, 0.08, 0.12)
	_mat_car_burgundy.metallic = 0.82
	_mat_car_burgundy.roughness = 0.22

	_mat_car_navy = StandardMaterial3D.new()
	_mat_car_navy.albedo_color = Color(0.08, 0.16, 0.30)
	_mat_car_navy.metallic = 0.85
	_mat_car_navy.roughness = 0.20

	# Rooftops & Park
	_mat_water_tower_wood = StandardMaterial3D.new()
	_mat_water_tower_wood.albedo_color = Color(0.36, 0.26, 0.18)
	_mat_water_tower_wood.roughness = 0.88

	_mat_water_tower_iron = StandardMaterial3D.new()
	_mat_water_tower_iron.albedo_color = Color(0.10, 0.10, 0.11)
	_mat_water_tower_iron.metallic = 0.85
	_mat_water_tower_iron.roughness = 0.40

	_mat_spire_metal = StandardMaterial3D.new()
	_mat_spire_metal.albedo_color = Color(0.88, 0.90, 0.92)
	_mat_spire_metal.metallic = 0.96
	_mat_spire_metal.roughness = 0.12

	_mat_beacon_red = StandardMaterial3D.new()
	_mat_beacon_red.albedo_color = Color(1.0, 0.1, 0.1)
	_mat_beacon_red.emission_enabled = true
	_mat_beacon_red.emission = Color(1.0, 0.1, 0.1)
	_mat_beacon_red.emission_energy_multiplier = 12.0

	_mat_park_grass = StandardMaterial3D.new()
	_mat_park_grass.albedo_color = Color(0.24, 0.46, 0.22)
	_mat_park_grass.roughness = 0.88

	_mat_park_path = StandardMaterial3D.new()
	_mat_park_path.albedo_color = Color(0.74, 0.70, 0.62)
	_mat_park_path.roughness = 0.92

	_mat_park_wall = StandardMaterial3D.new()
	_mat_park_wall.albedo_color = Color(0.55, 0.52, 0.48)
	_mat_park_wall.roughness = 0.80

	_mat_tree_trunk = StandardMaterial3D.new()
	_mat_tree_trunk.albedo_color = Color(0.26, 0.17, 0.11)
	_mat_tree_trunk.roughness = 0.90

	_mat_tree_leaves = StandardMaterial3D.new()
	_mat_tree_leaves.albedo_color = Color(0.18, 0.46, 0.16)
	_mat_tree_leaves.roughness = 0.75

	# Street Props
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

	# Traffic Lights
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

	# REAL GOOGLE & TIMES SQUARE BILLBOARDS
	var tex_pixel: Texture2D = _load_tex("demo/assets/textures/billboards/billboard_google_pixel.png")
	var tex_search: Texture2D = _load_tex("demo/assets/textures/billboards/billboard_google_search.png")
	var tex_gemini: Texture2D = _load_tex("demo/assets/textures/billboards/billboard_google_gemini_vert.png")
	var tex_coke: Texture2D = _load_tex("demo/assets/textures/billboards/billboard_coca_cola.png")
	var tex_coke_v: Texture2D = _load_tex("demo/assets/textures/billboards/billboard_coca_cola_vert.png")
	var tex_nasdaq: Texture2D = _load_tex("demo/assets/textures/billboards/billboard_nasdaq.png")
	var tex_broadway: Texture2D = _load_tex("demo/assets/textures/billboards/billboard_broadway.png")
	var tex_nike: Texture2D = _load_tex("demo/assets/textures/billboards/billboard_nike.png")
	var tex_kiosk: Texture2D = _load_tex("demo/assets/textures/billboards/kiosk_google_maps.png")
	var tex_signs: Texture2D = _load_tex("demo/assets/textures/billboards/street_signs.png")
	var tex_bus_dest: Texture2D = _load_tex("demo/assets/textures/billboards/bus_dest_sign.png")

	_mat_bb_google_pixel = _make_billboard_mat(tex_pixel, 3.8, 0.12)
	_mat_bb_google_search = _make_billboard_mat(tex_search, 3.6, 0.10)
	_mat_bb_google_gemini_vert = _make_billboard_mat(tex_gemini, 4.2, 0.08)
	_mat_bb_coca_cola = _make_billboard_mat(tex_coke, 3.8, 0.10)
	_mat_bb_coca_cola_vert = _make_billboard_mat(tex_coke_v, 4.0, 0.08)
	_mat_bb_nasdaq = _make_billboard_mat(tex_nasdaq, 4.2, 0.14)
	_mat_bb_broadway = _make_billboard_mat(tex_broadway, 3.8, 0.10)
	_mat_bb_nike = _make_billboard_mat(tex_nike, 3.5, 0.10)
	_mat_kiosk_screen = _make_billboard_mat(tex_kiosk, 3.2, 0.05)
	_mat_bus_dest = _make_billboard_mat(tex_bus_dest, 5.0, 0.18)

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

	# Low-poly shared primitive meshes (prevents hundreds of duplicate GPU buffers & huge triangle counts)
	_shared_tire_mesh = CylinderMesh.new()
	_shared_tire_mesh.top_radius = 0.38
	_shared_tire_mesh.bottom_radius = 0.38
	_shared_tire_mesh.height = 0.30
	_shared_tire_mesh.radial_segments = 12
	_shared_tire_mesh.rings = 1

	_shared_rim_mesh = CylinderMesh.new()
	_shared_rim_mesh.top_radius = 0.25
	_shared_rim_mesh.bottom_radius = 0.25
	_shared_rim_mesh.height = 0.32
	_shared_rim_mesh.radial_segments = 10
	_shared_rim_mesh.rings = 1

	_shared_tire_bus_mesh = CylinderMesh.new()
	_shared_tire_bus_mesh.top_radius = 0.50
	_shared_tire_bus_mesh.bottom_radius = 0.50
	_shared_tire_bus_mesh.height = 0.32
	_shared_tire_bus_mesh.radial_segments = 12
	_shared_tire_bus_mesh.rings = 1

	_shared_rim_bus_mesh = CylinderMesh.new()
	_shared_rim_bus_mesh.top_radius = 0.32
	_shared_rim_bus_mesh.bottom_radius = 0.32
	_shared_rim_bus_mesh.height = 0.34
	_shared_rim_bus_mesh.radial_segments = 10
	_shared_rim_bus_mesh.rings = 1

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
		child.queue_free()

	_beacon_lights.clear()
	_street_lights.clear()
	_traffic_light_nodes.clear()
	_moving_vehicles.clear()
	_pedestrians.clear()
	_steam_puffs.clear()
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

	_colliders_root = StaticBody3D.new()
	_colliders_root.name = "CityBuildingColliders"
	add_child(_colliders_root)

	var total_step_x: float = block_width + avenue_width
	var total_step_z: float = block_depth + street_width
	var center_offset_x: float = (float(city_grid_x) * total_step_x) * 0.5
	var center_offset_z: float = (float(city_grid_z) * total_step_z) * 0.5

	# 1. Base Bedrock Ground
	_build_ground(total_step_x * city_grid_x + 500.0, total_step_z * city_grid_z + 500.0)

	# 2. Iterate Blocks
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 20261112

	for gx in range(city_grid_x):
		for gz in range(city_grid_z):
			var block_pos: Vector3 = Vector3(
				float(gx) * total_step_x - center_offset_x + block_width * 0.5,
				0.0,
				float(gz) * total_step_z - center_offset_z + block_depth * 0.5
			)

			if gx == 2 and gz == 2:
				_build_central_park(block_pos, block_width, block_depth)
				_build_block_sidewalk(block_pos, block_width, block_depth)
				continue

			var is_times_square: bool = (gx == 2 and gz == 1)
			_build_block_sidewalk(block_pos, block_width, block_depth)
			_build_block_buildings(block_pos, block_width, block_depth, rng, is_times_square, gx, gz)

	# 3. Streets Grid
	_build_streets_grid(total_step_x, total_step_z, center_offset_x, center_offset_z)

	# 4. Traffic Lights at Intersections
	_build_traffic_lights(total_step_x, total_step_z, center_offset_x, center_offset_z)

	# 5. Populate City Life: Traffic, Pedestrians, LinkNYC Kiosks, Signs, Props, Steam
	_populate_city_life(total_step_x, total_step_z, center_offset_x, center_offset_z, rng)

	# 6. Merge static city meshes per material to collapse ~3500 draw calls down to ~25!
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


func _bake_static_city_meshes() -> void:
	# Bake skyscrapers (with shadows only on structural masonry/glass), streets, park, props, parked cars & light posts
	_bake_subtree_by_material(_skyscrapers_root, "BakedSkyscrapers", true)
	_bake_subtree_by_material(_streets_root, "BakedStreets", false)
	_bake_subtree_by_material(_park_root, "BakedPark", false)
	_bake_subtree_by_material(_props_root, "BakedProps", false)
	_bake_subtree_by_material(_static_cars_root, "BakedParkedCars", false)
	_bake_subtree_meshes_only(_lights_root, "BakedStreetLightPosts", false)
	_bake_traffic_light_system()


func _collect_meshes_for_batch(node: Node, rel_xform: Transform3D, batches: Dictionary, keep_lights: bool) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var mat: Material = mi.material_override
			if mat == null:
				mat = mi.mesh.surface_get_material(0)
			var shadows: bool = (mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			var key: String = "%d_%d" % [mat.get_instance_id() if mat != null else 0, 1 if shadows else 0]
			if not batches.has(key):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				batches[key] = {"mat": mat, "shadows": shadows, "st": st}
			batches[key]["st"].append_from(mi.mesh, 0, rel_xform * mi.transform)
		mi.queue_free()
		return

	if keep_lights and node is Light3D:
		return

	var next_xform: Transform3D = rel_xform
	if node is Node3D and node != _skyscrapers_root and node != _streets_root and node != _park_root and node != _props_root and node != _static_cars_root and node != _lights_root:
		next_xform = rel_xform * (node as Node3D).transform

	for ch in node.get_children():
		_collect_meshes_for_batch(ch, next_xform, batches, keep_lights)


func _bake_subtree_by_material(root_node: Node3D, batch_prefix: String, allow_shadows: bool) -> void:
	if not is_instance_valid(root_node):
		return
	var batches: Dictionary = {}
	for ch in root_node.get_children():
		_collect_meshes_for_batch(ch, Transform3D.IDENTITY, batches, false)

	# Clean remaining empty helper Node3Ds (keep StaticBody3D colliders!)
	for ch in root_node.get_children():
		if not (ch is StaticBody3D):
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
			if allow_shadows and bool(info["shadows"]):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			else:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_node.add_child(mi)


func _bake_subtree_meshes_only(root_node: Node3D, batch_prefix: String, allow_shadows: bool) -> void:
	if not is_instance_valid(root_node):
		return
	var batches: Dictionary = {}
	for ch in root_node.get_children():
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

	for tl_node in _traffic_lights_root.get_children():
		if not (tl_node is Node3D): continue
		var base_xform: Transform3D = (tl_node as Node3D).transform
		for ch in tl_node.get_children():
			if ch is MeshInstance3D:
				var mi := ch as MeshInstance3D
				if mi.mesh:
					if mi.name in lens_sts:
						(lens_sts[mi.name] as SurfaceTool).append_from(mi.mesh, 0, base_xform * mi.transform)
					else:
						st_poles.append_from(mi.mesh, 0, base_xform * mi.transform)
		tl_node.queue_free()

	var poles_mi := MeshInstance3D.new()
	poles_mi.name = "BakedTrafficPoles"
	poles_mi.mesh = st_poles.commit()
	poles_mi.material_override = _mat_taxi_yellow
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


func _build_ground(width: float, depth: float) -> void:
	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	floor_mesh.name = "CityBedrock"
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(width, depth)
	floor_mesh.mesh = plane
	floor_mesh.material_override = _mat_bedrock
	floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floor_mesh.position.y = -0.05
	_streets_root.add_child(floor_mesh)

	var sb: StaticBody3D = StaticBody3D.new()
	sb.name = "BedrockCollision"
	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(width, 1.0, depth)
	col.shape = box
	col.position.y = -0.5
	sb.add_child(col)
	_streets_root.add_child(sb)


func _build_block_sidewalk(center: Vector3, w: float, d: float) -> void:
	# Sidewalk Slab
	var sw: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(w, 0.3, d)
	sw.mesh = box
	sw.material_override = _mat_sidewalk
	sw.position = center + Vector3(0.0, 0.15, 0.0)
	_streets_root.add_child(sw)

	var sb: StaticBody3D = StaticBody3D.new()
	sb.name = "SidewalkCollision"
	var col: CollisionShape3D = CollisionShape3D.new()
	var cbox: BoxShape3D = BoxShape3D.new()
	cbox.size = Vector3(w, 0.3, d)
	col.shape = cbox
	col.position = center + Vector3(0.0, 0.15, 0.0)
	sb.add_child(col)
	_streets_root.add_child(sb)

	# Granite Curb perimeter borders
	var curb_h: float = 0.32
	var curb_w: float = 0.25
	# North & South Curbs
	for sign_z in [-1.0, 1.0]:
		var curb_ns: MeshInstance3D = MeshInstance3D.new()
		var b_ns: BoxMesh = BoxMesh.new()
		b_ns.size = Vector3(w, curb_h, curb_w)
		curb_ns.mesh = b_ns
		curb_ns.material_override = _mat_curb
		curb_ns.position = center + Vector3(0.0, curb_h * 0.5, (d * 0.5 - curb_w * 0.5) * sign_z)
		_streets_root.add_child(curb_ns)

	# East & West Curbs
	for sign_x in [-1.0, 1.0]:
		var curb_ew: MeshInstance3D = MeshInstance3D.new()
		var b_ew: BoxMesh = BoxMesh.new()
		b_ew.size = Vector3(curb_w, curb_h, d)
		curb_ew.mesh = b_ew
		curb_ew.material_override = _mat_curb
		curb_ew.position = center + Vector3((w * 0.5 - curb_w * 0.5) * sign_x, curb_h * 0.5, 0.0)
		_streets_root.add_child(curb_ew)


func _build_block_buildings(center: Vector3, w: float, d: float, rng: RandomNumberGenerator, is_times_square: bool, gx: int, gz: int) -> void:
	if is_times_square:
		_build_times_square_tower(center, w * 0.90, d * 0.88, rng)
		return

	if gx == 1 and gz == 1:
		_build_empire_state_tower(center, w * 0.88, d * 0.88, rng)
		return
	elif gx == 3 and gz == 3:
		_build_chrysler_tower(center, w * 0.86, d * 0.86, rng)
		return
	elif gx == 1 and gz == 3:
		# Modern Blue Glass Tower with massive vertical Google Gemini AI ribbon
		_build_glass_tower(center, w * 0.86, d * 0.86, rng, _mat_glass_tower, _mat_bb_google_gemini_vert)
		return
	elif gx == 3 and gz == 1:
		# Golden High-Rise Tower with Google Pixel showcase
		_build_glass_tower(center, w * 0.86, d * 0.86, rng, _mat_glass_gold, _mat_bb_google_pixel)
		return

	var lot_type: int = rng.randi_range(0, 2)
	if lot_type == 0:
		_build_international_tower(center, w * 0.85, d * 0.85, rng)
	elif lot_type == 1:
		var half_w: float = w * 0.44
		var offset: float = w * 0.24
		_build_international_tower(center + Vector3(-offset, 0.0, 0.0), half_w, d * 0.82, rng)
		_build_brownstone(center + Vector3(offset, 0.0, 0.0), half_w, d * 0.82, rng)
	else:
		var qw: float = w * 0.45
		var qd: float = d * 0.45
		_build_brownstone(center + Vector3(-qw*0.5, 0.0, -qd*0.5), qw * 0.92, qd * 0.92, rng)
		_build_brownstone(center + Vector3(qw*0.5, 0.0, -qd*0.5), qw * 0.92, qd * 0.92, rng)
		_build_brownstone(center + Vector3(-qw*0.5, 0.0, qd*0.5), qw * 0.92, qd * 0.92, rng)
		_build_brownstone(center + Vector3(qw*0.5, 0.0, qd*0.5), qw * 0.92, qd * 0.92, rng)


# ---------------------------------------------------------------------------
# Detailed Skyscraper Architectures
# ---------------------------------------------------------------------------

func _build_empire_state_tower(pos: Vector3, w: float, d: float, rng: RandomNumberGenerator) -> void:
	var tower: Node3D = Node3D.new()
	tower.name = "EmpireStateTower"
	tower.position = pos
	_skyscrapers_root.add_child(tower)

	var cur_y: float = 0.0

	# 1. Grand Limestone & Granite Base Podium
	var base_h: float = 55.0
	_add_box(tower, Vector3(0.0, cur_y + base_h * 0.5, 0.0), Vector3(w, base_h, d), _mat_limestone)
	_add_building_collider(pos + Vector3(0.0, 140.0, 0.0), Vector3(w, 280.0, d))
	_add_ground_lobby(tower, Vector3(0.0, 0.0, d * 0.5), w * 0.5, 7.5, "350 FIFTH AVENUE", _mat_granite_dark)
	_add_ground_lobby(tower, Vector3(0.0, 0.0, -d * 0.5), w * 0.5, 7.5, "EMPIRE TOWER PORTAL", _mat_granite_dark)
	
	# Street-Level Google Billboard on Podium
	_add_wall_billboard(tower, Vector3(0.0, 22.0, d * 0.5 + 0.35), Vector2(w * 0.65, 12.0), _mat_bb_google_pixel, 0.0)

	_add_cornice(tower, Vector3(0.0, cur_y + base_h, 0.0), w, d, 1.2)
	_add_facade_mullions(tower, Vector3(0.0, cur_y + base_h * 0.5, 0.0), w, base_h, d, _mat_limestone, 8, 6)
	cur_y += base_h

	# 2. Main Tower Shaft 1
	var w1: float = w * 0.80
	var d1: float = d * 0.80
	var h1: float = 65.0
	_add_box(tower, Vector3(0.0, cur_y + h1 * 0.5, 0.0), Vector3(w1, h1, d1), _mat_window_office)
	_add_cornice(tower, Vector3(0.0, cur_y + h1, 0.0), w1, d1, 1.0)
	_add_facade_mullions(tower, Vector3(0.0, cur_y + h1 * 0.5, 0.0), w1, h1, d1, _mat_limestone, 6, 5)
	cur_y += h1

	# 3. Tower Shaft 2
	var w2: float = w1 * 0.78
	var d2: float = d1 * 0.78
	var h2: float = 75.0
	_add_box(tower, Vector3(0.0, cur_y + h2 * 0.5, 0.0), Vector3(w2, h2, d2), _mat_window_office)
	_add_cornice(tower, Vector3(0.0, cur_y + h2, 0.0), w2, d2, 1.0)
	_add_facade_mullions(tower, Vector3(0.0, cur_y + h2 * 0.5, 0.0), w2, h2, d2, _mat_limestone, 5, 4)
	cur_y += h2

	# 4. Tower Shaft 3
	var w3: float = w2 * 0.75
	var d3: float = d2 * 0.75
	var h3: float = 80.0
	_add_box(tower, Vector3(0.0, cur_y + h3 * 0.5, 0.0), Vector3(w3, h3, d3), _mat_window_office)
	_add_cornice(tower, Vector3(0.0, cur_y + h3, 0.0), w3, d3, 1.0)
	cur_y += h3

	# 5. Art Deco Observation Deck & Stepped Crown
	for step in range(5):
		var factor: float = 1.0 - float(step) * 0.18
		var step_h: float = 6.0
		_add_box(tower, Vector3(0.0, cur_y + step_h * 0.5, 0.0), Vector3(w3 * factor, step_h, d3 * factor), _mat_limestone)
		_add_cornice(tower, Vector3(0.0, cur_y + step_h, 0.0), w3 * factor, d3 * factor, 0.6)
		cur_y += step_h

	# 6. Mooring Mast & Aviation Spire
	_add_spire(tower, Vector3(0.0, cur_y, 0.0), 52.0)


func _build_chrysler_tower(pos: Vector3, w: float, d: float, rng: RandomNumberGenerator) -> void:
	var tower: Node3D = Node3D.new()
	tower.name = "ChryslerTower"
	tower.position = pos
	_skyscrapers_root.add_child(tower)

	var cur_y: float = 0.0

	# 1. Base Podium with Deco Entrance
	var base_h: float = 45.0
	_add_box(tower, Vector3(0.0, cur_y + base_h * 0.5, 0.0), Vector3(w, base_h, d), _mat_limestone)
	_add_building_collider(pos + Vector3(0.0, 110.0, 0.0), Vector3(w, 220.0, d))
	_add_ground_lobby(tower, Vector3(0.0, 0.0, d * 0.5), w * 0.45, 6.8, "405 LEXINGTON AVENUE", _mat_granite_dark)
	
	# Street-Level Google Search Billboard on Side Podium
	_add_wall_billboard(tower, Vector3(w * 0.5 + 0.35, 18.0, 0.0), Vector2(d * 0.70, 10.0), _mat_bb_google_search, 90.0)

	_add_cornice(tower, Vector3(0.0, cur_y + base_h, 0.0), w, d, 1.2)
	_add_facade_mullions(tower, Vector3(0.0, cur_y + base_h * 0.5, 0.0), w, base_h, d, _mat_limestone, 7, 5)
	cur_y += base_h

	# 2. Lower Shaft
	var w1: float = w * 0.82
	var d1: float = d * 0.82
	var h1: float = 80.0
	_add_box(tower, Vector3(0.0, cur_y + h1 * 0.5, 0.0), Vector3(w1, h1, d1), _mat_window_office)
	_add_cornice(tower, Vector3(0.0, cur_y + h1, 0.0), w1, d1, 1.0)
	_add_facade_mullions(tower, Vector3(0.0, cur_y + h1 * 0.5, 0.0), w1, h1, d1, _mat_limestone, 6, 4)
	cur_y += h1

	# 3. Upper Shaft
	var w2: float = w1 * 0.75
	var d2: float = d1 * 0.75
	var h2: float = 85.0
	_add_box(tower, Vector3(0.0, cur_y + h2 * 0.5, 0.0), Vector3(w2, h2, d2), _mat_window_office)
	_add_cornice(tower, Vector3(0.0, cur_y + h2, 0.0), w2, d2, 1.0)
	cur_y += h2

	# 4. Sunburst Arched Steel Crown
	for step in range(6):
		var factor: float = 1.0 - float(step) * 0.16
		var step_h: float = 5.2
		_add_box(tower, Vector3(0.0, cur_y + step_h * 0.5, 0.0), Vector3(w2 * factor, step_h, d2 * factor), _mat_spire_metal)
		_add_cornice(tower, Vector3(0.0, cur_y + step_h, 0.0), w2 * factor, d2 * factor, 0.5)
		cur_y += step_h

	# 5. Stainless Steel Needle Spire
	_add_spire(tower, Vector3(0.0, cur_y, 0.0), 45.0)


func _build_glass_tower(pos: Vector3, w: float, d: float, rng: RandomNumberGenerator, glass_mat: Material, feature_bb_mat: Material) -> void:
	var tower: Node3D = Node3D.new()
	tower.name = "GlassModernTower"
	tower.position = pos
	_skyscrapers_root.add_child(tower)

	var total_h: float = rng.randf_range(190.0, 260.0)

	# 1. Base Lobby with Glass Wall & Stainless Steel Columns
	_add_ground_lobby(tower, Vector3(0.0, 0.0, d * 0.5), w * 0.6, 7.0, "METROPOLITAN TOWER", _mat_granite_dark)

	# 2. Main Glass Tower Envelope
	_add_box(tower, Vector3(0.0, total_h * 0.5, 0.0), Vector3(w, total_h, d), glass_mat)
	_add_box(tower, Vector3(0.0, total_h * 0.5, 0.0), Vector3(w * 0.94, total_h * 0.99, d * 0.94), _mat_window_office)
	_add_building_collider(pos + Vector3(0.0, total_h * 0.5, 0.0), Vector3(w, total_h, d))

	# 3. Vertical Metal Fins / Mullions along glass facade
	_add_facade_mullions(tower, Vector3(0.0, total_h * 0.5, 0.0), w, total_h, d, _mat_metal_steel, 6, 5)

	# 4. Feature Billboard (e.g. Google Gemini Vertical Ribbon or Google Pixel display)
	if feature_bb_mat == _mat_bb_google_gemini_vert:
		# Massive Vertical Skyscraper Banner (height 60m)
		_add_wall_billboard(tower, Vector3(0.0, total_h * 0.45, d * 0.5 + 0.4), Vector2(18.0, 52.0), feature_bb_mat, 0.0)
	elif feature_bb_mat != null:
		# Large Horizontal Screen
		_add_wall_billboard(tower, Vector3(0.0, 24.0, d * 0.5 + 0.4), Vector2(w * 0.75, 14.0), feature_bb_mat, 0.0)

	# 5. Rooftop Mechanical Penthouse & Chiller Equipment
	var pent_h: float = 18.0
	_add_box(tower, Vector3(0.0, total_h + pent_h * 0.5, 0.0), Vector3(w * 0.62, pent_h, d * 0.62), _mat_metal_dark)
	_add_cornice(tower, Vector3(0.0, total_h + pent_h, 0.0), w * 0.62, d * 0.62, 0.8)
	
	_add_hvac_chiller_unit(tower, Vector3(-w * 0.18, total_h + pent_h, -d * 0.18), Vector3(8.0, 3.5, 6.0))
	_add_antenna_communications_mast(tower, Vector3(w * 0.15, total_h + pent_h, d * 0.15), 24.0)

	# 6. Pinnacle Spire
	_add_spire(tower, Vector3(0.0, total_h + pent_h, 0.0), 34.0)


func _build_international_tower(pos: Vector3, w: float, d: float, rng: RandomNumberGenerator) -> void:
	var tower: Node3D = Node3D.new()
	tower.name = "InternationalOfficeTower"
	tower.position = pos
	_skyscrapers_root.add_child(tower)

	var total_h: float = rng.randf_range(110.0, 170.0)

	# 1. Base Portal Lobby
	_add_ground_lobby(tower, Vector3(0.0, 0.0, d * 0.5), w * 0.5, 6.5, "ROCKEFELLER PLAZA", _mat_granite_dark)

	# 2. Main Tower Shaft
	_add_box(tower, Vector3(0.0, total_h * 0.5, 0.0), Vector3(w, total_h, d), _mat_window_office)
	_add_building_collider(pos + Vector3(0.0, total_h * 0.5, 0.0), Vector3(w, total_h, d))
	_add_facade_mullions(tower, Vector3(0.0, total_h * 0.5, 0.0), w, total_h, d, _mat_limestone, 5, 4)
	_add_cornice(tower, Vector3(0.0, total_h, 0.0), w, d, 1.0)

	# 3. Billboard on facade
	if rng.randf() > 0.4:
		var bb_mat: Material = _mat_bb_nike if rng.randf() > 0.5 else _mat_bb_coca_cola
		_add_wall_billboard(tower, Vector3(0.0, 20.0, d * 0.5 + 0.35), Vector2(w * 0.70, 11.0), bb_mat, 0.0)

	# 4. Rooftop Mechanical Penthouse + Cedar Water Tower + HVAC
	_add_elevator_penthouse(tower, Vector3(w * 0.2, total_h, d * 0.15), Vector3(w * 0.35, 7.5, d * 0.35))
	_add_detailed_water_tower(tower, Vector3(-w * 0.24, total_h, -d * 0.22))
	_add_hvac_chiller_unit(tower, Vector3(-w * 0.18, total_h, d * 0.2), Vector3(7.0, 3.2, 5.0))
	_add_antenna_communications_mast(tower, Vector3(w * 0.2, total_h + 7.5, d * 0.15), 18.0)


func _build_brownstone(pos: Vector3, w: float, d: float, rng: RandomNumberGenerator) -> void:
	var building: Node3D = Node3D.new()
	building.name = "ManhattanBrownstone"
	building.position = pos
	_skyscrapers_root.add_child(building)

	var h: float = rng.randf_range(22.0, 36.0)

	# 1. Main Brownstone Brick Body
	_add_box(building, Vector3(0.0, h * 0.5, 0.0), Vector3(w, h, d), _mat_brick_brownstone)
	_add_box(building, Vector3(0.0, h * 0.5, 0.0), Vector3(w * 0.98, h * 0.98, d * 0.98), _mat_window_residential)
	_add_building_collider(pos + Vector3(0.0, h * 0.5, 0.0), Vector3(w, h, d))
	_add_cornice(building, Vector3(0.0, h, 0.0), w, d, 0.9)

	# 2. Classic Elevated Front Stoop (Stairs leading to 2nd floor parlor)
	var stoop_w: float = 3.2
	var stoop_d: float = 3.8
	var stoop_h: float = 2.4
	var stoop: Node3D = Node3D.new()
	stoop.position = Vector3(-w * 0.22, 0.0, d * 0.5 + stoop_d * 0.5)
	building.add_child(stoop)

	# Steps
	for step in range(5):
		var step_mesh: MeshInstance3D = MeshInstance3D.new()
		var s_box: BoxMesh = BoxMesh.new()
		var frac: float = float(step) / 5.0
		s_box.size = Vector3(stoop_w, stoop_h * (1.0 - frac), stoop_d / 5.0)
		step_mesh.mesh = s_box
		step_mesh.material_override = _mat_limestone
		step_mesh.position = Vector3(0.0, s_box.size.y * 0.5, (float(step) - 2.0) * (stoop_d / 5.0))
		stoop.add_child(step_mesh)

	# Wrought Iron Railings
	for rx in [-stoop_w * 0.48, stoop_w * 0.48]:
		var rail: MeshInstance3D = MeshInstance3D.new()
		var r_box: BoxMesh = BoxMesh.new()
		r_box.size = Vector3(0.08, 1.1, stoop_d)
		rail.mesh = r_box
		rail.material_override = _mat_metal_dark
		rail.position = Vector3(rx, stoop_h * 0.6 + 0.55, 0.0)
		stoop.add_child(rail)

	# 3. Ground Floor Retail Awning & Bodega Storefront
	var awning: MeshInstance3D = MeshInstance3D.new()
	var a_box: BoxMesh = BoxMesh.new()
	a_box.size = Vector3(w * 0.42, 0.45, 2.5)
	awning.mesh = a_box
	awning.material_override = _shared_awning_mats[rng.randi_range(0, _shared_awning_mats.size() - 1)]
	awning.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	awning.position = Vector3(w * 0.22, 3.6, d * 0.5 + 1.25)
	building.add_child(awning)

	# Storefront Display Window
	var shop_win: MeshInstance3D = MeshInstance3D.new()
	var sw_box: BoxMesh = BoxMesh.new()
	sw_box.size = Vector3(w * 0.38, 2.6, 0.2)
	shop_win.mesh = sw_box
	shop_win.material_override = _mat_lobby_interior
	shop_win.position = Vector3(w * 0.22, 1.7, d * 0.5 + 0.1)
	building.add_child(shop_win)

	# 4. Realistic 3D Fire Escape Platforms & Ladders
	var fe_root: Node3D = Node3D.new()
	fe_root.position = Vector3(0.0, 0.0, d * 0.5 + 0.6)
	building.add_child(fe_root)

	var floor_h: float = 3.6
	var num_floors: int = int(h / floor_h)
	for fl in range(1, num_floors):
		var fy: float = float(fl) * floor_h
		
		# Platform Grate
		var plat: MeshInstance3D = MeshInstance3D.new()
		var p_box: BoxMesh = BoxMesh.new()
		p_box.size = Vector3(w * 0.38, 0.12, 1.1)
		plat.mesh = p_box
		plat.material_override = _mat_metal_dark
		plat.position = Vector3(0.0, fy, 0.0)
		fe_root.add_child(plat)

		# Platform Railing
		var p_rail: MeshInstance3D = MeshInstance3D.new()
		var pr_box: BoxMesh = BoxMesh.new()
		pr_box.size = Vector3(w * 0.38, 0.9, 0.08)
		p_rail.mesh = pr_box
		p_rail.material_override = _mat_metal_dark
		p_rail.position = Vector3(0.0, fy + 0.45, 0.5)
		fe_root.add_child(p_rail)

		# Zigzag Ladder to floor below
		if fl > 1:
			var lad: MeshInstance3D = MeshInstance3D.new()
			var l_box: BoxMesh = BoxMesh.new()
			l_box.size = Vector3(0.35, floor_h * 1.08, 0.08)
			lad.mesh = l_box
			lad.material_override = _mat_metal_dark
			var flip: float = 1.0 if (fl % 2 == 0) else -1.0
			lad.rotation_degrees.z = 24.0 * flip
			lad.position = Vector3(flip * w * 0.08, fy - floor_h * 0.5, 0.2)
			fe_root.add_child(lad)

	# 5. Protruding Window AC Units
	for ac_i in range(3):
		var ac_y: float = float(rng.randi_range(1, num_floors - 1)) * floor_h + 1.2
		var ac_x: float = (w * 0.28) * (1.0 if ac_i % 2 == 0 else -1.0)
		var ac: MeshInstance3D = MeshInstance3D.new()
		var ac_box: BoxMesh = BoxMesh.new()
		ac_box.size = Vector3(0.65, 0.45, 0.6)
		ac.mesh = ac_box
		ac.material_override = _mat_metal_steel
		ac.position = Vector3(ac_x, ac_y, d * 0.5 + 0.3)
		building.add_child(ac)

	# 6. Rooftop Cedar Water Tower
	_add_detailed_water_tower(building, Vector3(0.0, h, 0.0))


# ---------------------------------------------------------------------------
# Times Square Mega-Jumbotron Tower
# ---------------------------------------------------------------------------

func _build_times_square_tower(pos: Vector3, w: float, d: float, rng: RandomNumberGenerator) -> void:
	var tower: Node3D = Node3D.new()
	tower.name = "TimesSquareTower"
	tower.position = pos
	_skyscrapers_root.add_child(tower)

	var h: float = 180.0

	# 1. Base Portal Lobby
	_add_ground_lobby(tower, Vector3(0.0, 0.0, d * 0.5), w * 0.65, 8.0, "ONE TIMES SQUARE", _mat_granite_dark)

	# 2. Main Tower Shaft
	_add_box(tower, Vector3(0.0, h * 0.5, 0.0), Vector3(w, h, d), _mat_window_office)
	_add_building_collider(pos + Vector3(0.0, h * 0.5, 0.0), Vector3(w, h, d))
	_add_cornice(tower, Vector3(0.0, h, 0.0), w, d, 1.2)
	_add_facade_mullions(tower, Vector3(0.0, h * 0.5, 0.0), w, h, d, _mat_limestone, 8, 6)

	# 3. REAL GOOGLE & TIMES SQUARE BILLBOARDS ARRAY:
	# Tier 1: Lower Avenue Mega-Screen: GOOGLE PIXEL 9 PRO (1024x512)
	_add_wall_billboard(tower, Vector3(0.0, 20.0, d * 0.5 + 0.45), Vector2(w * 0.85, 16.0), _mat_bb_google_pixel, 0.0)

	# Tier 1: Side Street Mega-Screen: NASDAQ MarketSite Ticker (1024x512)
	_add_wall_billboard(tower, Vector3(w * 0.5 + 0.45, 20.0, 0.0), Vector2(d * 0.82, 16.0), _mat_bb_nasdaq, 90.0)

	# Tier 2: Mid-Avenue Screen: GOOGLE SEARCH (1024x512)
	_add_wall_billboard(tower, Vector3(0.0, 42.0, d * 0.5 + 0.45), Vector2(w * 0.82, 15.0), _mat_bb_google_search, 0.0)

	# Tier 2: Side Street Screen: BROADWAY LION KING MARQUEE (1024x512)
	_add_wall_billboard(tower, Vector3(w * 0.5 + 0.45, 42.0, 0.0), Vector2(d * 0.82, 15.0), _mat_bb_broadway, 90.0)

	# Tier 2: Back Screen: NIKE JUST DO IT (1024x512)
	_add_wall_billboard(tower, Vector3(0.0, 42.0, -d * 0.5 - 0.45), Vector2(w * 0.82, 15.0), _mat_bb_nike, 180.0)

	# Tier 3: Opposite Side Street Screen: COCA-COLA HORIZONTAL (1024x512)
	_add_wall_billboard(tower, Vector3(-w * 0.5 - 0.45, 42.0, 0.0), Vector2(d * 0.82, 15.0), _mat_bb_coca_cola, -90.0)

	# Tier 4: HIGH-RISE TOWER BANNER: GOOGLE GEMINI VERTICAL TOWER RIBBON (512x1024)
	_add_wall_billboard(tower, Vector3(0.0, 92.0, d * 0.5 + 0.45), Vector2(20.0, 52.0), _mat_bb_google_gemini_vert, 0.0)

	# Tier 4: HIGH-RISE OPPOSITE BANNER: COCA-COLA VERTICAL CONTOUR BOTTLE (512x1024)
	_add_wall_billboard(tower, Vector3(0.0, 92.0, -d * 0.5 - 0.45), Vector2(18.0, 48.0), _mat_bb_coca_cola_vert, 180.0)

	# 4. Rooftop Mechanical Penthouse + Communications Mast + Spire
	var pent_h: float = 16.0
	_add_box(tower, Vector3(0.0, h + pent_h * 0.5, 0.0), Vector3(w * 0.55, pent_h, d * 0.55), _mat_metal_dark)
	_add_hvac_chiller_unit(tower, Vector3(-w * 0.16, h + pent_h, -d * 0.16), Vector3(8.0, 3.5, 6.0))
	_add_detailed_water_tower(tower, Vector3(w * 0.16, h + pent_h, d * 0.16))

	# Pinnacle Spire with blinking red aviation beacon
	_add_spire(tower, Vector3(0.0, h + pent_h, 0.0), 38.0)


# ---------------------------------------------------------------------------
# Central Park
# ---------------------------------------------------------------------------

func _build_central_park(center: Vector3, w: float, d: float) -> void:
	var park: Node3D = Node3D.new()
	park.name = "CentralParkBlock"
	park.position = center
	_park_root.add_child(park)

	# Grass Lawn
	var grass: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(w * 0.95, 0.35, d * 0.95)
	grass.mesh = box
	grass.material_override = _mat_park_grass
	grass.position.y = 0.20
	park.add_child(grass)

	# Perimeter Low Stone Retaining Wall
	var wall_h: float = 0.95
	var wall_thick: float = 0.4
	for sign_z in [-1.0, 1.0]:
		var wall_ns: MeshInstance3D = MeshInstance3D.new()
		var wn_box: BoxMesh = BoxMesh.new()
		wn_box.size = Vector3(w * 0.92, wall_h, wall_thick)
		wall_ns.mesh = wn_box
		wall_ns.material_override = _mat_park_wall
		wall_ns.position = Vector3(0.0, wall_h * 0.5 + 0.2, (d * 0.47 - wall_thick * 0.5) * sign_z)
		park.add_child(wall_ns)

	for sign_x in [-1.0, 1.0]:
		var wall_ew: MeshInstance3D = MeshInstance3D.new()
		var we_box: BoxMesh = BoxMesh.new()
		we_box.size = Vector3(wall_thick, wall_h, d * 0.92)
		wall_ew.mesh = we_box
		wall_ew.material_override = _mat_park_wall
		wall_ew.position = Vector3((w * 0.47 - wall_thick * 0.5) * sign_x, wall_h * 0.5 + 0.2, 0.0)
		park.add_child(wall_ew)

	# Cross Pathways
	var path_x: MeshInstance3D = MeshInstance3D.new()
	var path_mesh: BoxMesh = BoxMesh.new()
	path_mesh.size = Vector3(w * 0.92, 0.38, 4.8)
	path_x.mesh = path_mesh
	path_x.material_override = _mat_park_path
	path_x.position.y = 0.22
	park.add_child(path_x)

	var path_z: MeshInstance3D = MeshInstance3D.new()
	var path_mesh_z: BoxMesh = BoxMesh.new()
	path_mesh_z.size = Vector3(4.8, 0.38, d * 0.92)
	path_z.mesh = path_mesh_z
	path_z.material_override = _mat_park_path
	path_z.position.y = 0.22
	park.add_child(path_z)

	# Park Benches along paths
	for bx in [-w * 0.25, w * 0.25]:
		for bz in [-3.2, 3.2]:
			var bench: MeshInstance3D = MeshInstance3D.new()
			var bb_box: BoxMesh = BoxMesh.new()
			bb_box.size = Vector3(2.2, 0.65, 0.7)
			bench.mesh = bb_box
			bench.material_override = _mat_water_tower_wood
			bench.position = Vector3(bx, 0.55, bz)
			park.add_child(bench)

	# Mature Shade Trees
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 88776655
	for i in range(32):
		var tx: float = rng.randf_range(-w * 0.42, w * 0.42)
		var tz: float = rng.randf_range(-d * 0.42, d * 0.42)
		if absf(tx) < 3.5 or absf(tz) < 3.5:
			continue
		_add_park_tree(park, Vector3(tx, 0.35, tz), rng.randf_range(6.0, 9.5))


func _add_park_tree(parent: Node3D, pos: Vector3, h: float) -> void:
	var tree: Node3D = Node3D.new()
	tree.position = pos
	parent.add_child(tree)

	var trunk: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.25
	cyl.bottom_radius = 0.40
	cyl.height = h * 0.45
	cyl.radial_segments = 8
	cyl.rings = 1
	trunk.mesh = cyl
	trunk.material_override = _mat_tree_trunk
	trunk.position.y = cyl.height * 0.5
	tree.add_child(trunk)

	var canopy: MeshInstance3D = MeshInstance3D.new()
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = h * 0.44
	sphere.height = h * 0.85
	sphere.radial_segments = 10
	sphere.rings = 5
	canopy.mesh = sphere
	canopy.material_override = _mat_tree_leaves
	canopy.position.y = cyl.height + sphere.height * 0.38
	tree.add_child(canopy)


# ---------------------------------------------------------------------------
# Streets, Crosswalks, Traffic Lights
# ---------------------------------------------------------------------------

func _build_streets_grid(step_x: float, step_z: float, off_x: float, off_z: float) -> void:
	var total_w: float = step_x * float(city_grid_x)
	var total_d: float = step_z * float(city_grid_z)

	# North-South Avenues
	for gx in range(city_grid_x + 1):
		var ave_x: float = float(gx) * step_x - off_x - avenue_width * 0.5
		var ave: MeshInstance3D = MeshInstance3D.new()
		var plane: PlaneMesh = PlaneMesh.new()
		plane.size = Vector2(avenue_width, total_d + 120.0)
		ave.mesh = plane
		ave.material_override = _mat_asphalt
		ave.position = Vector3(ave_x, 0.05, 0.0)
		_streets_root.add_child(ave)

	# East-West Cross Streets
	for gz in range(city_grid_z + 1):
		var str_z: float = float(gz) * step_z - off_z - street_width * 0.5
		var street: MeshInstance3D = MeshInstance3D.new()
		var plane: PlaneMesh = PlaneMesh.new()
		plane.size = Vector2(total_w + 120.0, street_width)
		street.mesh = plane
		street.material_override = _mat_asphalt
		street.position = Vector3(0.0, 0.06, str_z)
		street.rotation_degrees.y = 90.0
		_streets_root.add_child(street)


func _build_traffic_lights(step_x: float, step_z: float, off_x: float, off_z: float) -> void:
	for gx in range(city_grid_x + 1):
		for gz in range(city_grid_z + 1):
			var ix: float = float(gx) * step_x - off_x - avenue_width * 0.5
			var iz: float = float(gz) * step_z - off_z - street_width * 0.5

			# Traffic signal pole for North-South avenue
			_spawn_traffic_signal(Vector3(ix - avenue_width * 0.46, 0.2, iz - street_width * 0.46), true)
			# Traffic signal pole for East-West street
			_spawn_traffic_signal(Vector3(ix + avenue_width * 0.46, 0.2, iz + street_width * 0.46), false)


func _spawn_traffic_signal(pos: Vector3, is_north_south: bool) -> void:
	var tl_node: Node3D = Node3D.new()
	tl_node.position = pos
	_traffic_lights_root.add_child(tl_node)

	# Yellow Signal Post
	var pole: MeshInstance3D = MeshInstance3D.new()
	var p_mesh: CylinderMesh = CylinderMesh.new()
	p_mesh.top_radius = 0.08
	p_mesh.bottom_radius = 0.12
	p_mesh.height = 5.2
	p_mesh.radial_segments = 8
	p_mesh.rings = 1
	pole.mesh = p_mesh
	pole.material_override = _mat_taxi_yellow
	pole.position.y = 2.6
	tl_node.add_child(pole)

	# Horizontal Arm
	var arm: MeshInstance3D = MeshInstance3D.new()
	var a_mesh: BoxMesh = BoxMesh.new()
	a_mesh.size = Vector3(0.15, 0.15, 3.5) if is_north_south else Vector3(3.5, 0.15, 0.15)
	arm.mesh = a_mesh
	arm.material_override = _mat_taxi_yellow
	arm.position = Vector3(0.0, 5.0, 1.75) if is_north_south else Vector3(1.75, 5.0, 0.0)
	tl_node.add_child(arm)

	# Signal Housing (Yellow Box)
	var box: MeshInstance3D = MeshInstance3D.new()
	var b_mesh: BoxMesh = BoxMesh.new()
	b_mesh.size = Vector3(0.4, 1.2, 0.35) if is_north_south else Vector3(0.35, 1.2, 0.4)
	box.mesh = b_mesh
	box.material_override = _mat_taxi_yellow
	box.position = Vector3(0.0, 4.8, 3.2) if is_north_south else Vector3(3.2, 4.8, 0.0)
	tl_node.add_child(box)

	var prefix: String = "ns_" if is_north_south else "ew_"

	var red_lens: MeshInstance3D = MeshInstance3D.new()
	red_lens.name = prefix + "red"
	red_lens.mesh = _shared_lens_mesh
	red_lens.material_override = _mat_tl_red_on
	red_lens.position = box.position + Vector3(0.0, 0.35, -0.16 if is_north_south else 0.0)
	tl_node.add_child(red_lens)

	var yel_lens: MeshInstance3D = MeshInstance3D.new()
	yel_lens.name = prefix + "yel"
	yel_lens.mesh = _shared_lens_mesh
	yel_lens.material_override = _mat_tl_off
	yel_lens.position = box.position + Vector3(0.0, 0.0, -0.16 if is_north_south else 0.0)
	tl_node.add_child(yel_lens)

	var grn_lens: MeshInstance3D = MeshInstance3D.new()
	grn_lens.name = prefix + "grn"
	grn_lens.mesh = _shared_lens_mesh
	grn_lens.material_override = _mat_tl_off
	grn_lens.position = box.position + Vector3(0.0, -0.35, -0.16 if is_north_south else 0.0)
	tl_node.add_child(grn_lens)


func _update_traffic_lights(delta: float) -> void:
	_traffic_cycle_timer += delta
	var cycle: float = fmod(_traffic_cycle_timer, 32.0)
	var prev_state: int = _traffic_state

	if cycle < 13.0:
		_traffic_state = 0 # NS Green
	elif cycle < 16.0:
		_traffic_state = 1 # NS Yellow
	elif cycle < 29.0:
		_traffic_state = 2 # EW Green
	else:
		_traffic_state = 3 # EW Yellow

	if _traffic_state != prev_state or _traffic_cycle_timer < 0.2:
		if is_instance_valid(_tl_batch_ns_red):
			_tl_batch_ns_red.material_override = _mat_tl_red_on if (_traffic_state >= 2) else _mat_tl_off
			_tl_batch_ns_yel.material_override = _mat_tl_yellow_on if (_traffic_state == 1) else _mat_tl_off
			_tl_batch_ns_grn.material_override = _mat_tl_green_on if (_traffic_state == 0) else _mat_tl_off
			_tl_batch_ew_red.material_override = _mat_tl_red_on if (_traffic_state <= 1) else _mat_tl_off
			_tl_batch_ew_yel.material_override = _mat_tl_yellow_on if (_traffic_state == 3) else _mat_tl_off
			_tl_batch_ew_grn.material_override = _mat_tl_green_on if (_traffic_state == 2) else _mat_tl_off


# ---------------------------------------------------------------------------
# City Life: Moving Traffic, Pedestrians, LinkNYC Kiosks, Props
# ---------------------------------------------------------------------------

func _populate_city_life(step_x: float, step_z: float, off_x: float, off_z: float, rng: RandomNumberGenerator) -> void:
	# 1. Moving Vehicles on Avenues (North-South, balanced count for smooth FPS)
	for gx in range(city_grid_x + 1):
		var ave_x: float = float(gx) * step_x - off_x - avenue_width * 0.5
		for i in range(2):
			var z_pos: float = rng.randf_range(-off_z, off_z)
			_spawn_moving_vehicle(Vector3(ave_x + 5.0, 0.0, z_pos), 0.0, rng.randi_range(0, 3), true, rng)
		for i in range(2):
			var z_pos: float = rng.randf_range(-off_z, off_z)
			_spawn_moving_vehicle(Vector3(ave_x - 5.0, 0.0, z_pos), 180.0, rng.randi_range(0, 3), true, rng)

	# 2. Moving Vehicles on Cross Streets (East-West)
	for gz in range(city_grid_z + 1):
		var str_z: float = float(gz) * step_z - off_z - street_width * 0.5
		var x_pos_e: float = rng.randf_range(-off_x, off_x)
		_spawn_moving_vehicle(Vector3(x_pos_e, 0.0, str_z + 3.8), 90.0, rng.randi_range(0, 3), false, rng)
		var x_pos_w: float = rng.randf_range(-off_x, off_x)
		_spawn_moving_vehicle(Vector3(x_pos_w, 0.0, str_z - 3.8), -90.0, rng.randi_range(0, 3), false, rng)

	# 3. Curbside Parked Yellow Cabs & Sedans (batched statically!)
	for gx in range(city_grid_x):
		var ave_x: float = float(gx) * step_x - off_x - avenue_width * 0.5 + 9.5
		for i in range(2):
			var pz: float = rng.randf_range(-off_z + 20.0, off_z - 20.0)
			_spawn_static_car(Vector3(ave_x, 0.0, pz), 0.0, _mat_taxi_yellow)

	# 4. Animated Pedestrians along Sidewalks
	for gx in range(city_grid_x):
		for gz in range(city_grid_z):
			var bx: float = float(gx) * step_x - off_x + block_width * 0.5
			var bz: float = float(gz) * step_z - off_z + block_depth * 0.5
			_spawn_pedestrian(Vector3(bx + rng.randf_range(-block_width * 0.4, block_width * 0.4), 0.3, bz - block_depth * 0.46), rng)

	# 5. Streetlights with Street Name Signs (1 OmniLight per intersection corner with distance fade)
	for gx in range(city_grid_x):
		for gz in range(city_grid_z):
			var bx: float = float(gx) * step_x - off_x + block_width * 0.5
			var bz: float = float(gz) * step_z - off_z + block_depth * 0.5
			
			_spawn_streetlight(Vector3(bx - block_width * 0.48, 0.3, bz - block_depth * 0.48), true, true)
			_spawn_streetlight(Vector3(bx + block_width * 0.48, 0.3, bz - block_depth * 0.48), false, false)
			_spawn_streetlight(Vector3(bx - block_width * 0.48, 0.3, bz + block_depth * 0.48), false, false)
			_spawn_streetlight(Vector3(bx + block_width * 0.48, 0.3, bz + block_depth * 0.48), true, false)

	# 6. LinkNYC Google Maps & Search Digital Kiosks along Sidewalks
	for gx in range(city_grid_x):
		var kx: float = float(gx) * step_x - off_x + block_width * 0.46
		_spawn_linknyc_kiosk(Vector3(kx, 0.3, -off_z + step_z * 0.6))
		_spawn_linknyc_kiosk(Vector3(kx, 0.3, -off_z + step_z * 1.6))
		_spawn_linknyc_kiosk(Vector3(kx, 0.3, -off_z + step_z * 2.6))

	# 7. Subway Entrances
	_spawn_subway_entrance(Vector3(step_x * 0.5 - off_x + block_width * 0.45, 0.3, step_z * 0.5 - off_z + block_depth * 0.45))
	_spawn_subway_entrance(Vector3(step_x * 2.5 - off_x + block_width * 0.45, 0.3, step_z * 1.5 - off_z + block_depth * 0.45))

	# 8. Fire Hydrants
	for gx in range(city_grid_x):
		var fx: float = float(gx) * step_x - off_x + block_width * 0.48
		_spawn_fire_hydrant(Vector3(fx, 0.3, -off_z + step_z * 0.8))
		_spawn_fire_hydrant(Vector3(fx, 0.3, -off_z + step_z * 2.2))

	# 9. Rising Street Steam Vents
	_spawn_steam_vent(Vector3(-off_x + step_x * 1.5 - avenue_width * 0.5, 0.05, -off_z + step_z * 1.2))
	_spawn_steam_vent(Vector3(-off_x + step_x * 2.5 - avenue_width * 0.5, 0.05, -off_z + step_z * 2.8))
	_spawn_steam_vent(Vector3(-off_x + step_x * 0.5 - avenue_width * 0.5, 0.05, -off_z + step_z * 3.4))


# ---------------------------------------------------------------------------
# Moving Vehicle AI
# ---------------------------------------------------------------------------

func _spawn_moving_vehicle(pos: Vector3, heading_deg: float, v_type: int, is_ns: bool, rng: RandomNumberGenerator) -> void:
	var veh: Node3D = Node3D.new()
	veh.position = pos
	veh.rotation_degrees.y = heading_deg
	_vehicles_root.add_child(veh)

	var cruise_spd: float = rng.randf_range(13.0, 18.0)

	if v_type == 0 or v_type == 1:
		_build_detailed_cab_mesh(veh)
	elif v_type == 2:
		_build_detailed_bus_mesh(veh)
		cruise_spd *= 0.80
	else:
		var mat: Material = _mat_car_silver
		var r: float = rng.randf()
		if r < 0.33:
			mat = _mat_car_burgundy
		elif r < 0.66:
			mat = _mat_car_navy
		_build_detailed_sedan_mesh(veh, mat)

	# Dynamic Headlight Spotlight with hardware distance fade
	var spot: SpotLight3D = SpotLight3D.new()
	spot.spot_range = 28.0
	spot.spot_angle = 32.0
	spot.light_energy = 3.0
	spot.light_color = Color(1.0, 0.95, 0.85)
	spot.shadow_enabled = false
	spot.distance_fade_enabled = true
	spot.distance_fade_begin = 42.0
	spot.distance_fade_length = 14.0
	spot.position = Vector3(0.0, 0.65, -2.4)
	spot.rotation_degrees.x = -6.0
	veh.add_child(spot)

	_moving_vehicles.append({
		"node": veh,
		"speed": cruise_spd,
		"max_speed": cruise_spd,
		"is_ns": is_ns,
		"heading": heading_deg
	})


func _update_vehicles(delta: float) -> void:
	var total_step_x: float = block_width + avenue_width
	var total_step_z: float = block_depth + street_width
	var max_x: float = (float(city_grid_x) * total_step_x) * 0.5 + 40.0
	var max_z: float = (float(city_grid_z) * total_step_z) * 0.5 + 40.0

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
			var heading_north: bool = (float(v["heading"]) == 0.0)
			for gz in range(city_grid_z + 1):
				var str_z: float = float(gz) * total_step_z - (float(city_grid_z) * total_step_z) * 0.5 - street_width * 0.5
				var dist: float = (str_z - cur_z) if heading_north else (cur_z - str_z)
				if dist > 2.0 and dist < 18.0 and ns_stop:
					should_stop = true
					break
		else:
			var cur_x: float = node.position.x
			var heading_east: bool = (float(v["heading"]) == 90.0)
			for gx in range(city_grid_x + 1):
				var ave_x: float = float(gx) * total_step_x - (float(city_grid_x) * total_step_x) * 0.5 - avenue_width * 0.5
				var dist: float = (ave_x - cur_x) if heading_east else (cur_x - ave_x)
				if dist > 2.0 and dist < 18.0 and ew_stop:
					should_stop = true
					break

		var target_spd: float = 0.0 if should_stop else float(v["max_speed"])
		v["speed"] = move_toward(float(v["speed"]), target_spd, 18.0 * delta)

		var forward: Vector3 = -node.transform.basis.z
		node.position += forward * float(v["speed"]) * delta

		if node.position.z > max_z:
			node.position.z = -max_z
		elif node.position.z < -max_z:
			node.position.z = max_z
		if node.position.x > max_x:
			node.position.x = -max_x
		elif node.position.x < -max_x:
			node.position.x = max_x


# ---------------------------------------------------------------------------
# Animated Pedestrians
# ---------------------------------------------------------------------------

func _spawn_pedestrian(pos: Vector3, rng: RandomNumberGenerator) -> void:
	var ped: Node3D = Node3D.new()
	ped.position = pos
	_pedestrians_root.add_child(ped)

	var coat_mat: StandardMaterial3D = _shared_ped_coat_mats[rng.randi_range(0, _shared_ped_coat_mats.size() - 1)]

	# Torso
	var torso: MeshInstance3D = MeshInstance3D.new()
	torso.mesh = _shared_ped_torso_mesh
	torso.material_override = coat_mat
	torso.position.y = 1.1
	ped.add_child(torso)

	# Head
	var head: MeshInstance3D = MeshInstance3D.new()
	head.mesh = _shared_ped_head_mesh
	head.material_override = _shared_ped_head_mat
	head.position.y = 1.7
	ped.add_child(head)

	# Legs
	var leg_l: MeshInstance3D = MeshInstance3D.new()
	leg_l.mesh = _shared_ped_leg_mesh
	leg_l.material_override = _shared_ped_pants_mat
	leg_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	leg_l.position = Vector3(-0.14, 0.38, 0.0)
	ped.add_child(leg_l)

	var leg_r: MeshInstance3D = MeshInstance3D.new()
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

		if absf(node.position.x) > 220.0:
			p["dir"] = -float(p["dir"])
			node.rotation_degrees.y = 0.0 if float(p["dir"]) > 0.0 else 180.0


# ---------------------------------------------------------------------------
# Steam Vents
# ---------------------------------------------------------------------------

func _spawn_steam_vent(pos: Vector3) -> void:
	var vent: Node3D = Node3D.new()
	vent.name = "SteamVent"
	vent.position = pos
	_props_root.add_child(vent)

	var pipe: MeshInstance3D = MeshInstance3D.new()
	var p_mesh: CylinderMesh = CylinderMesh.new()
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
	var puff: MeshInstance3D = MeshInstance3D.new()
	puff.mesh = _shared_steam_mesh
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.90, 0.92, 0.96, 0.16)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material_override = mat
	puff.position = pos
	_steam_root.add_child(puff)

	_steam_puffs.append({
		"node": puff,
		"mat": mat,
		"life": 0.0,
		"max_life": 2.2,
		"origin": pos
	})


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

		var alpha: float = (1.0 - t) * 0.18
		var mat: StandardMaterial3D = item["mat"]
		mat.albedo_color.a = alpha


# ---------------------------------------------------------------------------
# Detailed Vehicle Meshes (NYC Yellow Cabs, MTA Buses, Sedans)
# ---------------------------------------------------------------------------

func _build_detailed_cab_mesh(parent: Node3D) -> void:
	# Lower Car Body with contoured wheel arches
	var body: MeshInstance3D = MeshInstance3D.new()
	var b_mesh: BoxMesh = BoxMesh.new()
	b_mesh.size = Vector3(2.1, 0.65, 4.7)
	body.mesh = b_mesh
	body.material_override = _mat_taxi_yellow
	body.position.y = 0.55
	parent.add_child(body)

	# Sloped Hood & Front Grille
	var hood: MeshInstance3D = MeshInstance3D.new()
	var h_mesh: BoxMesh = BoxMesh.new()
	h_mesh.size = Vector3(1.95, 0.15, 1.4)
	hood.mesh = h_mesh
	hood.material_override = _mat_taxi_yellow
	hood.position = Vector3(0.0, 0.88, -1.45)
	parent.add_child(hood)

	var grille: MeshInstance3D = MeshInstance3D.new()
	var g_mesh: BoxMesh = BoxMesh.new()
	g_mesh.size = Vector3(1.4, 0.35, 0.08)
	grille.mesh = g_mesh
	grille.material_override = _mat_metal_steel
	grille.position = Vector3(0.0, 0.55, -2.36)
	parent.add_child(grille)

	# Passenger Cabin Glass & Roof
	var cabin: MeshInstance3D = MeshInstance3D.new()
	var c_mesh: BoxMesh = BoxMesh.new()
	c_mesh.size = Vector3(1.75, 0.68, 2.4)
	cabin.mesh = c_mesh
	cabin.material_override = _mat_taxi_glass
	cabin.position = Vector3(0.0, 1.20, -0.15)
	parent.add_child(cabin)

	# Roof Panel
	var roof: MeshInstance3D = MeshInstance3D.new()
	var r_mesh: BoxMesh = BoxMesh.new()
	r_mesh.size = Vector3(1.72, 0.08, 2.2)
	roof.mesh = r_mesh
	roof.material_override = _mat_taxi_yellow
	roof.position = Vector3(0.0, 1.56, -0.15)
	parent.add_child(roof)

	# Iconic Illuminated NYC Taxi Roof Medallion Sign
	var sign: MeshInstance3D = MeshInstance3D.new()
	var s_mesh: BoxMesh = BoxMesh.new()
	s_mesh.size = Vector3(0.75, 0.28, 0.38)
	sign.mesh = s_mesh
	sign.material_override = _mat_taxi_light
	sign.position = Vector3(0.0, 1.72, -0.15)
	parent.add_child(sign)

	# Side Mirrors
	for mx in [-1.08, 1.08]:
		var mirror: MeshInstance3D = MeshInstance3D.new()
		var m_box: BoxMesh = BoxMesh.new()
		m_box.size = Vector3(0.20, 0.12, 0.16)
		mirror.mesh = m_box
		mirror.material_override = _mat_taxi_yellow
		mirror.position = Vector3(mx, 0.95, -0.85)
		parent.add_child(mirror)

	# Headlights & Taillights
	for lx in [-0.72, 0.72]:
		var hl: MeshInstance3D = MeshInstance3D.new()
		var hl_mesh: BoxMesh = BoxMesh.new()
		hl_mesh.size = Vector3(0.38, 0.22, 0.10)
		hl.mesh = hl_mesh
		hl.material_override = _mat_taxi_light
		hl.position = Vector3(lx, 0.58, -2.36)
		parent.add_child(hl)

		var tl: MeshInstance3D = MeshInstance3D.new()
		var tl_mesh: BoxMesh = BoxMesh.new()
		tl_mesh.size = Vector3(0.38, 0.22, 0.10)
		tl.mesh = tl_mesh
		tl.material_override = _mat_taxi_red
		tl.position = Vector3(lx, 0.58, 2.36)
		parent.add_child(tl)

	# Realistic Wheels with Silver Alloy Rims & Rubber Tires
	_add_detailed_wheels(parent, 1.02, 1.45, 0.38)


func _build_detailed_bus_mesh(parent: Node3D) -> void:
	# Long Low-Floor MTA Transit Bus Body
	var body: MeshInstance3D = MeshInstance3D.new()
	var b_mesh: BoxMesh = BoxMesh.new()
	b_mesh.size = Vector3(2.65, 2.85, 11.2)
	body.mesh = b_mesh
	body.material_override = _mat_bus_white
	body.position.y = 1.75
	parent.add_child(body)

	# Iconic MTA Lower Blue Skirt Stripe
	var stripe: MeshInstance3D = MeshInstance3D.new()
	var s_mesh: BoxMesh = BoxMesh.new()
	s_mesh.size = Vector3(2.70, 0.95, 11.15)
	stripe.mesh = s_mesh
	stripe.material_override = _mat_bus_blue
	stripe.position.y = 0.98
	parent.add_child(stripe)

	# Passenger Panorama Windows
	var win: MeshInstance3D = MeshInstance3D.new()
	var w_mesh: BoxMesh = BoxMesh.new()
	w_mesh.size = Vector3(2.72, 0.95, 9.4)
	win.mesh = w_mesh
	win.material_override = _mat_taxi_glass
	win.position = Vector3(0.0, 2.15, 0.2)
	parent.add_child(win)

	# Sloped Front Windshield
	var fwin: MeshInstance3D = MeshInstance3D.new()
	var fw_mesh: BoxMesh = BoxMesh.new()
	fw_mesh.size = Vector3(2.55, 1.25, 0.15)
	fwin.mesh = fw_mesh
	fwin.material_override = _mat_taxi_glass
	fwin.position = Vector3(0.0, 1.85, -5.58)
	parent.add_child(fwin)

	# Amber LED Destination Matrix Sign ("M42 TIMES SQ")
	var dest: MeshInstance3D = MeshInstance3D.new()
	var d_mesh: QuadMesh = QuadMesh.new()
	d_mesh.size = Vector2(1.9, 0.45)
	dest.mesh = d_mesh
	dest.material_override = _mat_bus_dest
	dest.position = Vector3(0.0, 2.85, -5.62)
	dest.rotation_degrees.y = 180.0
	parent.add_child(dest)

	# Rooftop Climate Control Pods
	var ac_pod: MeshInstance3D = MeshInstance3D.new()
	var ac_box: BoxMesh = BoxMesh.new()
	ac_box.size = Vector3(2.2, 0.45, 3.8)
	ac_pod.mesh = ac_box
	ac_pod.material_override = _mat_metal_steel
	ac_pod.position = Vector3(0.0, 3.38, 0.5)
	parent.add_child(ac_pod)

	# Side Billboard Frame on Bus
	var bus_ad: MeshInstance3D = MeshInstance3D.new()
	var ad_mesh: QuadMesh = QuadMesh.new()
	ad_mesh.size = Vector2(3.5, 0.9)
	bus_ad.mesh = ad_mesh
	bus_ad.material_override = _mat_bb_google_pixel
	bus_ad.position = Vector3(1.36, 1.65, 0.0)
	bus_ad.rotation_degrees.y = 90.0
	parent.add_child(bus_ad)

	# Wheels
	_add_detailed_wheels(parent, 1.32, 4.0, 0.50)


func _build_detailed_sedan_mesh(parent: Node3D, paint_mat: Material) -> void:
	var body: MeshInstance3D = MeshInstance3D.new()
	var b_mesh: BoxMesh = BoxMesh.new()
	b_mesh.size = Vector3(2.05, 0.65, 4.5)
	body.mesh = b_mesh
	body.material_override = paint_mat
	body.position.y = 0.55
	parent.add_child(body)

	var hood: MeshInstance3D = MeshInstance3D.new()
	var h_mesh: BoxMesh = BoxMesh.new()
	h_mesh.size = Vector3(1.9, 0.15, 1.3)
	hood.mesh = h_mesh
	hood.material_override = paint_mat
	hood.position = Vector3(0.0, 0.85, -1.35)
	parent.add_child(hood)

	var cabin: MeshInstance3D = MeshInstance3D.new()
	var c_mesh: BoxMesh = BoxMesh.new()
	c_mesh.size = Vector3(1.72, 0.65, 2.3)
	cabin.mesh = c_mesh
	cabin.material_override = _mat_taxi_glass
	cabin.position = Vector3(0.0, 1.18, -0.15)
	parent.add_child(cabin)

	var roof: MeshInstance3D = MeshInstance3D.new()
	var r_mesh: BoxMesh = BoxMesh.new()
	r_mesh.size = Vector3(1.68, 0.08, 2.1)
	roof.mesh = r_mesh
	roof.material_override = paint_mat
	roof.position = Vector3(0.0, 1.52, -0.15)
	parent.add_child(roof)

	for lx in [-0.70, 0.70]:
		var hl: MeshInstance3D = MeshInstance3D.new()
		var hl_mesh: BoxMesh = BoxMesh.new()
		hl_mesh.size = Vector3(0.38, 0.20, 0.10)
		hl.mesh = hl_mesh
		hl.material_override = _mat_taxi_light
		hl.position = Vector3(lx, 0.55, -2.26)
		parent.add_child(hl)

		var tl: MeshInstance3D = MeshInstance3D.new()
		var tl_mesh: BoxMesh = BoxMesh.new()
		tl_mesh.size = Vector3(0.38, 0.20, 0.10)
		tl.mesh = tl_mesh
		tl.material_override = _mat_taxi_red
		tl.position = Vector3(lx, 0.55, 2.26)
		parent.add_child(tl)

	_add_detailed_wheels(parent, 1.0, 1.35, 0.36)


func _spawn_static_car(pos: Vector3, heading_deg: float, mat: Material) -> void:
	var car: Node3D = Node3D.new()
	car.position = pos
	car.rotation_degrees.y = heading_deg
	_static_cars_root.add_child(car)
	_build_detailed_sedan_mesh(car, mat)
	_add_building_collider(pos + Vector3(0.0, 0.85, 0.0), Vector3(2.1, 1.7, 4.6))


func _add_detailed_wheels(parent: Node3D, wx_val: float, wz_val: float, radius: float) -> void:
	var is_bus: bool = radius > 0.45
	var tire_mesh: CylinderMesh = _shared_tire_bus_mesh if is_bus else _shared_tire_mesh
	var rim_mesh: CylinderMesh = _shared_rim_bus_mesh if is_bus else _shared_rim_mesh

	for wx in [-wx_val, wx_val]:
		for wz in [-wz_val, wz_val]:
			var wheel_node: Node3D = Node3D.new()
			wheel_node.position = Vector3(wx, radius, wz)
			wheel_node.rotation_degrees.z = 90.0
			parent.add_child(wheel_node)

			var tire: MeshInstance3D = MeshInstance3D.new()
			tire.mesh = tire_mesh
			tire.material_override = _mat_wheel_rubber
			tire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wheel_node.add_child(tire)

			var rim: MeshInstance3D = MeshInstance3D.new()
			rim.mesh = rim_mesh
			rim.material_override = _mat_wheel_rim
			rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wheel_node.add_child(rim)


# ---------------------------------------------------------------------------
# Street Props (LinkNYC, Street Signs, Subway, Lampposts, Hydrants)
# ---------------------------------------------------------------------------

func _spawn_linknyc_kiosk(pos: Vector3) -> void:
	var kiosk: Node3D = Node3D.new()
	kiosk.name = "LinkNYC_Kiosk"
	kiosk.position = pos
	_props_root.add_child(kiosk)

	# Main Totem Body
	var body: MeshInstance3D = MeshInstance3D.new()
	var b_mesh: BoxMesh = BoxMesh.new()
	b_mesh.size = Vector3(0.95, 2.8, 0.30)
	body.mesh = b_mesh
	body.material_override = _mat_kiosk_body
	body.position.y = 1.4
	kiosk.add_child(body)

	# Dual Sided Digital Screens with Google Maps & Gemini
	for sz in [-1.0, 1.0]:
		var screen: MeshInstance3D = MeshInstance3D.new()
		var q_mesh: QuadMesh = QuadMesh.new()
		q_mesh.size = Vector2(0.85, 2.2)
		screen.mesh = q_mesh
		screen.material_override = _mat_kiosk_screen
		screen.position = Vector3(0.0, 1.45, 0.16 * sz)
		screen.rotation_degrees.y = 0.0 if sz > 0.0 else 180.0
		kiosk.add_child(screen)


func _spawn_streetlight(pos: Vector3, with_street_signs: bool, with_light: bool = true) -> void:
	var post: Node3D = Node3D.new()
	post.position = pos
	_lights_root.add_child(post)

	# Pole
	var pole: MeshInstance3D = MeshInstance3D.new()
	var p_mesh: CylinderMesh = CylinderMesh.new()
	p_mesh.top_radius = 0.09
	p_mesh.bottom_radius = 0.15
	p_mesh.height = 5.8
	p_mesh.radial_segments = 8
	p_mesh.rings = 1
	pole.mesh = p_mesh
	pole.material_override = _mat_metal_dark
	pole.position.y = 2.9
	post.add_child(pole)

	# Luminaire Fixture
	var lamp: MeshInstance3D = MeshInstance3D.new()
	var l_mesh: BoxMesh = BoxMesh.new()
	l_mesh.size = Vector3(0.35, 0.22, 0.75)
	lamp.mesh = l_mesh
	lamp.material_override = _mat_street_lamp
	lamp.position = Vector3(0.0, 5.8, 0.45)
	post.add_child(lamp)

	if with_light:
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = Color(1.0, 0.94, 0.80)
		light.light_energy = 3.0
		light.omni_range = 24.0
		light.omni_attenuation = 1.35
		light.shadow_enabled = false
		light.distance_fade_enabled = true
		light.distance_fade_begin = 52.0
		light.distance_fade_length = 18.0
		light.position = Vector3(0.0, 5.5, 0.45)
		post.add_child(light)
		_street_lights.append(light)

	# Green NYC Street Signs (e.g. 5th Ave / W 42 St)
	if with_street_signs:
		var sign: MeshInstance3D = MeshInstance3D.new()
		var s_mesh: BoxMesh = BoxMesh.new()
		s_mesh.size = Vector3(1.2, 0.28, 0.04)
		sign.mesh = s_mesh
		sign.material_override = _mat_street_signs
		sign.position = Vector3(0.4, 4.4, 0.0)
		post.add_child(sign)


func _spawn_subway_entrance(pos: Vector3) -> void:
	var sub: Node3D = Node3D.new()
	sub.name = "SubwayEntrance"
	sub.position = pos
	_props_root.add_child(sub)

	var rail: MeshInstance3D = MeshInstance3D.new()
	var r_mesh: BoxMesh = BoxMesh.new()
	r_mesh.size = Vector3(2.8, 1.2, 5.5)
	rail.mesh = r_mesh
	rail.material_override = _mat_subway_green
	rail.position.y = 0.6
	sub.add_child(rail)

	var stair: MeshInstance3D = MeshInstance3D.new()
	var s_mesh: BoxMesh = BoxMesh.new()
	s_mesh.size = Vector3(2.4, 0.2, 5.1)
	stair.mesh = s_mesh
	stair.material_override = _mat_metal_dark
	stair.position.y = 1.15
	sub.add_child(stair)

	for lx in [-1.4, 1.4]:
		var post: MeshInstance3D = MeshInstance3D.new()
		var p_mesh: CylinderMesh = CylinderMesh.new()
		p_mesh.top_radius = 0.04
		p_mesh.bottom_radius = 0.06
		p_mesh.height = 2.5
		p_mesh.radial_segments = 8
		p_mesh.rings = 1
		post.mesh = p_mesh
		post.material_override = _mat_subway_green
		post.position = Vector3(lx, 1.25, -2.6)
		sub.add_child(post)

		var globe: MeshInstance3D = MeshInstance3D.new()
		var g_mesh: SphereMesh = SphereMesh.new()
		g_mesh.radius = 0.25
		g_mesh.height = 0.5
		g_mesh.radial_segments = 10
		g_mesh.rings = 5
		globe.mesh = g_mesh
		globe.material_override = _mat_subway_globe
		globe.position = Vector3(lx, 2.5, -2.6)
		sub.add_child(globe)


func _spawn_fire_hydrant(pos: Vector3) -> void:
	var fh: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.16
	cyl.bottom_radius = 0.20
	cyl.height = 0.75
	cyl.radial_segments = 8
	cyl.rings = 1
	fh.mesh = cyl
	fh.material_override = _mat_fire_hydrant
	fh.position = pos + Vector3(0.0, 0.38, 0.0)
	_props_root.add_child(fh)


# ---------------------------------------------------------------------------
# Architectural Helper Functions
# ---------------------------------------------------------------------------

func _add_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _add_cornice(parent: Node3D, pos: Vector3, w: float, d: float, h: float) -> void:
	var cornice: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(w + 1.2, h, d + 1.2)
	cornice.mesh = box
	cornice.material_override = _mat_limestone
	cornice.position = pos + Vector3(0.0, h * 0.5, 0.0)
	parent.add_child(cornice)


func _add_facade_mullions(parent: Node3D, pos: Vector3, w: float, h: float, d: float, mat: Material, count_x: int, count_z: int) -> void:
	var fin_thick: float = 0.35
	var fin_depth: float = 0.40

	# North & South facade mullions
	for i in range(1, count_x):
		var fx: float = -w * 0.5 + float(i) * (w / float(count_x))
		for sz in [-1.0, 1.0]:
			var fin: MeshInstance3D = MeshInstance3D.new()
			var f_box: BoxMesh = BoxMesh.new()
			f_box.size = Vector3(fin_thick, h, fin_depth)
			fin.mesh = f_box
			fin.material_override = mat
			fin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fin.position = pos + Vector3(fx, 0.0, (d * 0.5 + fin_depth * 0.5) * sz)
			parent.add_child(fin)

	# East & West facade mullions
	for j in range(1, count_z):
		var fz: float = -d * 0.5 + float(j) * (d / float(count_z))
		for sx in [-1.0, 1.0]:
			var fin: MeshInstance3D = MeshInstance3D.new()
			var f_box: BoxMesh = BoxMesh.new()
			f_box.size = Vector3(fin_depth, h, fin_thick)
			fin.mesh = f_box
			fin.material_override = mat
			fin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fin.position = pos + Vector3((w * 0.5 + fin_depth * 0.5) * sx, 0.0, fz)
			parent.add_child(fin)


func _add_ground_lobby(parent: Node3D, pos: Vector3, width: float, height: float, address_name: String, pier_mat: Material) -> void:
	var lobby_root: Node3D = Node3D.new()
	lobby_root.position = pos
	parent.add_child(lobby_root)

	# Recessed Glass Curtain Wall
	var glass_wall: MeshInstance3D = MeshInstance3D.new()
	var gw_box: BoxMesh = BoxMesh.new()
	gw_box.size = Vector3(width, height, 0.3)
	glass_wall.mesh = gw_box
	glass_wall.material_override = _mat_lobby_interior
	glass_wall.position = Vector3(0.0, height * 0.5, -0.8)
	lobby_root.add_child(glass_wall)

	# Flanking Granite Piers
	for px in [-width * 0.5, width * 0.5]:
		var pier: MeshInstance3D = MeshInstance3D.new()
		var p_box: BoxMesh = BoxMesh.new()
		p_box.size = Vector3(1.6, height, 1.8)
		pier.mesh = p_box
		pier.material_override = pier_mat
		pier.position = Vector3(px, height * 0.5, 0.0)
		lobby_root.add_child(pier)

	# Central Revolving Door
	var rev_door: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 1.4
	cyl.bottom_radius = 1.4
	cyl.height = 3.2
	cyl.radial_segments = 12
	cyl.rings = 1
	rev_door.mesh = cyl
	rev_door.material_override = _mat_metal_steel
	rev_door.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rev_door.position = Vector3(0.0, 1.6, -0.6)
	lobby_root.add_child(rev_door)

	# Cantilevered Entrance Canopy extending over sidewalk
	var canopy: MeshInstance3D = MeshInstance3D.new()
	var c_box: BoxMesh = BoxMesh.new()
	c_box.size = Vector3(width * 0.7, 0.45, 3.2)
	canopy.mesh = c_box
	canopy.material_override = _mat_brass_gold
	canopy.position = Vector3(0.0, height * 0.65, 1.5)
	lobby_root.add_child(canopy)

	# Brass Address Marquee Sign
	var sign_mesh: MeshInstance3D = MeshInstance3D.new()
	var s_box: BoxMesh = BoxMesh.new()
	s_box.size = Vector3(width * 0.65, 0.35, 0.08)
	sign_mesh.mesh = s_box
	sign_mesh.material_override = _mat_brass_gold
	sign_mesh.position = Vector3(0.0, height * 0.75, 3.1)
	lobby_root.add_child(sign_mesh)


func _add_wall_billboard(parent: Node3D, pos: Vector3, size: Vector2, mat: Material, rot_deg_y: float) -> void:
	var bb_node: Node3D = Node3D.new()
	bb_node.position = pos
	bb_node.rotation_degrees.y = rot_deg_y
	parent.add_child(bb_node)

	# Steel Frame Border
	var frame: MeshInstance3D = MeshInstance3D.new()
	var f_box: BoxMesh = BoxMesh.new()
	f_box.size = Vector3(size.x + 0.8, size.y + 0.8, 0.3)
	frame.mesh = f_box
	frame.material_override = _mat_metal_dark
	bb_node.add_child(frame)

	# Billboard Display Face
	var screen: MeshInstance3D = MeshInstance3D.new()
	var q_mesh: QuadMesh = QuadMesh.new()
	q_mesh.size = size
	screen.mesh = q_mesh
	screen.material_override = mat
	screen.position.z = 0.16
	bb_node.add_child(screen)

	# Catwalk & Floodlight Rig
	var catwalk: MeshInstance3D = MeshInstance3D.new()
	var c_box: BoxMesh = BoxMesh.new()
	c_box.size = Vector3(size.x, 0.12, 1.2)
	catwalk.mesh = c_box
	catwalk.material_override = _mat_metal_steel
	catwalk.position = Vector3(0.0, -size.y * 0.5 - 0.2, 0.6)
	bb_node.add_child(catwalk)


func _add_spire(parent: Node3D, pos: Vector3, height: float) -> void:
	var spire: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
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

	var beacon: MeshInstance3D = MeshInstance3D.new()
	var b_mesh: SphereMesh = SphereMesh.new()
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
	var wt: Node3D = Node3D.new()
	wt.name = "WaterTower"
	wt.position = pos
	parent.add_child(wt)

	# 4-Legged Structural Steel Trestle Legs
	var leg_mesh: BoxMesh = BoxMesh.new()
	leg_mesh.size = Vector3(0.24, 3.2, 0.24)
	for lx in [-1.5, 1.5]:
		for lz in [-1.5, 1.5]:
			var leg: MeshInstance3D = MeshInstance3D.new()
			leg.mesh = leg_mesh
			leg.material_override = _mat_water_tower_iron
			leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			leg.position = Vector3(lx, 1.6, lz)
			wt.add_child(leg)

	# Wood Stave Cedar Water Barrel
	var tank: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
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

	# Black Iron Tension Hoops around the barrel
	var hoop_mesh: CylinderMesh = CylinderMesh.new()
	hoop_mesh.top_radius = 2.43
	hoop_mesh.bottom_radius = 2.43
	hoop_mesh.height = 0.10
	hoop_mesh.radial_segments = 12
	hoop_mesh.rings = 1
	for hy in [3.8, 4.6, 5.4, 6.2]:
		var hoop: MeshInstance3D = MeshInstance3D.new()
		hoop.mesh = hoop_mesh
		hoop.material_override = _mat_water_tower_iron
		hoop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hoop.position.y = hy
		wt.add_child(hoop)

	# Conical Cedar Roof
	var roof: MeshInstance3D = MeshInstance3D.new()
	var cone: CylinderMesh = CylinderMesh.new()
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
	var hvac: Node3D = Node3D.new()
	hvac.name = "HVAC_Chiller"
	hvac.position = pos
	parent.add_child(hvac)

	var box: MeshInstance3D = MeshInstance3D.new()
	var b_mesh: BoxMesh = BoxMesh.new()
	b_mesh.size = size
	box.mesh = b_mesh
	box.material_override = _mat_metal_steel
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	box.position.y = size.y * 0.5
	hvac.add_child(box)

	var fan_mesh: CylinderMesh = CylinderMesh.new()
	fan_mesh.top_radius = 0.9
	fan_mesh.bottom_radius = 0.9
	fan_mesh.height = 0.35
	fan_mesh.radial_segments = 10
	fan_mesh.rings = 1
	var num_fans: int = int(size.x / 2.5)
	for i in range(num_fans):
		var fx: float = -size.x * 0.35 + float(i) * 2.2
		var fan: MeshInstance3D = MeshInstance3D.new()
		fan.mesh = fan_mesh
		fan.material_override = _mat_metal_dark
		fan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fan.position = Vector3(fx, size.y + 0.18, 0.0)
		hvac.add_child(fan)


func _add_elevator_penthouse(parent: Node3D, pos: Vector3, size: Vector3) -> void:
	var ph: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	ph.mesh = box
	ph.material_override = _mat_limestone
	ph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ph.position = pos + Vector3(0.0, size.y * 0.5, 0.0)
	parent.add_child(ph)


func _add_antenna_communications_mast(parent: Node3D, pos: Vector3, height: float) -> void:
	var mast: Node3D = Node3D.new()
	mast.position = pos
	parent.add_child(mast)

	var pole: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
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

	# Microwave Dishes
	var d_mesh: CylinderMesh = CylinderMesh.new()
	d_mesh.top_radius = 0.65
	d_mesh.bottom_radius = 0.65
	d_mesh.height = 0.15
	d_mesh.radial_segments = 10
	d_mesh.rings = 1
	for dy in [height * 0.4, height * 0.7]:
		var dish: MeshInstance3D = MeshInstance3D.new()
		dish.mesh = d_mesh
		dish.material_override = _mat_metal_dark
		dish.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dish.rotation_degrees.x = 90.0
		dish.position = Vector3(0.35, dy, 0.0)
		mast.add_child(dish)

	# Red Flashing Beacon at top
	var beacon: MeshInstance3D = MeshInstance3D.new()
	var b_mesh: SphereMesh = SphereMesh.new()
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
