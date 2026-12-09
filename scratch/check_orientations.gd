@tool
extends SceneTree

func _init() -> void:
	print("Checking weapon orientations...")
	var weapons = [
		"res://demo/assets/models/weapons/carbine.glb",
		"res://demo/assets/models/weapons/pump_shotgun.glb",
		"res://demo/assets/models/weapons/pistol.glb",
		"res://demo/assets/models/weapons/rocket_launcher.glb",
		"res://demo/assets/models/weapons/sniper_rifle.glb"
	]
	
	for w_path in weapons:
		var scene = load(w_path)
		if not scene:
			print("Could not load ", w_path)
			continue
		var inst = scene.instantiate()
		var aabb = _get_combined_aabb(inst)
		print(w_path.get_file(), " -> size: ", aabb.size, " min: ", aabb.position, " max: ", aabb.position + aabb.size)
		inst.free()
	quit()

func _get_combined_aabb(node: Node) -> AABB:
	var total := AABB()
	var first := true
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var curr = stack.pop_back()
		if curr is VisualInstance3D and not (curr is Light3D):
			var b = curr.get_aabb()
			if first:
				total = b
				first = false
			else:
				total = total.merge(b)
		for c in curr.get_children():
			stack.push_back(c)
	return total

