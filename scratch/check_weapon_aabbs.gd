extends SceneTree

func _init() -> void:
	var weapons = [
		{"name": "carbine", "path": "res://demo/assets/models/weapons/carbine.glb"},
		{"name": "pump_shotgun", "path": "res://demo/assets/models/weapons/pump_shotgun.glb"},
		{"name": "pistol", "path": "res://demo/assets/models/weapons/pistol.glb"},
		{"name": "rocket_launcher", "path": "res://demo/assets/models/weapons/rocket_launcher.glb"},
		{"name": "sniper_rifle", "path": "res://demo/assets/models/weapons/sniper_rifle.glb"},
	]
	
	for w in weapons:
		var res = load(w.path)
		var inst = res.instantiate()
		root.add_child(inst)
		var aabb = AABB()
		var first = true
		for mi in inst.find_children("*", "MeshInstance3D"):
			var m = mi as MeshInstance3D
			if m.mesh:
				var m_aabb = m.global_transform * m.mesh.get_aabb()
				if first:
					aabb = m_aabb
					first = false
				else:
					aabb = aabb.merge(m_aabb)
		print(w.name, ": AABB min=", aabb.position, " max=", aabb.end, " center=", aabb.get_center())
		inst.queue_free()
		
	quit(0)
