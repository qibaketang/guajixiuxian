extends "res://tests/courtyard.gd"
## Input-level regression, on disposable isolated saves only.
const World=preload("res://core/systems/tiannan.gd")

func mouse_event(button,down):
	var e=InputEventMouseButton.new()
	e.position=pointer
	e.global_position=pointer
	e.button_index=button
	e.pressed=down
	root.push_input(e,true)

func hold(code,down):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=down
	root.push_input(e,true)

func picture(title):
	aim(Vector2(798,786))
	view.life=0
	view.note.hide()
	await frames(4)
	await snap(title)

func run():
	if not OS.get_environment("APPDATA").ends_with("TiannanTest"):
		quit(2)
		return
	prefs=root.get_node("SettingsManager")
	prefs.interface_motion=false
	view=load("res://main.tscn").instantiate()
	root.add_child(view)
	view.set_process(false)
	await frames(4)
	view.start(1,true)
	view.life=0
	view.note.hide()
	var g=view.g
	var sim=view.sim
	assert(not g.journey.has("atlas"))
	assert(World.indices([0.,1.,1,2.,1.5,true,"1",null,-1,9],3)==[0,1,2])
	for i in World.SITES.size():
		assert(World.area_at(World.SITES[i][1])==i/4,str(i))
	for i in World.FINDS.size():
		assert(World.area_at(World.FINDS[i][1])==i/2,str(i))
	await frames(4)
	await route("世界")
	var a=view.atlas
	var model=a.model
	assert(model.state.regions==[0] and not a.regions[1].visible)
	assert(not model.explore(1) and not model.explore(2) and not model.teleport(4))
	assert(not model.move(World.SITES[5][1]) and model.pos==World.START)
	assert(model.state.seen.is_empty())
	await picture("春柳初探-1280")
	await hit(find_button("操作"))
	await picture("游历操作")
	key(KEY_ESCAPE)
	await frames(2)
	await hit(a.regions[0])
	assert(a.zoom>1.5 and a.sites[0].visible)
	for i in 4: assert(a.sites[i].visible)
	await picture("松陵郡-1280")
	var prev=a.zoom
	aim(Vector2(890,479))
	mouse_event(MOUSE_BUTTON_WHEEL_UP,true)
	mouse_event(MOUSE_BUTTON_WHEEL_UP,false)
	await frames(2)
	assert(a.zoom>prev)
	var before=a.center
	mouse_event(MOUSE_BUTTON_RIGHT,true)
	aim(Vector2(810,507))
	mouse_event(MOUSE_BUTTON_RIGHT,false)
	await frames(3)
	assert(a.center!=before and not a.drag)
	key(KEY_SPACE)
	await frames(3)
	assert(a.center==a.bounded(model.pos,a.zoom))
	var stock=g.crystal
	key(KEY_F)
	await frames(6)
	assert(1 in model.state.seen and model.state.taken.is_empty())
	await snap("渡口神识")
	await hit(a.stones[1])
	await hit(find_button("御剑前往"))
	await frames(26)
	assert(model.pos.distance_to(World.FINDS[1][1])<1. and is_instance_valid(a.panel))
	await hit(find_button("采集"))
	assert(g.crystal==stock+24 and model.collect(1)==0)
	aim(a.screen(Vector2(365,695)))
	click(true)
	click(false)
	await frames(4)
	assert(a.destination.is_finite() and model.pos.x<517.)
	var start=model.pos
	hold(KEY_W,true)
	await frames(8)
	hold(KEY_W,false)
	assert(model.pos.y<start.y and not a.destination.is_finite())
	a.fly(World.FINDS[0][1])
	await frames(49)
	assert(model.state.seen.has(0))
	var position=model.pos
	await hit(find_button("地点"))
	for b in a.panel.find_children("*","Button",true,false):
		if b.accessibility_name=="青篁剑门":
			await hit(b)
			break
	await hit(find_button("快速传送"))
	assert(model.pos==World.SITES[0][1] and sim.current()=="")
	print("FLIGHT PASS gating, mouse, camera, WASD, F, proximity, harvest, travel")
	await hit(find_button("全图"))
	g.set_realm(2,1)
	view.refresh()
	assert(a.regions[1].visible and not a.regions[2].visible)
	await picture("筑基可探")
	prefs.interface_motion=true
	await hit(a.regions[1])
	await frames(8)
	await snap("展卷显色")
	await frames(32)
	assert(model.known(1) and not model.known(2))
	await picture("听雪川已开")
	await hit(a.regions[1])
	await frames(21)
	await picture("雪川地标")
	assert(not a.sites[5].visible and not model.teleport(5))
	assert(sim.river.decide("whistle","courier"))
	a.reposition()
	for i in range(4,8): assert(a.sites[i].visible)
	await hit(a.sites[4])
	var prior=a.goal_center
	await hit(find_button("查看山门"))
	assert(view.page=="宗门" and view.sect_index==2)
	await frames(7)
	await picture("霜桥卫")
	await hit(find_button("返回世界"))
	a=view.atlas
	model=a.model
	assert(model.known(1) and 1 in model.state.taken)
	assert(a.center.is_equal_approx(prior))
	await hit(find_button("全图"))
	await frames(18)
	g.set_realm(3,1)
	view.refresh()
	await hit(a.regions[2])
	await frames(41)
	assert(model.known(2) and sim.r.spent==0)
	prefs.interface_motion=false
	await hit(a.regions[2])
	await picture("砚山道地标")
	for i in range(8,12): assert(a.sites[i].visible)
	await hit(a.sites[10])
	await hit(find_button("进入坊市"))
	assert(view.page=="坊市" and sim.current()=="")
	key(KEY_ESCAPE)
	await frames(3)
	assert(view.page=="世界" and view.atlas.zoom>2.)
	a=view.atlas
	await hit(find_button("全图"))
	await hit(a.regions[2])
	await hit(a.sites[11])
	await picture("砚山道详情")
	await hit(find_button("掉落预览"))
	assert(view.get_child(-1) is ColorRect and sim.current()=="")
	key(KEY_ESCAPE)
	await frames(3)
	await hit(find_button("开始挂机"))
	assert(sim.current()=="realm_mountain" and view.page=="交锋")
	await route("世界")
	a=view.atlas
	var old=sim.r.seconds
	for j in 8:
		view.previous_tick=Time.get_ticks_msec()
		view._process(1.)
	assert(sim.current()=="realm_mountain" and sim.r.seconds>=old+8)
	print("WORLD PASS unlock, visit, drop preview, travel, eight active seconds")
	for dim in prefs.get_resolutions():
		if DisplayServer.get_name()!="headless": root.size=dim
		await frames(9)
		await hit(find_button("全图"))
		await picture("天南全境-"+str(dim.x))
		for stone in a.stones: assert(not stone.visible)
		await hit(a.regions[0])
		await picture("松陵御剑-"+str(dim.x))
		await hit(a.sites[1])
		await picture("听泉观详情-"+str(dim.x))
		await frames(2)
		await hit(find_button("快速传送"))
		assert(a.model.pos==World.SITES[1][1])
		await hit(find_button("地点"))
		await picture("天南地点-"+str(dim.x))
		await hit(find_button("关闭"))
		assert(sim.current()=="realm_mountain")
		print("MAP RESOLUTION PASS ",dim)
	a.camera(Vector2(808,315),3.25)
	await picture("雪川湖心")
	a.camera(Vector2(1348,764),3.25)
	await picture("砚山海岸")
	a.locate()
	a.fly(a.model.pos+Vector2(72,4))
	await frames(3)
	a.stop()
	position=a.model.pos
	await frames(22)
	assert(position==a.model.pos and not a.destination.is_finite())
	var taken=a.model.state.taken.duplicate()
	view.leave()
	view.start(1,false)
	assert(view.sim.current()=="realm_mountain")
	view.show_page("世界")
	model=view.atlas.model
	assert(position.is_equal_approx(model.pos) and taken==model.state.taken and model.collect(1)==0)
	assert(model.known(1) and model.known(2))
	assert(model.state.seen.size()==2)
	view.leave()
	view.start(2,true)
	view.show_page("世界")
	model=view.atlas.model
	assert(model.state.seen.is_empty() and model.state.regions==[0])
	assert(model.pos==World.START)
	a=view.atlas
	prefs.interface_motion=true
	await hit(find_button("定位"))
	await frames(19)
	await hit(a.plus)
	await frames(14)
	await hit(a.plus)
	await frames(14)
	await hit(a.plus)
	await frames(14)
	await hit(a.plus)
	await frames(16)
	assert(is_equal_approx(a.zoom,a.MAX_Z) and a.plus.disabled)
	await picture("白芦渡近景")
	await hit(find_button("全图"))
	await frames(26)
	await hit(a.regions[0])
	await frames(19)
	for i in 3:
		key(KEY_F)
		await frames(34)
	assert(model.state.taken.is_empty() and model.state.seen==[1])
	assert(view.sim.current()=="")
	a.fly(Vector2(192,490))
	await frames(16)
	await picture("松陵飞行")
	var last=model.pos
	key(KEY_ESCAPE)
	await frames(4)
	assert(view.page=="静修" and view.atlas==null)
	view.sim.resume_game(3600)
	assert(view.g.journey.atlas.regions==[0] and view.g.journey.atlas.seen==[1])
	assert(last.is_equal_approx(Vector2(view.g.journey.atlas.x,view.g.journey.atlas.y)))
	print("MANUAL PASS zoom limit, three pulses, leave mid-flight and 1h offline")
	print("TIANNAN PASS save, reload, new slot isolated and no repeated rewards")
	view.queue_free()
	await frames(3)
	await root.get_node("AudioManager").drain()
	quit()
