extends SceneTree

var frame = 0

func _init() -> void:
	var res = load("res://demo/assets/models/player/Soldier.glb")
	var node = res.instantiate()
	root.add_child(node)
	node.rotation_degrees.y = 0.0
	
	var sk = node.find_child("Skeleton3D", true, false) as Skeleton3D
	var r_attach = BoneAttachment3D.new()
	r_attach.bone_name = "mixamorig_RightHand"
	sk.add_child(r_attach)
	
	var r_arm = sk.find_bone("mixamorig_RightArm")
	var r_forearm = sk.find_bone("mixamorig_RightForeArm")
	
	# Test bringing arm forward and elbow bent:
	# In Mixamo with 0 deg soldier facing -Z:
	# Let's test different Euler angles on r_arm and r_forearm:
	for ax in [-60.0, -30.0, 0.0, 30.0, 60.0]:
		for az in [-60.0, -30.0, 0.0, 30.0, 60.0]:
			var q1 = Quaternion.from_euler(Vector3(deg_to_rad(ax), 0.0, deg_to_rad(az)))
			var q2 = Quaternion.from_euler(Vector3(deg_to_rad(70.0), 0.0, 0.0))
			sk.set_bone_pose_rotation(r_arm, q1)
			sk.set_bone_pose_rotation(r_forearm, q2)
	
	quit(0)
