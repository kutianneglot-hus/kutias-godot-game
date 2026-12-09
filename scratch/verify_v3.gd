extends SceneTree

const SHOT_DIR = "C:/Users/user/.gemini/antigravity/brain/bfff2e32-5886-4215-bb70-a7a692f69523/scratch/"

var _frame: int = 0
var _times: Array[float] = []
var _last_usec: int = 0
var _log_lines: Array[String] = []
var _player: Node = null
var _cam: Camera3D = null

func _init() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	change_scene_to_file("res://demo/Sky3DDemo.tscn")

func _log(s: String) -> void:
	print(s)
	_log_lines.append(s)

func _save_logs() -> void:
	var f := FileAccess.open(SHOT_DIR + "v3_report.txt", FileAccess.WRITE)
	if f:
		f.store_string("\n".join(_log_lines))
		f.close()

func _process(delta: float) -> bool:
	_frame += 1
	var now := Time.get_ticks_usec()
	if _last_usec > 0 and _frame >= 20 and _frame <= 65:
		_times.append(float(now - _last_usec) / 1000.0)
	_last_usec = now

	if _frame == 66:
		var sum_ms := 0.0
		var max_ms := 0.0
		for t in _times:
			sum_ms += t
			if t > max_ms: max_ms = t
		var avg_ms := sum_ms / maxf(1.0, float(_times.size()))
		var dc := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var prim := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		var objs := Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		var vid_mb := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0)
		var proc_ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		var phys_ms := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		_log("PERF_BASELINE avg_ms=%.2f fps=%.1f max_ms=%.2f dc=%d prim=%d objs=%d vid_mb=%.1f proc_ms=%.2f phys_ms=%.2f" % [
			avg_ms, 1000.0 / maxf(avg_ms, 0.01), max_ms, dc, prim, objs, vid_mb, proc_ms, phys_ms
		])
		var players := get_nodes_in_group("player")
		if players.size() > 0:
			_player = players[0]
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		root.get_texture().get_image().save_png(SHOT_DIR + "v3_spawn.png")

		var city := current_scene.get_node_or_null("PrimitivesCity")
		if city:
			for sub in ["Skyscrapers", "StreetsAndSidewalks", "CentralPark", "Props", "ParkedCars", "StreetLights", "TrafficLights", "CityBuildingColliders", "Vehicles", "Pedestrians", "SteamPuffs"]:
				var n := city.get_node_or_null(sub)
				_log("  city.%s = %d" % [sub, n.get_child_count() if n else -1])

	# Look down at road to test road rendering FPS & visual
	if _frame == 70 and _player:
		var pivot := _player.get_node_or_null("CameraPivot")
		if pivot: pivot.rotation.x = -0.35
	if _frame >= 72 and _frame <= 91:
		if _frame == 72: _times.clear()
		else:
			pass
	if _frame == 92 and _player:
		root.get_texture().get_image().save_png(SHOT_DIR + "v3_road.png")
		_cam = Camera3D.new()
		_cam.fov = 48.0
		_player.add_child(_cam)
		_cam.current = true
		var fill := OmniLight3D.new()
		fill.light_energy = 1.8
		fill.omni_range = 6.0
		_cam.add_child(fill)

	# Capture 6 weapons with curled fingers
	var start_f := 96
	var step := 6
	for idx in range(6):
		var f_sw := start_f + idx * step
		var f_r := f_sw + 3
		var f_l := f_sw + 5
		if _frame == f_sw and _player:
			_player._switch_weapon(idx)
			_cam.global_position = _player.global_position + Vector3(0.85, 1.48, -0.95)
			_cam.look_at(_player.global_position + Vector3(0.05, 1.28, -0.18), Vector3.UP)
		elif _frame == f_r and _player:
			root.get_texture().get_image().save_png(SHOT_DIR + "v3_w%d_right.png" % idx)
			_cam.global_position = _player.global_position + Vector3(-0.90, 1.48, -0.80)
			_cam.look_at(_player.global_position + Vector3(0.02, 1.28, -0.18), Vector3.UP)
		elif _frame == f_l and _player:
			root.get_texture().get_image().save_png(SHOT_DIR + "v3_w%d_left.png" % idx)

	if _frame == start_f + 6 * step + 2:
		_log("DONE_V3")
		_save_logs()
		quit()
		return true
	return false
