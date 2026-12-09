extends SceneTree

func _init() -> void:
	var res = load("res://demo/assets/models/player/Soldier.glb")
	var node = res.instantiate()
	root.add_child(node)
	node.rotation_degrees.y = 0.0
	var sk = node.find_child("Skeleton3D", true, false) as Skeleton3D
	var ap = node.find_child("AnimationPlayer", true, false) as AnimationPlayer
	
	var r_hand = sk.find_bone("mixamorig_RightHand")
	var l_hand = sk.find_bone("mixamorig_LeftHand")
	
	print("Rest pose RHand: ", sk.get_bone_rest(r_hand))
	print("Rest pose LHand: ", sk.get_bone_rest(l_hand))
	
	ap.play("Idle")
	ap.advance(0.1)
	
	var r_attach = BoneAttachment3D.new()
	r_attach.bone_name = "mixamorig_RightHand"
	sk.add_child(r_attach)
	
	ap.advance(0.1)
	print("R_attach global pos: ", r_attach.global_position)
	print("R_attach global rot degrees: ", r_attach.global_rotation_degrees)
	print("R_attach forward (-Z): ", -r_attach.global_transform.basis.z)
	
	quit(0)
