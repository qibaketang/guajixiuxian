extends SceneTree
## Inspect the two art baselines and ten scene plates. The second capture shows
## actual canvas samples at the 3840 x 2160 display scale, without resampling them.
var canvas
var font
var painting

func _initialize():
	run.call_deferred()

func sprite(texture,rect,parent):
	var n = TextureRect.new()
	n.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	n.texture = texture
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	n.size = rect.size
	n.position = rect.position
	parent.add_child(n)
	return n

func region(sheet,index):
	var atlas = AtlasTexture.new()
	var dim = sheet.get_size()*.5
	atlas.atlas = sheet
	atlas.region = Rect2(Vector2(index%2,int(index/2))*dim+Vector2(3,3),dim-Vector2(6,6))
	atlas.filter_clip = true
	return atlas

func caption(text,x,y,width):
	var l = Label.new()
	l.text = text
	l.position = Vector2(x,y)
	l.size = Vector2(width,38)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font",font)
	l.add_theme_font_size_override("font_size",21)
	l.add_theme_color_override("font_color",Color("fce5be"))
	canvas.add_child(l)

func reset():
	if canvas: canvas.queue_free()
	canvas = ColorRect.new()
	canvas.size = Vector2(1600,900)
	canvas.color = Color("17312c")
	root.add_child(canvas)

func capture(title):
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	assert(image.get_size()==Vector2i(1600,900))
	assert(image.save_png(preload("res://tests/capture.gd").file(title))==OK)

func fitted(texture,box,parent):
	var size = texture.get_size()
	var extent = size*minf(box.size.x/size.x,box.size.y/size.y)
	return sprite(texture,Rect2(box.get_center()-extent*.5,extent),parent)

func run():
	if not OS.get_environment("APPDATA").ends_with("ChangshengArtReview") or DisplayServer.get_name()=="headless":
		quit(2)
		return
	await process_frame
	root.size = Vector2i(1600,900)
	root.position = Vector2i(-4000,-4000)
	font = load("res://assets/fonts/LXGWWenKaiLite-Regular.ttf")
	painting = load("res://ui/scene_painting.gd")
	reset()
	var portrait = preload("res://assets/art/characters/adept_portrait_v03.png")
	var ref = ImageTexture.create_from_image(Image.load_from_file("res://docs/art/reference/meditation_i_to_l.png"))
	var scenes = [region(ref,0),portrait]
	for key in ["gate"]+painting.CAVES+painting.REALMS:
		var tex = painting.fetch(key)
		print(key," ",tex.get_size())
		scenes.append(tex)
	var titles = ["早期静修 I","选定主角 A · 碧霄鹤影","山门","松风台","青云洞","听雨洞","聚灵洞府","幽林秘境","断魂涧","乱石山","赤炎地脉","归墟海眼"]
	for i in scenes.size():
		var x = 8+i%4*400
		var y = 17+int(i/4)*297
		fitted(scenes[i],Rect2(x,y,384,216),canvas)
		caption(titles[i],x,y+223,384)
	await capture("场景绘卷对照")
	for light in [false,true]:
		reset()
		canvas.color = Color("f8f5ea") if light else Color("082c33")
		var spirits = load("res://ui/spirit_art.gd")
		for i in 10:
			fitted(spirits.foe(i),Rect2(9+i%5*318,302+int(i/5)*293,300,270),canvas)
		fitted(portrait,Rect2(15,4,215,275),canvas)
		for j in 3:
			var path = "res://assets/art/characters/adept_"+["meditating","fight","strike"][j]+"_v03.png"
			fitted(load(path),[Rect2(240,4,372,280),Rect2(614,4,369,280),Rect2(984,4,598,280)][j],canvas)
		await capture("主角与妖物浅底" if light else "主角与妖物深底")
	reset()
	var sheet = load("res://assets/art/scenes/caves_v01.png")
	for i in 2:
		var key = ["cave_02_bg","gate"][i]
		for j in 3:
			var box = Control.new()
			canvas.add_child(box)
			box.clip_contents = true
			box.size = Vector2(518,372)
			box.position = Vector2(10+530*j,10+445*i)
			var plate
			if j==0:
				plate = sprite(region(sheet,[0,3][i]),Rect2(0,0,3840,2160),box)
			else:
				plate = painting.new()
				box.add_child(plate)
				plate.display(key)
				plate.material.set_shader_parameter("detail_enabled",j==2)
			plate.size = Vector2(3840,2160)
			plate.position = -([Vector2(730,499),Vector2(2207,565)][i])
			caption(["旧图集","独立底景","独立底景  ·  精绘"][j],box.position.x,box.position.y+381,518)
	await capture("全屏笔触对照")
	print("SCENERY PASS")
	quit()
