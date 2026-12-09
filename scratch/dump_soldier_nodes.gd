extends SceneTree

func _init() -> void:
	var soldier_res = load("res://demo/assets/models/player/Soldier.glb")
	var soldier = soldier_res.instantiate()
	root.add_child(soldier)
	_dump(soldier, 0)
	quit(0)

func _dump(node: Node, depth: int) -> void:
	var indent = "  ".repeat(depth)
	var extra = ""
	if node is Node3D:
		extra = " pos=" + str(node.position) + " rot=" + str(node.rotation_degrees) + " scale=" + str(node.scale) + " GLOBAL_POS=" + str(node.global_position)
	print(indent, node.name, " (", node.get_class(), ")", extra)
	for c in node.get_children():
		_dump(c, depth + 1)

