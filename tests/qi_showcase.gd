extends SceneTree
## --fixed-fps 25 --script res://tests/qi_showcase.gd [-- record|sizes]
## Use isolated APPDATA ending in QiReview. QI_OUTPUT must be an existing scratch folder.
## Capture real settlement triggers with a staged cave, world clock and starting balance.
const SHOTS = {66:"breath"}
const TRIGGER = 43
const RELEASE = {50:"gather",58:"tight",63:"flash",70:"ripple",82:"fade",97:"rest"}
const CROP = Rect2i(256,100,1088,680)
var out := OS.get_environment("QI_OUTPUT")
var game
var art

func _initialize():
	run.call_deferred()

func setup(layer: int, daytime: bool, cave: int):
	var g=game.g
	var sim=game.sim
	var id="cave_%02d"%cave
	if not g.owned_caves.has(id): g.owned_caves.append(id)
	g.cave_id=id
	g.cultivation=0.
	g.set_realm(1,maxi(1,layer))
	sim.r.seconds=222 if daytime else 2550
	sim.r.fraction=0.
	sim.refresh()
	g.cultivation=g.get_cultivation_required()-sim.sitting_rate*.5 if layer else g.get_cultivation_required()*.68
	g.recalculate_stats()
	game.show_page("静修")
	assert(art.tile==cave-2)
	game.note.hide()
	game.life=0.

func segment(layer: int, daytime: bool, recording: bool):
	var stream: FileAccess
	if recording:
		stream=FileAccess.open(out.path_join(str(layer)+".rgb"),FileAccess.WRITE)
		assert(stream)
	var prefix=["idle","gentle-1","gentle-2"][layer]+("-day-" if daytime else "-")
	var shots=SHOTS if layer==0 else RELEASE
	var base=[0.,5.6,12.8][layer]
	if is_instance_valid(game.promotion_banner): game.promotion_banner.queue_free()
	art.time=base
	setup(layer,daytime,2 if layer==2 else 1)
	game.ui.visible=daytime
	for i in (140 if layer==0 else 180):
		# Let the live banner tween run in the HUD pass. Skip unused frames on the bare stage.
		var capture=recording or shots.has(i)
		if not capture and i!=TRIGGER and not daytime: continue
		art.time=base+i/25.
		if i==TRIGGER and layer>0:
			game.previous_tick=Time.get_ticks_msec()
			game._process(1.)
			assert(game.g.sub_level==layer+1 and art.qi.kind==art.qi.Form.GENTLE)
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

func check_palm_layers():
	# Sample the actual atlas at the moving palm. The front core is bright
	# and the back carries soft reflected light, including in the lower seat.
	var frames=art.qi.frames
	assert(frames.index==24)
	var image=frames.front.texture.get_image()
	if image.is_compressed():
		assert(image.decompress()==OK)
	for sprite in [frames.front,frames.back]:
		assert(sprite.is_visible_in_tree())
		var point=sprite.to_local(art.get_global_transform()*art.palm)-sprite.get_rect().position
		var pixel=Vector2i(sprite.region_rect.position+point)
		assert(sprite.region_rect.has_point(Vector2(pixel)))
		var alpha=image.get_pixelv(pixel).a
		if sprite==frames.front:
			assert(alpha>.75)
		else:
			assert(alpha>.05 and alpha<.5)

func check_sizes():
	# Exercise both layer parities at each display scale and both seat heights.
	game.ui.show()
	for pair in [[1280,2],[1600,3],[1920,4],[3840,2]]:
		var width=pair[0]
		root.size=Vector2i(width,width*9/16)
		for k in 5: await process_frame
		for layer in [1,2]:
			setup(layer,width==1600,1 if layer==1 else pair[1])
			game.previous_tick=Time.get_ticks_msec()
			game._process(1.)
			assert(game.g.sub_level==layer+1 and art.qi.kind==art.qi.Form.GENTLE)
			var start=art.time
			var pulses=0
			var lit=false
			for i in 54:
				# Sample inside a frame, away from floating point boundaries.
				art.time=start+(i+.1)/25.
				art.set_sky(game.sim.r.seconds)
				if art.qi.flash>.5 and not lit: pulses+=1
				lit=art.qi.flash>.5
				if i in [20,27]:
					await RenderingServer.frame_post_draw
					var frame=root.get_texture().get_image()
					assert(frame.get_size()==root.size)
					var scale=width/1600.
					if i==20:
						check_palm_layers()
						var palm=frame.get_pixelv(Vector2i(art.palm*scale))
						assert(palm.r>.91 and palm.g>.86 and lit)
					else:
						assert(art.qi.radiance>.95 and art.qi.kind==art.qi.Form.GENTLE)
						var error=frame.save_png(out.path_join("hud-%d-%d.png"%[width,layer]))
						assert(error==OK)
				await process_frame
			assert(pulses==1 and art.qi.kind==art.qi.Form.NONE and art.qi.sky_shade()==Vector2.ZERO)
			assert(art.qi.frames.index==-1)
		print("QI SIZE PASS ",root.size," gentle promotion, both depth planes, single pulse and clean reset")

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
