extends "res://tests/interaction.gd"
## Off-screen regression and optional in-engine recording.
const Plates=preload("res://ui/atlas_plates.gd")
const SW=Vector2(411,709)
const NW=Vector2(539,165)
const NE=Vector2(1396,385)
var a

func place(p,z):
	a.zoom=z
	a.goal_zoom=z
	a.center=a.bounded(p,z)
	a.goal_center=a.center
	a.reposition()

func sample(label,p,z):
	place(p,z)
	await frames(2)
	await snap(label)

func run():
	if not OS.get_environment("APPDATA").ends_with("Zoom08") or DisplayServer.get_name()=="headless":
		quit(2)
		return
	var recording="movie" in OS.get_cmdline_user_args()
	prefs=root.get_node("SettingsManager")
	prefs.interface_motion=recording
	prefs.scene_detail=true
	if not recording:
		await frames(5)
		root.size=Vector2i(1920,1080)
		await frames(5)
	view=load("res://main.tscn").instantiate()
	root.add_child(view)
	view.set_process(false)
	view.start(1,true)
	view.g.set_realm(3,1)
	view.show_page("世界")
	view.life=0
	view.note.hide()
	a=view.atlas
	for i in 300:
		if a.plates_bound: break
		await process_frame
	assert(a.plates_bound and Plates.cache.size()==9 and a.plates_mix==1.)
	if not recording:
		await sample("未探雪川-最大倍率",NW,4.5)
		var unknown=root.get_texture().get_image()
		a.brush.set_shader_parameter("plates_ready",0.)
		await frames(2)
		await RenderingServer.frame_post_draw
		var unpainted=root.get_texture().get_image()
		assert(unknown.get_size()==Vector2i(1920,1080))
		for y in range(180,744,6):
			for x in range(225,1530,6):
				assert(unknown.get_pixel(x,y)==unpainted.get_pixel(x,y))
		print("FOG PASS hidden region unchanged at 4.5x")
		a.brush.set_shader_parameter("plates_ready",1.)
		# Even an east-first journey may not expose the snow mountains.
		a.visit_area(2)
		await frames(2)
		view.note.hide()
		await sample("先探砚山道",Vector2(800,450),1.)
		assert(not a.model.known(1) and a.model.known(2))
		a.visit_area(1)
		view.note.hide()
	else:
		a.model.explore(1)
		a.model.explore(2)
		a.flow=Vector2.ONE
		a.brush.set_shader_parameter("painted",a.flow)
		a.reposition()
	await frames(5)
	if recording:
		await tour()
	else:
		await review()
	print("LOD PASS nine layers, same camera and exploration state")
	if not recording: await frames(25)
	view.queue_free()
	await frames(6)
	await root.get_node("AudioManager").drain()
	quit()

func review():
	var pos=a.model.pos
	for target in [["松陵郡",SW],["听雪川",NW],["砚山道",NE]]:
		for z in [1.32,2.,3.1,4.5]:
			await sample(target[0]+"-%.1f倍"%z,target[1],z)
	await sample("湖岸交界",Vector2(654,391),4.2)
	await sample("青山交界",Vector2(1075,422),4.2)
	await sample("枫海交界",Vector2(1440,498),4.2)
	await sample("松林交界",Vector2(585,614),4.2)
	# Stationary-world anchor under an off-centre cursor while zooming.
	place(Vector2(760,450),1.85)
	prefs.interface_motion=true
	var cursor=Vector2(1157,315)
	var anchor=a.world(cursor)
	var max_error=0.
	for factor in [1.22,1.22,1.22,.85,.80,.94]:
		a.zoom_by(factor,cursor)
		for frame in 12:
			await process_frame
			max_error=maxf(max_error,a.screen(anchor).distance_to(cursor))
	assert(max_error<.15 and a.model.pos==pos)
	print("ANCHOR PASS worst drift ",max_error," design pixels")
	# All nine imported plates must be usable by the renderer.
	for key in Plates.cache:
		var tex=Plates.cache[key]
		assert(tex.get_width()>1200 and tex.get_image().has_mipmaps())
		assert(a.brush.get_shader_parameter(key)==tex)
	for y in range(0,901,5):
		for x in range(0,1601,5):
			var best=-1.
			for t in Plates.AREAS:
				var dx=minf(x-t[1] if t[1] else 100.,t[1]+t[3]-x if t[1]+t[3]<1600 else 100.)
				var dy=minf(y-t[2] if t[2] else 100.,t[2]+t[4]-y if t[2]+t[4]<900 else 100.)
				best=maxf(best,minf(dx,dy))
			assert(best>30.)
	print("TILE PASS 58101 samples including borders, mipmaps present")
	prefs.scene_detail=false
	view.show_page("静修")
	view.show_page("世界")
	a=view.atlas
	assert(not a.plates_bound and a.model.pos==pos)
	await sample("基础画质",SW,4.5)

func tour_step(point,z):
	var t=(z-1.)/3.5
	var p=a.MID.lerp(a.bounded(point,4.5)*4.5,t)/z
	place(p,z)

func tour():
	var length=11 if "short" in OS.get_cmdline_user_args() else 80
	for point in [SW,NW,NE]:
		for i in length:
			var t=smoothstep(0.,float(length-1),i)
			var z=exp(t*log(4.5))
			tour_step(point,z)
			await process_frame
		await frames(25 if length>11 else 2)
		for i in int(length*.72):
			var t=smoothstep(0.,float(int(length*.72)-1),i)
			tour_step(point,exp((1.-t)*log(4.5)))
			await process_frame
		await frames(6)
