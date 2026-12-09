extends SceneTree

func _init() -> void:
	var res = load("res://demo/assets/models/zombie/scene.gltf")
	var node = res.instantiate()
	root.add_child(node)
	_dump(node)
	quit(0)

func _dump(node: Node) -> void:
	if node is MeshInstance3D:
		print("MeshInstance3D: ", node.name)
		if node.mesh:
			for s in range(node.mesh.get_surface_count()):
				var mat = node.mesh.surface_get_material(s)
				print("  surface ", s, " mat: ", mat, " class: ", (mat.get_class() if mat else "null"))
				if mat is StandardMaterial3D:
					print("    albedo_color: ", mat.albedo_color, " texture: ", mat.albedo_texture)
	for c in node.get_children():
		_dump(c)
