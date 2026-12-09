extends SceneTree

var _frame: int = 0
var _main: Node = null

func _init() -> void:
	change_scene_to_file("res://demo/Sky3DDemo.tscn")

func _measure_step(label: String) -> int:
	return Time.get_ticks_usec()

func _process(delta: float) -> bool:
	_frame += 1
	if _frame == 20:
		_main = current_scene
		print("=== BOTTLENECK BENCHMARK START (Baseline) ===")
		_print_perf("Baseline")

		# Measure ReflectionProbe impact
		var rp = _main.get_node_or_null("ReflectionProbe")
		if rp:
			print("ReflectionProbe update_mode was: ", rp.update_mode, " size=", rp.size)
			rp.update_mode = ReflectionProbe.UPDATE_ONCE
	if _frame == 40:
		_print_perf("After ReflectionProbe UPDATE_ONCE")
		# Disable Volumetric Fog
		var sky = _main.get_node_or_null("Sky3D")
		if sky and sky.environment:
			print("Volumetric fog was: ", sky.environment.volumetric_fog_enabled, " glow=", sky.environment.glow_enabled)
			sky.environment.volumetric_fog_enabled = false
	if _frame == 60:
		_print_perf("After volumetric_fog = false")
		# Hide the 184 city lights (100 Omni + 84 Spot)
		var city = _main.get_node_or_null("PrimitivesCity")
		if city:
			var lr = city.get_node_or_null("StreetLights")
			if lr:
				for o in lr.find_children("*", "OmniLight3D", true, false):
					o.visible = false
			var vr = city.get_node_or_null("Vehicles")
			if vr:
				for s in vr.find_children("*", "SpotLight3D", true, false):
					s.visible = false
	if _frame == 80:
		_print_perf("After hiding 184 city dynamic lights")
		# Disable MSAA
		root.msaa_3d = Viewport.MSAA_DISABLED
	if _frame == 100:
		_print_perf("After MSAA disabled")
		# Test hiding Vehicles / Skyscrapers / Roads / SkyDome fog
		var sky = _main.get_node_or_null("Sky3D")
		if sky:
			sky.fog_enabled = false
	if _frame == 120:
		_print_perf("After Sky3D fog_enabled = false")
		var city = _main.get_node_or_null("PrimitivesCity")
		if city:
			city.set_process(false)
			city.set_physics_process(false)
	if _frame == 140:
		_print_perf("After city set_process/physics(false)")
		quit(0)
		return true
	return false

func _print_perf(label: String) -> void:
	print("[%s] FPS=%.1f | Process=%.2fms | Physics=%.2fms | DrawCalls=%d | Objects=%d | Prims=%d" % [
		label,
		Performance.get_monitor(Performance.TIME_FPS),
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	])
