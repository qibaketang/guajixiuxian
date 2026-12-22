extends SceneTree
## QI_OUTPUT points to a private capture directory. Use --fixed-fps 30 with a graphics device.
## Both demos use the same in-memory trial slot and the live HUD/ritual Controls.
const VIEW := Vector2i(1600, 900)
const FPS := 30
const NIGHT := 2550
const MINOR := {12:"minor-rest",43:"minor-draw",53:"minor-light",62:"minor-wave",78:"minor-fade",114:"minor-return"}
var out := OS.get_environment("QI_OUTPUT")
var game
var stream: FileAccess

func _initialize():
	run.call_deferred()

func setup(layer:int):
	var g=game.g
	var sim=game.sim
	g.cultivation=0.
	g.set_realm(1,layer)
	sim.r.seconds=NIGHT
	sim.r.fraction=0.
	sim.refresh()
	if layer==9:
		sim.cultivate(g.get_cultivation_required()+g.Storm.capacity(g))
	else:
		g.cultivation=g.get_cultivation_required()-sim.sitting_rate*.5
	g.recalculate_stats()
	game.refresh()
	game.life=0.
	game.note.hide()
	assert(game.page=="静修" and g.current_slot==0 and game.ui.visible)

func open_capture(id:String):
	stream=FileAccess.open(out.path_join(id+".rgb"),FileAccess.WRITE)
	assert(stream!=null)

func grab(tag:String):
	var image=root.get_texture().get_image()
	assert(image.get_size()==VIEW)
	image.convert(Image.FORMAT_RGB8)
	if not tag.is_empty():
		var error=image.save_png(out.path_join(tag+".png"))
		assert(error==OK)
	stream.store_buffer(image.get_data())
	assert(stream.get_error()==OK)

func close_capture(id:String,count:int):
	var bytes=stream.get_position()
	stream.close()
	assert(bytes==count*VIEW.x*VIEW.y*3)
	var record=FileAccess.open(out.path_join(id+".frames"),FileAccess.WRITE)
	record.store_line(str(count))
	record.close()
	print("LIVE DEMO ",id," frames=",count," @",FPS," bytes=",bytes)

func minor():
	setup(1)
	for i in 12: await process_frame
	open_capture("minor")
	var lit=0
	for i in 120:
		if i in [30,60,90]:
			game.previous_tick=Time.get_ticks_msec()
			game._process(1.)
			if i==30:
				assert(game.g.sub_level==2 and game.meditation.qi.kind==game.meditation.qi.Form.GENTLE)
				assert(is_instance_valid(game.promotion_banner))
		await RenderingServer.frame_post_draw
		if game.meditation.qi.kind==game.meditation.qi.Form.GENTLE: lit+=1
		grab(MINOR.get(i,""))
		await process_frame
	close_capture("minor",120)
	print("LIVE minor active frames=",lit)
	assert(lit>=58 and lit<=61 and game.meditation.qi.kind==game.meditation.qi.Form.NONE)
	assert(not is_instance_valid(game.promotion_banner))

func major():
	setup(9)
	for i in 6: await process_frame
	assert(game.g.Storm.status(game.g).odds==1000)
	game.open_storm()
	var rite=game.storm
	assert(is_instance_valid(rite))
	for i in 12: await process_frame
	await RenderingServer.frame_post_draw
	var error=root.get_texture().get_image().save_png(out.path_join("major-confirm.png"))
	assert(error==OK)
	await process_frame
	open_capture("major")
	rite.confirm()
	assert(rite.phase=="casting" and rite.result.won and rite.result.bolts==1 and game.g.realm==2)
	var n=0
	var after=0
	var water=0
	var struck=false
	var marks={17:"major-gather",50:"major-currents",74:"major-palm",92:"major-wave",113:"major-ripples"}
	while after<36 and n<450:
		await RenderingServer.frame_post_draw
		var shot=""
		if rite.strike>0 and not struck:
			struck=true
			shot="major-lightning"
			print("LIVE lightning at ",n)
		if rite.field.qi.kind==rite.field.qi.Form.TIDE:
			assert(struck and after==0)
			if water==0: print("LIVE first tide at ",n)
			shot=marks.get(water,"")
			water+=1
		if rite.phase=="result":
			if after==0: print("LIVE result at ",n)
			after+=1
			if after==28: shot="major-result"
		grab(shot)
		n+=1
		await process_frame
	close_capture("major",n)
	print("LIVE tide active frames=",water," result frames=",after)
	assert(struck and water>110 and after==36 and rite.phase=="result")
	assert(game.g.realm==2 and game.g.sub_level==1)
	rite.back()
	for i in 3: await process_frame

func run():
	if not OS.get_environment("APPDATA").ends_with("LiveDemo") or DisplayServer.get_name()=="headless" or not DirAccess.dir_exists_absolute(out):
		quit(2)
		return
	var settings=root.get_node("SettingsManager")
	settings.quiet_background=false
	settings.interface_motion=true
	settings.resolution_index=1
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	root.position=Vector2i(-4600,-3500)
	root.size=VIEW
	game.set_process(false)
	game.start(0,true)
	game.g.talent_id="talent_fuyuan_yellow"
	game.g.crystal=316
	await minor()
	await major()
	game.queue_free()
	for i in 3: await process_frame
	await root.get_node("AudioManager").drain()
	print("LIVE DEMO PASS")
	quit()
