extends SceneTree

var _frame: int = 0
var _times: Array[float] = []
var _last_usec: int = 0
var _phase: int = 0

func _init() -> void:
	print("=== DIAGNOSTIC START ===")
	var err := change_scene_to_file("res://demo/Sky3DDemo.tscn")
	print("change_scene_to_file err: ", err)
	_last_usec = Time.get_ticks_usec()

func _count_nodes_and_types(node: Node, stats: Dictionary) -> void:
	stats["total"] = stats.get("total", 0) + 1
	var cls: String = node.get_class()
	stats["cls_" + cls] = stats.get("cls_" + cls, 0) + 1
	for c in node.get_children():
		_count_nodes_and_types(c, stats)

func _inspect_node_hierarchy(n: Node, indent: String = "") -> void:
	var extra: String = ""
	if n is Node3D:
		var n3 := n as Node3D
		extra = " pos=%s rot_deg=%s scale=%s" % [n3.position, n3.rotation_degrees, n3.scale]
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh:
			extra += " aabb=%s" % [mi.mesh.get_aabb()]
	print(indent, n.name, " (", n.get_class(), ")", extra)
	for c in n.get_children():
		_inspect_node_hierarchy(c, indent + "  ")

func _process(delta: float) -> bool:
	_frame += 1
	var now_usec := Time.get_ticks_usec()
	var dt_ms: float = float(now_usec - _last_usec) / 1000.0
	_last_usec = now_usec
	if _frame > 3:
		_times.append(dt_ms)

	if _frame == 5:
		print("\n--- PERFORMANCE METRICS (Frame 5) ---")
		print("FPS: ", Performance.get_monitor(Performance.TIME_FPS))
		print("Process ms: ", Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		print("Physics Process ms: ", Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		print("Objects: ", Performance.get_monitor(Performance.OBJECT_COUNT))
		print("Nodes: ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		print("Orphan Nodes: ", Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		print("Render Total Objects in Frame: ", Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
		print("Render Total Primitives in Frame: ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		print("Render Total Draw Calls in Frame: ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		print("Video Mem Used MB: ", Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0))

		var main = current_scene
		if main:
			var city = main.get_node_or_null("PrimitivesCity")
			if city:
				var cstats := {}
				_count_nodes_and_types(city, cstats)
				print("\n--- CITY NODE STATS ---")
				for k in cstats.keys():
					print("  ", k, ": ", cstats[k])
				for sub in city.get_children():
					var sstats := {}
					_count_nodes_and_types(sub, sstats)
					print("  Subtree ", sub.name, ": total=", sstats.get("total", 0), " Mesh=", sstats.get("cls_MeshInstance3D", 0), " Omni=", sstats.get("cls_OmniLight3D", 0), " Spot=", sstats.get("cls_SpotLight3D", 0))

		var players = get_nodes_in_group("player")
		if players.size() > 0:
			var p = players[0]
			print("\n--- PLAYER & WEAPON DIAGNOSTICS ---")
			print("Player pos: ", p.global_position, " rot_deg: ", p.rotation_degrees)
			print("CharacterMesh pos: ", p._character_mesh.global_position, " rot_deg: ", p._character_mesh.rotation_degrees)
			print("Soldier node rot_deg: ", p._soldier_node.rotation_degrees, " scale: ", p._soldier_node.scale)
			if p._skeleton:
				print("Skeleton scale: ", p._skeleton.scale, " global scale: ", p._skeleton.global_transform.basis.get_scale())
				var bones := ["mixamorig_Spine1", "mixamorig_RightShoulder", "mixamorig_RightArm", "mixamorig_RightForeArm", "mixamorig_RightHand", "mixamorig_LeftShoulder", "mixamorig_LeftArm", "mixamorig_LeftForeArm", "mixamorig_LeftHand"]
				for bname in bones:
					var bi: int = p._skeleton.find_bone(bname)
					if bi >= 0:
						var gp: Transform3D = p._skeleton.global_transform * p._skeleton.get_bone_global_pose(bi)
						print("  Bone ", bname, " global pos: ", gp.origin, " basis_x=", gp.basis.x.normalized(), " basis_y=", gp.basis.y.normalized(), " basis_z=", gp.basis.z.normalized())
			print("RightHandAttach global pos: ", p._right_hand_attach.global_position)
			print("GunAnchor global pos: ", p._gun_anchor.global_position)
			print("GunAnchor basis -Z (aim dir): ", -p._gun_anchor.global_transform.basis.z)
			print("GunAnchor basis +Y (up dir): ", p._gun_anchor.global_transform.basis.y)
			print("GunAnchor basis +X (right dir): ", p._gun_anchor.global_transform.basis.x)

			print("\n--- WEAPON MODELS HIERARCHY & WORLD AABB ---")
			for w_idx in range(6):
				p._switch_weapon(w_idx)
				# Inspect child hierarchy
				print("Weapon ", w_idx, " (", p._weapons[w_idx].name, "):")
				for ch in p._gun_anchor.get_children():
					if not ch.is_queued_for_deletion():
						_inspect_node_hierarchy(ch, "  ")

	if _frame == 8:
		# Save screenshot of current view AND create a close-up camera for the player hands/gun!
		var vp: Viewport = root
		var players = get_nodes_in_group("player")
		if players.size() > 0:
			var p = players[0]
			# First capture 3rd-person game camera view
			var img1: Image = vp.get_texture().get_image()
			if img1:
				img1.save_png("C:/Users/user/.gemini/antigravity/brain/bfff2e32-5886-4215-bb70-a7a692f69523/scratch/shot_3rdperson.png")
				print("Saved shot_3rdperson.png")

			# Capture close-up from Right Side + Front-Right to see how hands hold weapon
			var cam := Camera3D.new()
			cam.fov = 55.0
			p.add_child(cam)
			cam.current = true
			cam.global_position = p.global_position + Vector3(1.4, 1.45, -1.2)
			cam.look_at(p.global_position + Vector3(0.0, 1.25, -0.15), Vector3.UP)
	if _frame == 11:
		var vp: Viewport = root
		var img2: Image = vp.get_texture().get_image()
		if img2:
			img2.save_png("C:/Users/user/.gemini/antigravity/brain/bfff2e32-5886-4215-bb70-a7a692f69523/scratch/shot_closeup_right.png")
			print("Saved shot_closeup_right.png")
		var players = get_nodes_in_group("player")
		if players.size() > 0:
			var p = players[0]
			var cam = vp.get_camera_3d()
			cam.global_position = p.global_position + Vector3(-1.3, 1.5, -1.2)
			cam.look_at(p.global_position + Vector3(0.0, 1.25, -0.15), Vector3.UP)
	if _frame == 14:
		var vp: Viewport = root
		var img3: Image = vp.get_texture().get_image()
		if img3:
			img3.save_png("C:/Users/user/.gemini/antigravity/brain/bfff2e32-5886-4215-bb70-a7a692f69523/scratch/shot_closeup_left.png")
			print("Saved shot_closeup_left.png")
		# Switch to Pistol, Shotgun, RPG, Minigun too? Let's do Minigun & RPG & Rifle
		var players = get_nodes_in_group("player")
		if players.size() > 0:
			var p = players[0]
			p._switch_weapon(0) # RIFLE
			var cam = vp.get_camera_3d()
			cam.global_position = p.global_position + Vector3(1.1, 1.5, -1.0)
			cam.look_at(p.global_position + Vector3(0.0, 1.25, -0.15), Vector3.UP)
	if _frame == 18:
		var vp: Viewport = root
		var img4: Image = vp.get_texture().get_image()
		if img4:
			img4.save_png("C:/Users/user/.gemini/antigravity/brain/bfff2e32-5886-4215-bb70-a7a692f69523/scratch/shot_rifle_right.png")
			print("Saved shot_rifle_right.png")
		var players = get_nodes_in_group("player")
		if players.size() > 0:
			var p = players[0]
			p._switch_weapon(3) # RPG
	if _frame == 22:
		var vp: Viewport = root
		var img5: Image = vp.get_texture().get_image()
		if img5:
			img5.save_png("C:/Users/user/.gemini/antigravity/brain/bfff2e32-5886-4215-bb70-a7a692f69523/scratch/shot_rpg_right.png")
			print("Saved shot_rpg_right.png")

	if _frame == 45:
		print("\n--- PERFORMANCE METRICS (Frame 45) ---")
		print("FPS: ", Performance.get_monitor(Performance.TIME_FPS))
		print("Process ms: ", Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		print("Physics Process ms: ", Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		print("Render Total Objects: ", Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
		print("Render Total Primitives: ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		print("Render Total Draw Calls: ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var sum: float = 0.0
		for t in _times: sum += t
		if _times.size() > 0:
			print("Avg real frame time ms: ", sum / float(_times.size()))
		quit(0)
		return true
	return false
