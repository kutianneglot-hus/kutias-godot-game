extends SceneTree

func _init() -> void:
	var res = load("res://demo/assets/models/player/Soldier.glb")
	var node = res.instantiate()
	root.add_child(node)
	node.rotation_degrees.y = 0.0
	
	var sk = node.find_child("Skeleton3D", true, false) as Skeleton3D
	var char_node = node.find_child("Character", true, false) as Node3D
	
	var r_hand = sk.find_bone("mixamorig_RightHand")
	var hand_rest = sk.get_bone_rest(r_hand)
	var hand_g_rest = sk.get_bone_global_rest(r_hand)
	
	# Character transform is rot=(-90,0,0), scale=0.01
	var hand_in_soldier_basis = char_node.transform.basis * hand_g_rest.basis
	print("Hand rest basis in Soldier space:")
	print("  X: ", hand_in_soldier_basis.x)
	print("  Y: ", hand_in_soldier_basis.y)
	print("  Z: ", hand_in_soldier_basis.z)
	
	# We want weapon's local -Z (barrel forward) to align with soldier's -Z (forward)
	# and weapon's local +Y (top of gun) to align with soldier's +Y (up)!
	# That means weapon basis in soldier space should be Identity!
	# Since weapon_in_soldier = hand_in_soldier * weapon_in_hand
	# weapon_in_hand = hand_in_soldier.inverse()
	var needed_rot = hand_in_soldier_basis.inverse()
	print("Needed local weapon basis Euler degrees: ", needed_rot.get_euler() * (180.0 / PI))
	quit(0)
