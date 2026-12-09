extends SceneTree

var _frame: int = 0
var _last_usec: int = 0
var _stage_times: Array[float] = []
var _stage_idx: int = 0

func _init() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	change_scene_to_file("res://demo/Sky3DDemo.tscn")
	_last_usec = Time.get_ticks_usec()

func _avg_ms() -> float:
	if _stage_times.is_empty(): return 0.0
	var s := 0.0
	for t in _stage_times: s += t
	return s / float(_stage_times.size())

func _process(delta: float) -> bool:
	_frame += 1
	var now := Time.get_ticks_usec()
	var frame_ms := float(now - _last_usec) / 1000.0
	_last_usec = now

	if _frame > 10:
		_stage_times.append(frame_ms)

	var main = current_scene
	var sky = main.get_node_or_null("Sky3D") if main else null
	var city = main.get_node_or_null("PrimitivesCity") if main else null
	var rp = main.get_node_or_null("ReflectionProbe") if main else null

	if _frame == 45:
		print("Stage 1 [Baseline (vsync off)]: avg_frame=%.2f ms (%.1f FPS) | ProcessMon=%.2f ms | DrawCalls=%d | Objects=%d | Prims=%d" % [
			_avg_ms(), 1000.0 / maxf(0.01, _avg_ms()),
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		])
		_stage_times.clear()
		if rp: rp.update_mode = ReflectionProbe.UPDATE_ONCE
	elif _frame == 75:
		print("Stage 2 [ReflectionProbe UPDATE_ONCE]: avg_frame=%.2f ms (%.1f FPS) | ProcessMon=%.2f ms | DrawCalls=%d | Prims=%d" % [
			_avg_ms(), 1000.0 / maxf(0.01, _avg_ms()),
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		])
		_stage_times.clear()
		if sky and sky.environment: sky.environment.volumetric_fog_enabled = false
	elif _frame == 115:
		print("Stage 3 [+ Volumetric Fog OFF]: avg_frame=%.2f ms (%.1f FPS) | ProcessMon=%.2f ms | DrawCalls=%d | Prims=%d" % [
			_avg_ms(), 1000.0 / maxf(0.01, _avg_ms()),
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		])
		_stage_times.clear()
		root.msaa_3d = Viewport.MSAA_DISABLED
	elif _frame == 155:
		print("Stage 4 [+ MSAA OFF]: avg_frame=%.2f ms (%.1f FPS) | ProcessMon=%.2f ms | DrawCalls=%d | Prims=%d" % [
			_avg_ms(), 1000.0 / maxf(0.01, _avg_ms()),
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		])
		_stage_times.clear()
		if city:
			var lr = city.get_node_or_null("StreetLights")
			if lr:
				for o in lr.find_children("*", "OmniLight3D", true, false): o.visible = false
			var vr = city.get_node_or_null("Vehicles")
			if vr:
				for s in vr.find_children("*", "SpotLight3D", true, false): s.visible = false
	elif _frame == 195:
		print("Stage 5 [+ 184 City Lights OFF]: avg_frame=%.2f ms (%.1f FPS) | ProcessMon=%.2f ms | DrawCalls=%d | Prims=%d" % [
			_avg_ms(), 1000.0 / maxf(0.01, _avg_ms()),
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		])
		_stage_times.clear()
		if sky and sky.environment:
			sky.environment.glow_enabled = false
		if sky:
			sky.fog_enabled = false
	elif _frame == 235:
		print("Stage 6 [+ SkyFog & Glow OFF]: avg_frame=%.2f ms (%.1f FPS) | ProcessMon=%.2f ms | DrawCalls=%d | Prims=%d" % [
			_avg_ms(), 1000.0 / maxf(0.01, _avg_ms()),
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		])
		_stage_times.clear()
		# Check with 12 zombies present
		var gm = main.get_node_or_null("ZombieGameManager")
		if gm:
			while gm._active_zombies.size() < 12:
				gm._spawn_random_zombie()
	elif _frame == 280:
		print("Stage 7 [With 12 active zombies]: avg_frame=%.2f ms (%.1f FPS) | ProcessMon=%.2f ms | PhysicsMon=%.2f ms | DrawCalls=%d | Prims=%d" % [
			_avg_ms(), 1000.0 / maxf(0.01, _avg_ms()),
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		])
		_stage_times.clear()
		# Check scripts time individually
		var audio = main.get_node_or_null("CityAudio")
		if audio: audio.enabled = false
		if city:
			city.set_process(false)
			city.set_physics_process(false)
	elif _frame == 320:
		print("Stage 8 [+ City/Audio scripts disabled]: avg_frame=%.2f ms (%.1f FPS) | ProcessMon=%.2f ms | PhysicsMon=%.2f ms | DrawCalls=%d | Prims=%d" % [
			_avg_ms(), 1000.0 / maxf(0.01, _avg_ms()),
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		])
		quit(0)
		return true
	return false
