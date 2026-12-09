extends SceneTree

func _init() -> void:
	var shader = load("res://demo/assets/shaders/zombie_undead.gdshader") as Shader
	if shader:
		print("Zombie shader compiled successfully!")
		var mat = ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("albedo_texture", load("res://demo/assets/models/zombie/zombie_MAT_baseColor.jpeg"))
		print("Shader material setup success!")
	else:
		printerr("Failed to load zombie shader!")
	quit(0)
