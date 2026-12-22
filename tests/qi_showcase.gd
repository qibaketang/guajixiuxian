extends SceneTree
## --fixed-fps 25 --script res://tests/qi_showcase.gd [-- record|sizes]
## Use isolated APPDATA ending in QiReview. QI_OUTPUT must be an existing scratch folder.
## Capture real settlement triggers. Only the world clock and the starting balance are staged.
const SHOTS = {66:"breath"}
const RELEASE = {58:"wide",73:"tight",84:"flash",98:"rise",129:"full",159:"fade"}
const CROP = Rect2i(256,100,1088,680)
var out := OS.get_environment("QI_OUTPUT")
var game
var art

func _initialize():
	run.call_deferred()

func setup(layer: int, daytime: bool):
	var g=game.g
	var sim=game.sim
	g.cultivation=0.
	g.set_realm(1,maxi(1,layer))
	sim.r.seconds=222 if daytime else 2550
	sim.r.fraction=0.
	sim.refresh()
	g.cultivation=g.get_cultivation_required()-sim.sitting_rate*.5 if layer else g.get_cultivation_required()*.68
	g.recalculate_stats()
	game.refresh()
	game.note.hide()
	game.life=0.

func segment(layer: int, daytime: bool, recording: bool):
	var stream: FileAccess
	if recording:
		stream=FileAccess.open(out.path_join(str(layer)+".rgb"),FileAccess.WRITE)
		assert(stream)
	var prefix=["idle","moon","lotus"][layer]+("-day-" if daytime else "-")
	var shots=SHOTS if layer==0 else RELEASE
	var base=[0.,5.6,12.8][layer]
	if is_instance_valid(game.promotion_banner): game.promotion_banner.queue_free()
	art.time=base
	setup(layer,daytime)
	game.ui.visible=daytime
	for i in (140 if layer==0 else 180):
		# Let the live banner tween run in the HUD pass. Skip unused frames on the bare stage.
		var capture=recording or shots.has(i)
		if not capture and i!=43 and not daytime: continue
		art.time=base+i/25.
		if i==43 and layer>0:
			game.previous_tick=Time.get_ticks_msec()
			game._process(1.)
			assert(game.g.sub_level==layer+1 and art.qi.kind==layer)
		art.set_sky(game.sim.r.seconds)
		if not capture:
			await process_frame
			continue
		await RenderingServer.frame_post_draw
		var frame=root.get_texture().get_image()
		assert(frame.get_size()==Vector2i(1600,900))
		if shots.has(i):
			var error=frame.save_png(out.path_join(prefix+shots[i]+".png"))
			assert(error==OK)
		if recording:
			var crop=frame.get_region(CROP)
			crop.resize(960,600,Image.INTERPOLATE_LANCZOS)
			crop.convert(Image.FORMAT_RGB8)
			stream.store_buffer(crop.get_data())
		await process_frame
	if recording: stream.close()
	print("QI SHOTS ",prefix)

func check_sizes():
	# Replay both complete sequences at each display scale with the real HUD.
	game.ui.show()
	for width in [1280,1600,1920,3840]:
		root.size=Vector2i(width,width*9/16)
		for k in 5: await process_frame
		for layer in [1,2]:
			setup(layer,width==1600)
			game.previous_tick=Time.get_ticks_msec()
			game._process(1.)
			var start=art.time
			var pulses=0
			var lit=false
			for i in 135:
				art.time=start+i/25.
				art.set_sky(game.sim.r.seconds)
				if art.qi.flash>.5 and not lit: pulses+=1
				lit=art.qi.flash>.5
				if i in [41,86]:
					await RenderingServer.frame_post_draw
					var frame=root.get_texture().get_image()
					assert(frame.get_size()==root.size)
					var scale=width/1600.
					if i==41:
						var palm=frame.get_pixelv(Vector2i(art.palm*scale))
						assert(palm.r>.91 and palm.g>.86 and lit)
					else:
						assert(art.qi.radiance>.95 and art.qi.kind==layer)
						var error=frame.save_png(out.path_join("hud-%d-%d.png"%[width,layer]))
						assert(error==OK)
				await process_frame
			assert(pulses==1 and art.qi.kind==0 and art.qi.sky_shade()==Vector2.ZERO)
		print("QI SIZE PASS ",root.size," moon and lotus, single palm pulse and clean reset")

func run():
	if not OS.get_environment("APPDATA").ends_with("QiReview") or DisplayServer.get_name()=="headless" or not DirAccess.dir_exists_absolute(out):
		quit(2)
		return
	var recording="record" in OS.get_cmdline_user_args()
	var settings=root.get_node("SettingsManager")
	settings.quiet_background=false
	settings.interface_motion=true
	settings.resolution_index=1
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	root.position=Vector2i(-4600,-3500)
	root.size=Vector2i(1600,900)
	game.set_process(false)
	game.start(2,true)
	game.g.talent_id="talent_fuyuan_yellow"
	game.g.crystal=316
	art=game.meditation
	art.set_process(false)
	for k in 4: await process_frame
	if "sizes" in OS.get_cmdline_user_args():
		await check_sizes()
	else:
		for daytime in [false,true]:
			for layer in 3:
				await segment(layer,daytime,recording and not daytime)
	game.queue_free()
	await process_frame
	await root.get_node("AudioManager").drain()
	print("QI SHOWCASE PASS")
	quit()
