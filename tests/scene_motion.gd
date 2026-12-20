extends SceneTree
## Render continuous cycles using the actual game at --fixed-fps 10.
## Sample each quarter second or better for whole-frame flashes, check ink anchors.
func _initialize():
	run.call_deferred()

func run():
	if not OS.get_environment("APPDATA").ends_with("ChangshengMotion") or DisplayServer.get_name()=="headless":
		quit(2)
		return
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	root.position = Vector2i(-4000,-4000)
	root.size = Vector2i(1280,720)
	game.start(2,true)
	game.g.credit(game.g.get_cultivation_required()*.96)
	game.refresh()
	assert(game.meditation.nearing>.95)
	game.enjoy_view()
	game.set_process(false)
	var start_time = game.meditation.time
	# At 1280 × 720 the centre of the v03 topknot is at (633,263).
	var head = Vector2i(633,263)
	var previous_hair = Color.TRANSPARENT
	var motion_free = 0
	var max_change = 0.0
	var previous = -1.0
	var seen = 0
	for i in 1320:
		if i in [124,488,1180]: game.meditation.awaken()
		await process_frame
		if i%2!=0: continue
		await RenderingServer.frame_post_draw
		var img = root.get_texture().get_image()
		assert(img.get_size()==Vector2i(1280,720))
		var hair = img.get_pixelv(head)
		assert(hair.get_luminance()<.45,str(hair))
		if previous_hair.a>0:
			assert(absf(previous_hair.get_luminance()-hair.get_luminance())<.018)
		previous_hair = hair
		var luminance = 0.0
		for y in 18:
			for x in 32:
				luminance += img.get_pixel(20+40*x,20+40*y).get_luminance()/576.0
		if previous>=0: max_change = maxf(max_change,absf(luminance-previous))
		previous = luminance
		seen += 1
	assert(game.meditation.time-start_time>=126 and max_change<.08)
	var span = game.meditation.time-start_time
	var prefs = root.get_node("SettingsManager")
	prefs.interface_motion=false
	for page in ["静修","交锋"]:
		if page=="交锋":
			game.enter("realm_forest",false)
			game.sim.advance(1)
			game.refresh()
		game.enjoy_view()
		for k in 4: await process_frame
		await RenderingServer.frame_post_draw
		var still=root.get_texture().get_image().get_data()
		for k in 12: await process_frame
		await RenderingServer.frame_post_draw
		assert(still==root.get_texture().get_image().get_data(),"motion-off must freeze "+page)
		motion_free+=1
	print("MOTION PASS duration=",span," samples=",seen," largest whole-frame change=",max_change," motion-off matching screens=",motion_free)
	game.queue_free()
	await process_frame
	await root.get_node("AudioManager").drain()
	quit()
