extends SceneTree

func _init() -> void:
	var res = load("res://demo/assets/models/player/Soldier.glb")
	var node = res.instantiate()
	root.add_child(node)
	node.rotation_degrees.y = 0.0
	
	var sk = node.find_child("Skeleton3D", true, false) as Skeleton3D
	var char_node = node.find_child("Character", true, false) as Node3D
	var ap = node.find_child("AnimationPlayer", true, false) as AnimationPlayer
	
	var r_hand = sk.find_bone("mixamorig_RightHand")
	
	ap.play("Idle")
	ap.advance(0.1)
	
	var bone_g_pose = sk.get_bone_global_pose(r_hand)
	var hand_in_soldier = char_node.transform * bone_g_pose
	print("Hand position in Soldier space: ", hand_in_soldier.origin)
	print("Hand forward (-Z) in Soldier space: ", -hand_in_soldier.basis.z)
	print("Hand up (+Y) in Soldier space: ", hand_in_soldier.basis.y)
	print("Hand right (+X) in Soldier space: ", hand_in_soldier.basis.x)
	quit(0)
