extends SceneTree

var _frame: int = 0
var _main: Node = null

func _init() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	change_scene_to_file("res://demo/Sky3DDemo.tscn")

func _process(delta: float) -> bool:
	_frame += 1
	if _frame == 15:
		_main = current_scene
		var sky = _main.get_node_or_null("Sky3D")
		var rp = _main.get_node_or_null("ReflectionProbe")
		if rp: rp.update_mode = ReflectionProbe.UPDATE_ONCE
		if sky and sky.environment: sky.environment.volumetric_fog_enabled = false

	if _frame == 25:
		_profile_scripts()
		_profile_city_draw_costs()

	if _frame == 60:
		# Now test disabling each script one by one while watching frame time!
		quit(0)
		return true
	return false

func _profile_scripts() -> void:
	print("\n--- CPU TIMING PER SUBSYSTEM ---")
	var audio = _main.get_node_or_null("CityAudio")
	var city = _main.get_node_or_null("PrimitivesCity")
	var gm = _main.get_node_or_null("ZombieGameManager")
	var sky = _main.get_node_or_null("Sky3D")
	var synth = gm.get_node_or_null("ZombieSoundSynth") if gm else null

	# Measure direct calls
	if audio and audio.has_method("_process"):
		var t0 := Time.get_ticks_usec()
		for i in 10: audio._process(0.016)
		print("CityAudio._process x10: ", float(Time.get_ticks_usec() - t0) / 1000.0, " ms")
	if synth and synth.has_method("_process"):
		var t0 := Time.get_ticks_usec()
		for i in 10: synth._process(0.016)
		print("ZombieSoundSynth._process x10: ", float(Time.get_ticks_usec() - t0) / 1000.0, " ms")
	if city:
		var t0 := Time.get_ticks_usec()
		city._process(0.016)
		print("NewYorkCity._process x1: ", float(Time.get_ticks_usec() - t0) / 1000.0, " ms")
		t0 = Time.get_ticks_usec()
		city._physics_process(0.016)
		print("NewYorkCity._physics_process x1: ", float(Time.get_ticks_usec() - t0) / 1000.0, " ms")
	if gm:
		var t0 := Time.get_ticks_usec()
		gm._process(0.016)
		print("ZombieGameManager._process x1: ", float(Time.get_ticks_usec() - t0) / 1000.0, " ms")

	print("Total Process monitor: ", Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, " ms")
	print("Total Physics monitor: ", Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, " ms")

func _profile_city_draw_costs() -> void:
	print("\n--- DRAW CALL & PRIMITIVE BREAKDOWN ---")
	var city = _main.get_node_or_null("PrimitivesCity")
	if not city: return
	for child in city.get_children():
		var meshes := child.find_children("*", "MeshInstance3D", true, false)
		var cyl_count := 0
		var sph_count := 0
		var box_count := 0
		var quad_count := 0
		var plane_count := 0
		for m in meshes:
			var mi := m as MeshInstance3D
			if mi.mesh is CylinderMesh: cyl_count += 1
			elif mi.mesh is SphereMesh: sph_count += 1
			elif mi.mesh is BoxMesh: box_count += 1
			elif mi.mesh is QuadMesh: quad_count += 1
			elif mi.mesh is PlaneMesh: plane_count += 1
		print("  %s: total_meshes=%d (Box=%d, Cyl=%d, Sphere=%d, Quad=%d, Plane=%d)" % [
			child.name, meshes.size(), box_count, cyl_count, sph_count, quad_count, plane_count
		])
