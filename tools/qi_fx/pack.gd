extends SceneTree
## Godot --headless --path <project> --script res://tools/qi_fx/pack.gd -- tide|gentle <draft>
## One seekable Zstd block per frame. Straight alpha BC3 is ready for desktop GPUs.
func _initialize():
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["tide", "gentle"]:
		push_error("Expected tide|gentle and the absolute path to the PNG master.")
		quit(2)
		return
	var tide := args[0] == "tide"
	var crop := Rect2i(0, 0, 1024, 640) if tide else Rect2i(200, 224, 640, 352)
	var ticks := range(96, 360, 2) if tide else range(60)
	var file := "res://assets/art/fx/" + ("qi_tide_v27.qifx" if tide else "qi_gentle_v29.qifx")
	var output := FileAccess.open(file + ".tmp", FileAccess.WRITE)
	if not output or not bake(output, args[1].path_join("02_序列帧"), crop, ticks):
		push_error("Cannot pack " + file)
		quit(1)
		return
	output.close()
	var error := DirAccess.rename_absolute(file + ".tmp", file)
	if error != OK:
		push_error(error_string(error))
		quit(1)
		return
	print("PACKED ", file, " ", ticks.size(), " frames, ", crop.size, " x 2 planes")
	quit()

func bake(out: FileAccess, folder: String, crop: Rect2i, ticks: Array) -> bool:
	out.store_buffer("QIF1".to_ascii_buffer())
	out.store_32(ticks.size())
	for i in ticks.size() + 1:
		out.store_32(0)
	var entries := PackedInt32Array()
	for n in ticks:
		var pixels := PackedByteArray()
		for plane in ["back", "front"]:
			var path := folder.path_join(plane).path_join("%04d.png" % n)
			var image := Image.load_from_file(path)
			if image == null or image.get_size() != Vector2i(1024, 640) or image.get_format() != Image.FORMAT_RGBA8:
				push_error("Invalid frame " + path)
				return false
			var used := image.get_used_rect()
			if used.has_area() and not crop.encloses(used):
				push_error("Clipped frame " + path + str(used))
				return false
			if crop.size != image.get_size():
				image = image.get_region(crop)
			image.fix_alpha_edges()
			if image.compress(Image.COMPRESS_S3TC) != OK or image.get_format() != Image.FORMAT_DXT5:
				push_error("BC3 compression unavailable for " + path)
				return false
			pixels.append_array(image.get_data())
		entries.append(out.get_position())
		var packed := pixels.compress(FileAccess.COMPRESSION_ZSTD)
		if packed.is_empty() or not out.store_buffer(packed):
			return false
	entries.append(out.get_position())
	print("size ", entries[-1], " bytes")
	out.seek(8)
	for entry in entries:
		out.store_32(entry)
	return out.get_error() == OK
