extends SceneTree
const FONT = preload("res://assets/fonts/LXGWWenKaiLite-Regular.ttf")
func _initialize():
	run.call_deferred()

func title(parent,s,x,y,sz,tone):
	var label = Label.new()
	label.text = s
	label.add_theme_font_override("font",FONT)
	label.add_theme_font_size_override("font_size",sz)
	label.add_theme_color_override("font_color",Color(tone))
	label.add_theme_color_override("font_outline_color",Color("fff2d9"))
	label.add_theme_constant_override("outline_size",maxi(2,sz/22))
	label.position=Vector2(x,y)
	parent.add_child(label)

func run():
	if not OS.get_environment("APPDATA").ends_with("ChangshengStoreReview"):
		quit(2)
		return
	for dim in [Vector2i(920,430),Vector2i(462,174),Vector2i(1232,706),Vector2i(748,896),Vector2i(600,900),Vector2i(3840,1240),Vector2i(1280,526)]:
		var viewport=SubViewport.new()
		viewport.size=dim
		viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		root.add_child(viewport)
		var scene=load("res://ui/meditation.gd").new()
		var hero=dim.x==3840
		var logo=dim.x==1280
		var tall=dim.y>dim.x
		var scale_factor=dim.y/(800.0 if tall else 648.0)
		var cx=.52 if tall else .72
		if hero: cx=.56; scale_factor=2.76
		var sheet=load("res://ui/paper.gd").new()
		sheet.size=dim
		sheet.trim=false
		viewport.add_child(sheet)
		viewport.add_child(scene)
		scene.size=Vector2(1600,900)
		scene.scale=Vector2.ONE*scale_factor
		scene.position=Vector2(cx*dim.x-790*scale_factor,-(74 if tall else 119)*scale_factor)
		if hero: scene.position.y=-808
		if logo:
			sheet.hide()
			scene.hide()
			viewport.transparent_bg=true
		scene.queue_redraw()
		if not hero and not logo:
			var veil=TextureRect.new()
			var fade=GradientTexture2D.new()
			fade.gradient=Gradient.new()
			fade.gradient.colors=PackedColorArray([Color("f3e6cfff"),Color("f3e6cfff"),Color("f3e6cf00")])
			fade.gradient.offsets=PackedFloat32Array([0.0,.53,1.0])
			if tall:
				fade.fill_to=Vector2(0,1)
				fade.gradient.colors=PackedColorArray([Color("f3e6cfb0"),Color("f3e6cf94"),Color("f3e6cf00")])
			veil.texture=fade
			veil.size=Vector2(dim.x,dim.y*.40) if tall else Vector2(dim.x*.67,dim.y)
			veil.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			viewport.add_child(veil)
		var base=dim.x*(.186 if tall else .129)
		var left=dim.x*(.117 if tall else .042)
		var top=dim.y*(.115 if tall else .285)
		if logo: base=292; left=30; top=96
		if not hero: title(viewport,"长 生 问 道",left+base*.13,top-base*.30,int(base*.41),"963c25")
		if not hero: title(viewport,"云海归途",left,top+base*.11,int(base),"172b27")
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		var path="res://../Steam/capsules/%dx%d.png"%[dim.x,dim.y]
		var img=viewport.get_texture().get_image()
		assert(img.save_png(path)==OK)
		print(img.get_pixel(50,100))
		viewport.queue_free()
	print("CAPSULES PASS")
	quit()
