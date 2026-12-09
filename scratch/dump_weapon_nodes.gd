@tool
extends SceneTree

func _init() -> void:
	var weapons = [
		"res://demo/assets/models/weapons/carbine.glb",
		"res://demo/assets/models/weapons/pump_shotgun.glb",
		"res://demo/assets/models/weapons/pistol.glb",
		"res://demo/assets/models/weapons/rocket_launcher.glb",
		"res://demo/assets/models/weapons/sniper_rifle.glb"
	]
	
	for w_path in weapons:
		var scene = load(w_path)
		var inst = scene.instantiate()
		print("\n--- ", w_path.get_file(), " ---")
		_dump_nodes(inst, 0)
		inst.free()
	quit()

func _dump_nodes(node: Node, depth: int) -> void:
	var indent = "  ".repeat(depth)
	var extra = ""
	if node is Node3D:
		extra = " pos=" + str(node.position) + " rot=" + str(node.rotation_degrees) + " scale=" + str(node.scale)
	if node is MeshInstance3D and node.mesh:
		var aabb = node.mesh.get_aabb()
		extra += " MESH_AABB: size=" + str(aabb.size) + " min=" + str(aabb.position) + " max=" + str(aabb.position + aabb.size)
	print(indent, node.name, " (", node.get_class(), ")", extra)
	for c in node.get_children():
		_dump_nodes(c, depth + 1)

