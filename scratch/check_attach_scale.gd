extends SceneTree

func _init() -> void:
	var res = load("res://demo/assets/models/player/Soldier.glb")
	var soldier = res.instantiate()
	root.add_child(soldier)
	soldier.rotation_degrees.y = 0.0
	
	var sk = soldier.find_child("Skeleton3D", true, false) as Skeleton3D
	var ap = soldier.find_child("AnimationPlayer", true, false) as AnimationPlayer
	
	var attach = BoneAttachment3D.new()
	attach.name = "RightHandAttach"
	attach.bone_name = "mixamorig_RightHand"
	sk.add_child(attach)
	
	print("Character node scale: ", soldier.find_child("Character", true, false).scale)
	print("Attach scale: ", attach.scale)
	print("Attach global scale: ", attach.global_transform.basis.get_scale())
	
	quit(0)
