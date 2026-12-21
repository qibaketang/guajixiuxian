extends SceneTree
## Render continuous cycles using the actual game at --fixed-fps 10.
## Sample each quarter second or better for whole-frame flashes, check ink anchors.
func _initialize():
	run.call_deferred()

func run():
	if not OS.get_environment("APPDATA").ends_with("ChangshengMotion") or DisplayServer.get_name()=="headless":
		quit(2)
		return
	var recording="tour" in OS.get_cmdline_user_args()
	if recording: root.get_node("SettingsManager").resolution_index=2
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	root.position = Vector2i(-4000,-4000)
	root.size = Vector2i(1920,1080) if recording else Vector2i(1280,720)
	game.start(2,true)
	if recording or "inspect" in OS.get_cmdline_user_args():
		await tour(game,recording)
		game.queue_free()
		await process_frame
		await root.get_node("AudioManager").drain()
		print("RETREAT CLEAN EXIT ",Engine.get_process_frames())
		quit()
		return
	game.g.credit(game.g.get_cultivation_required()*.96)
	game.refresh()
	assert(game.meditation.nearing>.95)
	game.enjoy_view()
	game.set_process(false)
	var start_time = game.meditation.time
	# Sample the v04 hair just above the jade forehead mark.
	var head = Vector2i(633,248)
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

# --fixed-fps 30 -- tour frames captures the full window even when Movie Maker
# defaults to 720p. The temporary JPEG sequence stays inside the isolated APPDATA.
# Use -- inspect for per-region tests without writing the movie.
func tour(game,recording):
	game.set_process(false)
	root.get_node("SettingsManager").interface_motion=true
	var g=game.g
	var sim=game.sim
	var art=game.meditation
	var export_frames=recording and "frames" in OS.get_cmdline_user_args()
	var folder=OS.get_environment("APPDATA").path_join("frames")
	var frame_no=0
	if export_frames:
		assert(DirAccess.make_dir_recursive_absolute(folder)==OK)
		for i in 4: await process_frame
	g.talent_id="talent_fuyuan_yellow"
	g.crystal=316
	var spots=[
		["松风台",1,10,.31,222,Rect2i(1072,316,52,48)],
		["青云洞",2,2120,.52,135,Rect2i(985,313,66,77)],
		["听雨洞",3,1398,.68,144,Rect2i(931,386,132,39)],
		["聚灵洞府",4,3200,.94,144,Rect2i(354,204,52,64)],
		["夜半晋升",1,2070,.90,279,Rect2i(471,185,342,66)]]
	if not recording:
		root.size=Vector2i(1600,900)
		for i in 5: await process_frame
		game.refresh()
		art.set_process(false)
		var original=art.energy
		sim.advance(1.)
		game.refresh()
		assert(art.energy==original and art.nearing>original)
		art.time+=.38
		art.set_sky(sim.r.seconds)
		assert(art.energy>original and art.energy<art.nearing)
		art.time+=.45
		art.set_sky(sim.r.seconds)
		assert(is_equal_approx(art.energy,art.nearing))
		print("LIGHT PASS tick blends and catches up without altering cultivation")
	for index in spots.size():
		var item=spots[index]
		g.cave_id="cave_0"+str(item[1])
		if g.cave_id not in g.owned_caves: g.owned_caves.append(g.cave_id)
		g.set_realm(1,1)
		g.cultivation=g.get_cultivation_required()*item[3]
		g.recalculate_stats()
		sim.r.seconds=item[2]
		sim.r.fraction=0.
		sim.refresh()
		game.show_page("静修")
		game.life=0.
		game.note.hide()
		if index!=0 and index!=4: game.enjoy_view()
		if recording:
			for tick in item[4]:
				game.previous_tick=Time.get_ticks_msec()
				game._process(1./30.)
				if export_frames:
					await RenderingServer.frame_post_draw
					var frame=root.get_texture().get_image()
					assert(frame.get_size()==Vector2i(1920,1080),str(frame.get_size()))
					assert(frame.save_jpg(folder.path_join("%04d.jpg"%frame_no),.985)==OK)
					frame_no+=1
				await process_frame
			if index==4: assert(g.sub_level==2 and g.total_cultivation()>=60.)
		else:
			game.enjoy_view()
			art.set_process(false)
			art.time=0.
			art.set_sky(item[2])
			var before=await picture()
			art.time=2.43
			art.set_sky(item[2])
			var after=await picture()
			assert(after.get_size()==Vector2i(1600,900))
			var zone=item[5]
			zone.position=Vector2i(Vector2(zone.position)*1.25)
			zone.size=Vector2i(Vector2(zone.size)*1.25)
			var scene=change(before,after,zone)
			var face=change(before,after,Rect2i(794,337,24,25))
			var hair=change(before,after,Rect2i(605,391,87,54))
			var shoulder=change(before,after,Rect2i(731,419,57,54))
			var floor_light=change(before,after,Rect2i(639,698,353,33))
			print("MOTION ",item[0]," area ",scene," face ",face," hair ",hair," shoulder ",shoulder," floor ",floor_light)
			assert(scene>.0003 and face<.001 and hair>.005 and shoulder>.005 and floor_light>.001)
			assert(after.save_png(preload("res://tests/capture.gd").file("静修-"+item[0]))==OK)
	if export_frames: assert(frame_no==924)
	print("RETREAT TOUR PASS" if recording else "RETREAT REGIONS PASS")

func picture():
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func change(a,b,area):
	assert(Rect2i(Vector2i.ZERO,a.get_size()).encloses(area))
	var total=0.
	for x in range(area.position.x,area.end.x,2):
		for y in range(area.position.y,area.end.y,2):
			total+=absf(a.get_pixel(x,y).get_luminance()-b.get_pixel(x,y).get_luminance())
	return total*4./area.get_area()
