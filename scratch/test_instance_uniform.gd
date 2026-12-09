extends SceneTree

func _init() -> void:
	var shader = Shader.new()
	shader.code = """
	shader_type spatial;
	instance uniform float flash_intensity : hint_range(0.0, 5.0) = 0.0;
	void fragment() {
		ALBEDO = vec3(flash_intensity);
	}
	"""
	var mat = ShaderMaterial.new()
	mat.shader = shader
	
	var mi = MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	mi.material_override = mat
	root.add_child(mi)
	
	mi.set_instance_shader_parameter("flash_intensity", 2.0)
	var val = mi.get_instance_shader_parameter("flash_intensity")
	print("Instance shader parameter test: val = ", val)
	quit(0)
