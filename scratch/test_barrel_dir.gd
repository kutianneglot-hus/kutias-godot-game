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
		root.add_child(inst)
		# In carbine, muzzle is at child local +X. Let's find forward direction of the child in root space:
		var child = inst.get_child(0) as Node3D
		var forward_in_root = child.transform.basis * Vector3(1, 0, 0)
		print(w_path.get_file(), " muzzle dir in root space: ", forward_in_root)
		inst.queue_free()
	quit()

