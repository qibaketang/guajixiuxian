extends SceneTree
## --fixed-fps 30 --script res://tests/pine_retreat.gd [-- frames]
## Only the weather clock is skipped forward. Cultivation runs at normal speed.
const Capture=preload("res://tests/capture.gd")
const CUTS={0:2980,330:4280,570:2540}
const SHOTS={60:"松风台-晨光",195:"松风台-朝霞赏景",414:"松风台-空山新雨",654:"松风台-月下凝神",753:"松风台-夜间静修",831:"松风台-夜间晋升"}

func _initialize():
	run.call_deferred()

func run():
	if not OS.get_environment("APPDATA").ends_with("PineReview") or DisplayServer.get_name()=="headless":
		quit(2)
		return
	var recording="frames" in OS.get_cmdline_user_args()
	var output=OS.get_environment("APPDATA").path_join("frames")
	if recording: assert(DirAccess.make_dir_recursive_absolute(output)==OK)
	var settings=root.get_node("SettingsManager")
	settings.quiet_background=false
	settings.interface_motion=true
	settings.resolution_index=2
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	root.position=Vector2i(-4600,-3500)
	root.size=Vector2i(1920,1080)
	game.set_process(false)
	game.start(2,true)
	game.g.talent_id="talent_fuyuan_yellow"
	game.g.set_realm(1,1)
	game.g.crystal=316
	game.g.cultivation=33.
	game.g.recalculate_stats()
	game.sim.refresh()
	game.sim.r.fraction=0.
	game.note.hide()
	game.life=0.
	var art=game.meditation
	assert(art.streamers.ROWS[-1].y==art.streamers.ATLAS.get_height())
	for piece in art.streamers.strips:
		for uv in piece.uv:
			assert(uv.x>=0. and uv.x<=1. and uv.y>=0. and uv.y<=1.)
	for k in 4: await process_frame
	art.time=0.
	var present=-1
	var max_swing=0.
	var max_cut=0.
	var prev_tip=Vector2.ZERO
	for i in 930:
		if CUTS.has(i):
			game.sim.r.seconds=CUTS[i]
			game.refresh()
		if i==150: game.enjoy_view()
		if i==705: game.ui.show()
		game.previous_tick=Time.get_ticks_msec()
		game._process(1./30.)
		if game.g.sub_level==2 and present<0: present=i
		await RenderingServer.frame_post_draw
		assert(art.streamers.visible and art.adept.texture==art.PINE_BODY)
		for piece in art.streamers.strips:
			var ratio=art.streamers.ROOTS[piece.kind]
			var pin=piece.vertices[2].lerp(piece.vertices[3],ratio.y)
			assert(pin.distance_to(piece.root)<9.0)
		var tip=art.streamers.strips[-1].vertices[-3]
		# A jump in the weather clock at a cut deliberately changes the wind.
		if i>0:
			var swing=tip.distance_to(prev_tip)
			if CUTS.has(i): max_cut=maxf(max_cut,swing)
			else: max_swing=maxf(max_swing,swing)
		prev_tip=tip
		if SHOTS.has(i) or recording:
			var image=root.get_texture().get_image()
			assert(image.get_size()==Vector2i(1920,1080))
			if SHOTS.has(i):
				assert(image.save_png(Capture.file(SHOTS[i]))==OK)
				print("PINE SHOT ",i," ",SHOTS[i]," ",game.climate_label.text)
			if recording: assert(image.save_jpg(output.path_join("%04d.jpg"%i),.984)==OK)
		await process_frame
	assert(present in [809,810] and game.g.sub_level==2)
	print("CONTINUITY normal ",max_swing," cuts ",max_cut)
	assert(max_swing>.15 and max_swing<5. and max_cut<20.)
	print("PINE PASS ",present," promotion; 930 frames; max tie tip displacement ",max_swing)
	game.queue_free()
	await process_frame
	await root.get_node("AudioManager").drain()
	quit()
