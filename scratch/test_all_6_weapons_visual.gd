extends SceneTree

var _frame: int = 0
var _player: Node = null
var _cam: Camera3D = null
var _w_idx: int = 0

func _init() -> void:
	change_scene_to_file("res://demo/Sky3DDemo.tscn")

func _process(delta: float) -> bool:
	_frame += 1
	if _frame == 4:
		# Disable volumetric fog / probe always update cleanly during capture if slow
		var main = current_scene
		var sky = main.get_node_or_null("Sky3D")
		if sky:
			sky.current_time = 18.6 # Good sunset/twilight illumination for inspect
		var rp = main.get_node_or_null("ReflectionProbe")
		if rp: rp.update_mode = ReflectionProbe.UPDATE_ONCE
		if sky and sky.environment: sky.environment.volumetric_fog_enabled = false

		var players = get_nodes_in_group("player")
		if players.is_empty():
			printerr("NO PLAYER FOUND!")
			quit(1)
			return true
		_player = players[0]
		# Keep mouse visible / no UI errors
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

		# First capture actual 3rd person game view
	if _frame == 8:
		root.get_texture().get_image().save_png("C:/Users/user/.gemini/antigravity/brain/bfff2e32-5886-4215-bb70-a7a692f69523/scratch/v2_3rdperson.png")
		_cam = Camera3D.new()
		_cam.fov = 50.0
		_player.add_child(_cam)
		_cam.current = true
		# Add subtle fill light on inspect camera so we clearly see hands & weapon details
		var fill := OmniLight3D.new()
		fill.light_energy = 1.6
		fill.omni_range = 6.0
		_cam.add_child(fill)

	# Cycle through all 6 weapons, capture front-right 3/4 view AND left-side view
	var start_f := 12
	var step := 6
	for idx in range(6):
		var f_switch := start_f + idx * step
		var f_cap_r := f_switch + 3
		var f_cap_l := f_switch + 5
		if _frame == f_switch:
			_player._switch_weapon(idx)
			# Front-right 3/4 view
			_cam.global_position = _player.global_position + Vector3(0.95, 1.50, -1.05)
			_cam.look_at(_player.global_position + Vector3(0.05, 1.28, -0.20), Vector3.UP)
		elif _frame == f_cap_r:
			var spec: Dictionary = _player._get_weapon_hold_spec()
			var r_target: Vector3 = _player._gun_anchor.to_global(spec["r_grip"])
			var l_target: Vector3 = _player._gun_anchor.to_global(spec["l_grip"])
			var r_hand: Vector3 = _player._right_hand_attach.global_position
			var l_hand: Vector3 = _player._left_hand_attach.global_position
			print("Weapon %d (%s): R_err=%.4f m | L_err=%.4f m" % [
				idx, _player._weapons[idx].name, r_hand.distance_to(r_target), l_hand.distance_to(l_target)
			])
			root.get_texture().get_image().save_png("C:/Users/user/.gemini/antigravity/brain/bfff2e32-5886-4215-bb70-a7a692f69523/scratch/v2_w%d_right.png" % idx)
			# Move cam to front-left 3/4 view to inspect left support hand
			_cam.global_position = _player.global_position + Vector3(-0.95, 1.48, -1.05)
			_cam.look_at(_player.global_position + Vector3(0.05, 1.28, -0.20), Vector3.UP)
		elif _frame == f_cap_l:
			root.get_texture().get_image().save_png("C:/Users/user/.gemini/antigravity/brain/bfff2e32-5886-4215-bb70-a7a692f69523/scratch/v2_w%d_left.png" % idx)

	if _frame == start_f + 6 * step + 2:
		print("=== VISUAL TEST COMPLETE ===")
		quit(0)
		return true
	return false
