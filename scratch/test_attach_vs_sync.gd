extends SceneTree

var frame = 0
var soldier = null
var gun = null
var attach = null

func _init() -> void:
	var soldier_res = load("res://demo/assets/models/player/Soldier.glb")
	soldier = soldier_res.instantiate()
	root.add_child(soldier)
	soldier.rotation_degrees.y = 0.0
	
	var sk = soldier.find_child("Skeleton3D", true, false) as Skeleton3D
	attach = BoneAttachment3D.new()
	attach.bone_name = "mixamorig_RightHand"
	sk.add_child(attach)
	
	var gun_res = load("res://demo/assets/models/weapons/carbine.glb")
	gun = gun_res.instantiate()
	attach.add_child(gun)

func _process(delta: float) -> bool:
	frame += 1
	if frame == 3:
		print("--- Frame 3 Inside Tree ---")
		print("Gun global scale: ", gun.global_transform.basis.get_scale())
		print("Attach global scale: ", attach.global_transform.basis.get_scale())
		print("Attach global pos: ", attach.global_position)
		print("Attach basis x: ", attach.global_transform.basis.x)
		print("Attach basis y: ", attach.global_transform.basis.y)
		print("Attach basis z: ", attach.global_transform.basis.z)
		quit(0)
		return true
	return false
