extends SceneTree

func _init() -> void:
	var res = load("res://demo/assets/models/player/Soldier.glb")
	var node = res.instantiate()
	root.add_child(node)
	node.rotation_degrees.y = 0.0
	
	var sk = node.find_child("Skeleton3D", true, false) as Skeleton3D
	var ap = node.find_child("AnimationPlayer", true, false) as AnimationPlayer
	
	var r_attach = BoneAttachment3D.new()
	r_attach.name = "RightHandAttach"
	r_attach.bone_name = "mixamorig_RightHand"
	sk.add_child(r_attach)
	
	ap.play("Idle")
	# Run a few frames to evaluate
	for i in range(5):
		ap.advance(0.05)
	
	print("RightHandAttach global pos: ", r_attach.global_position)
	print("RightHandAttach global rot deg: ", r_attach.global_rotation_degrees)
	print("RightHandAttach basis X: ", r_attach.global_transform.basis.x)
	print("RightHandAttach basis Y: ", r_attach.global_transform.basis.y)
	print("RightHandAttach basis Z: ", r_attach.global_transform.basis.z)
	quit(0)
