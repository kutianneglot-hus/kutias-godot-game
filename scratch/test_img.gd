extends MainLoop

func _process(delta: float) -> bool:
	var path := "res://demo/assets/textures/billboards/billboard_google_pixel.png"
	var global_path := ProjectSettings.globalize_path(path)
	var f = FileAccess.open("C:/Users/user/Documents/ne-trogat-tut-idet-project/scratch/test_out.txt", FileAccess.WRITE)
	if f:
		f.store_line("Global path: " + global_path)
		var img := Image.load_from_file(global_path)
		if img:
			f.store_line("SUCCESS Image loaded! Size: " + str(img.get_size()))
			var tex := ImageTexture.create_from_image(img)
			f.store_line("SUCCESS ImageTexture created: " + str(tex != null))
		else:
			f.store_line("FAILED to load image!")
		f.close()
	return true
