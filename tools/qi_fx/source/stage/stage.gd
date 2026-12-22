extends SceneTree
# Render a matched RGB plate and 8-bit travelling holdout matte using only the
# game's existing art.  No gameplay or save is loaded.  Disk order is top-down.
const BASE = Vector2i(1600,900)
const CROP = Rect2i(160,50,1280,800)
const TICKS = 360
const HZ = 30.
const CLOCK = 2550
var folder = OS.get_environment("QI_STAGE")
var plate
var holdout

func _initialize():
	render.call_deferred()

func stage(matte):
	var viewport=SubViewport.new()
	viewport.size=BASE
	viewport.disable_3d=true
	viewport.transparent_bg=matte
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var art=load("res://ui/meditation.gd").new()
	art.size=BASE
	viewport.add_child(art)
	art.set_process(false)
	art.show_ribbons=false
	art.nearing=.13
	art.last_tick_light=.13
	if matte:
		# Clear the painted backdrop, mist, tree, smoke and floor shadows.
		# Both animated character meshes retain their original subpixel alpha.
		art.self_modulate=Color.TRANSPARENT
		art.background.hide()
		art.light_plate.hide()
		var censer=TextureRect.new()
		censer.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		censer.texture=art.POT
		censer.position=art.BURNER.position
		censer.size=art.BURNER.size
		art.add_child(censer)
	return art

func sample(art,i):
	art.time=i/HZ
	art.set_sky(CLOCK)
	art.qi._back.hide()
	art.qi._front.hide()
	art.qi._moon.hide()
	art.qi._lotus.hide()

func render():
	if DisplayServer.get_name()=="headless" or not OS.get_environment("APPDATA").ends_with("StageReview") or not DirAccess.dir_exists_absolute(folder):
		quit(2)
		return
	var settings=root.get_node("SettingsManager")
	settings.quiet_background=false
	settings.interface_motion=true
	settings.resolution_index=1
	root.position=Vector2i(-4600,-3400)
	root.size=BASE
	plate=stage(false)
	holdout=stage(true)
	# Sample the two viewports in lockstep, transferring only the matte alpha.
	var alpha_view=TextureRect.new()
	alpha_view.texture=holdout.get_viewport().get_texture()
	alpha_view.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	alpha_view.size=BASE
	alpha_view.material=ShaderMaterial.new()
	var shader=Shader.new()
	shader.code="shader_type canvas_item; render_mode unshaded, blend_disabled; void fragment() { COLOR=vec4(vec3(texture(TEXTURE,UV).a),1.); }"
	alpha_view.material.shader=shader
	root.add_child(alpha_view)
	for i in 5:
		sample(plate,0)
		sample(holdout,0)
		await process_frame
	var test="sample" in OS.get_cmdline_user_args()
	var rgb:FileAccess
	var gray:FileAccess
	if not test:
		rgb=FileAccess.open(folder.path_join("plate.rgb"),FileAccess.WRITE)
		gray=FileAccess.open(folder.path_join("matte.gray"),FileAccess.WRITE)
		assert(rgb and gray)
	for i in (1 if test else TICKS):
		sample(plate,i)
		sample(holdout,i)
		await RenderingServer.frame_post_draw
		var image=plate.get_viewport().get_texture().get_image()
		var matte=root.get_texture().get_image()
		assert(image.get_size()==BASE and matte.get_size()==BASE)
		image=image.get_region(CROP)
		matte=matte.get_region(CROP)
		image.convert(Image.FORMAT_RGB8)
		matte.convert(Image.FORMAT_L8)
		if i==0:
			assert(image.save_png(folder.path_join("plate.png"))==OK)
			assert(matte.save_png(folder.path_join("matte.png"))==OK)
			print("SCENE ",plate.sky_title,", palm ",plate.palm-Vector2(CROP.position))
		if i==178:
			assert(image.save_png(folder.path_join("plate_178.png"))==OK)
			assert(matte.save_png(folder.path_join("matte_178.png"))==OK)
		assert(matte.get_pixel(653,509).r>.97 and matte.get_pixel(64,31).r<.005 and matte.get_pixel(937,601).r>.95)
		if not test:
			rgb.store_buffer(image.get_data())
			gray.store_buffer(matte.get_data())
			if i%90==89: print("Baked ",i+1," / ",TICKS)
		await process_frame
	if not test:
		assert(rgb.get_position()==TICKS*CROP.get_area()*3)
		assert(gray.get_position()==TICKS*CROP.get_area())
		rgb.close()
		gray.close()
	alpha_view.queue_free()
	plate.get_viewport().queue_free()
	holdout.get_viewport().queue_free()
	await process_frame
	await root.get_node("AudioManager").drain()
	print("STAGE PASS")
	quit()
