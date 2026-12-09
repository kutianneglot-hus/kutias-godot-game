extends SceneTree

var frame = 0
var node = null
var sk = null
var r_attach = null
var r_arm = -1
var r_forearm = -1

func _init() -> void:
	var res = load("res://demo/assets/models/player/Soldier.glb")
	node = res.instantiate()
	root.add_child(node)
	node.rotation_degrees.y = 0.0
	
	sk = node.find_child("Skeleton3D", true, false) as Skeleton3D
	r_attach = BoneAttachment3D.new()
	r_attach.bone_name = "mixamorig_RightHand"
	sk.add_child(r_attach)
	
	r_arm = sk.find_bone("mixamorig_RightArm")
	r_forearm = sk.find_bone("mixamorig_RightForeArm")

func _process(delta: float) -> bool:
	frame += 1
	var target = Vector3(0.28, 1.25, -0.30)
	var tests = [
		Vector3(-55.0, 45.0, 45.0),
		Vector3(-65.0, 50.0, 35.0),
		Vector3(-70.0, 55.0, 30.0),
		Vector3(-60.0, 60.0, 20.0),
		Vector3(-45.0, 65.0, 15.0),
		Vector3(-75.0, 45.0, 40.0)
	]
	
	if frame <= tests.size():
		var t = tests[frame - 1]
		var q_arm = Quaternion.from_euler(Vector3(deg_to_rad(t.x), deg_to_rad(t.y), deg_to_rad(t.z)))
		var q_fore = Quaternion.from_euler(Vector3(deg_to_rad(85.0), deg_to_rad(10.0), 0.0))
		sk.set_bone_pose_rotation(r_arm, q_arm)
		sk.set_bone_pose_rotation(r_forearm, q_fore)
	elif frame == tests.size() + 1:
		# Just evaluate
		pass
	elif frame > tests.size() + 1:
		quit(0)
		return true
	
	if frame > 1 and frame <= tests.size() + 1:
		var last_t = tests[frame - 2]
		print("Test ", last_t, " -> RHand pos: ", r_attach.global_position, " dist to target: ", r_attach.global_position.distance_to(target))
	return false
