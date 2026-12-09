extends MainLoop

func _process(delta: float) -> bool:
	var f = FileAccess.open("C:/Users/user/Documents/ne-trogat-tut-idet-project/scratch/test_out.txt", FileAccess.WRITE)
	if f != null:
		f.store_line("SUCCESS FILE OPENED")
		for path in [
			"res://demo/assets/textures/billboards/billboard_google_pixel.png",
			"res://demo/assets/textures/billboards/billboard_google_search.png",
			"res://demo/assets/textures/billboards/billboard_google_gemini_vert.png",
			"res://demo/assets/textures/billboards/billboard_coca_cola.png",
			"res://demo/assets/textures/billboards/billboard_coca_cola_vert.png",
			"res://demo/assets/textures/billboards/billboard_nasdaq.png",
			"res://demo/assets/textures/billboards/billboard_broadway.png",
			"res://demo/assets/textures/billboards/billboard_nike.png"
		]:
			var res = load(path)
			f.store_line("Path: " + path + " -> Loaded: " + str(res != null))
		var sh = load("res://demo/assets/shaders/real_billboard.gdshader")
		f.store_line("Shader Loaded: " + str(sh != null))
		f.close()
	return true
