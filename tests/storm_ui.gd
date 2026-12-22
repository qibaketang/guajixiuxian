extends "res://tests/collections.gd"

func run():
	if not OS.get_environment("APPDATA").ends_with("StormUI"):
		quit(2)
		return
	prefs=root.get_node("SettingsManager")
	prefs.interface_motion=true
	db=root.get_node("DataDB")
	view=load("res://main.tscn").instantiate()
	root.add_child(view)
	view.set_process(false)
	await frames(5)
	await hit(find_button("试游天南"))
	await shot("试游天南-雷劫")
	await hit(find_button("十成把握",view.get_child(-1)))
	await frames(7)
	g=view.g
	assert(g.gate_ready() and g.current_slot==0)
	await hit(view.storm_button)
	await hit(find_button("引动雷劫",view.storm))
	assert(view.storm.phase=="casting" and g.realm==3)
	await hit(view.storm.skip)
	assert(view.storm.phase=="result" and not view.storm.tide_started)
	assert(view.storm.field.qi.frames.index==-1)
	key(KEY_ESCAPE)
	await frames(4)
	# Fast-forward an isolated trial to the post-strike sequence. Skip or
	# disable motion during the surge and ensure neither path rerolls the gate.
	for disable in [false,true]:
		view.leave()
		await frames(4)
		load("res://ui/visit_scroll.gd").begin(view,5)
		await frames(5)
		view.open_storm()
		var preview=view.storm
		preview.confirm()
		for i in preview.result.bolts:
			preview._process(preview.duration/preview.result.bolts+.1)
		assert(preview.tide_started and preview.strike==preview.result.bolts)
		await frames(7)
		assert(preview.field.qi.kind==preview.field.qi.Form.TIDE)
		if disable:
			prefs.interface_motion=false
			await frames(3)
		else:
			await hit(preview.skip)
		assert(preview.phase=="result" and preview.field.qi.frames.index==-1 and g.realm==3)
		prefs.interface_motion=true
		await frames(3)
		assert(preview.field.qi.kind==preview.field.qi.Form.NONE)
		key(KEY_ESCAPE)
		await frames(4)
	view.leave()
	await frames(5)
	await hit(find_button("试游天南"))
	await hit(find_button("五成把握",view.get_child(-1)))
	await frames(5)
	assert(g.current_slot==0 and g.Storm.status(g).odds==500)
	await hit(view.storm_button)
	await hit(find_button("继续修炼",view.storm))
	assert(g.gate_ready())
	view.leave()
	await frames(5)
	view.start(2,true)
	var sim=view.sim
	g.set_realm(1,5)
	g.cultivation=g.get_cultivation_required()*.77
	g.recalculate_stats()
	sim.refresh()
	for item in [[0,"白昼静修"],[1175,"暮色静修"],[1380,"山雨静修"],[2050,"夜色静修"],[2530,"晴夜静修"],[2980,"晨光静修"]]:
		sim.r.seconds=item[0]
		view.refresh()
		await shot(item[1])
	for i in 3:
		view.meditation.tile=i
		sim.r.seconds=1580
		view.refresh()
		await shot("夜雨-"+str(i))
	view.meditation.tile=-1
	await gray_check("静修夜雨")
	await cycles()
	if DisplayServer.get_name()!="headless": root.size=Vector2i(1600,900)
	await frames(7)
	g.set_realm(1,9)
	g.cultivation=0.
	g.recalculate_stats()
	sim.refresh()
	sim.cultivate(g.get_cultivation_required()+g.Storm.capacity(g)*.52)
	sim.r.seconds=2770
	view.refresh()
	assert(view.storm_button.visible and view.meter.value==100)
	assert(view.pace.text=="筑基雷劫" and not view.status.text.contains("%"))
	assert(not view.storm_button.text.contains("%") and not view.headers[2].tooltip_text.contains("%"))
	await shot("筑基劫-蓄势")
	await hit(view.storm_button)
	var rite=view.storm
	assert(rite.odds.text=="76%")
	await shot("渡劫确认")
	await gray_check("渡劫确认")
	key(KEY_ESCAPE)
	await frames(3)
	assert(g.gate_ready() and not is_instance_valid(rite))
	await hit(view.storm_button)
	var loss=g.Storm._settle(sim,g.Storm.status(g),1000)
	assert(not loss.won)
	# Test the same renderer for a forced loss without modifying the real RNG.
	rite=view.storm
	rite.result=loss
	rite.play_result()
	while rite.phase=="casting": await process_frame
	assert(not rite.tide_started and rite.field.qi.frames.index==-1)
	await shot("渡劫失败")
	await hit(find_button("继续修行",rite))
	await frames(3)
	assert(not view.storm_button.visible and g.sub_level==7)
	if DisplayServer.get_name()!="headless": root.size=Vector2i(1920,1080)
	await frames(6)
	g.set_realm(2,9)
	g.recalculate_stats()
	sim.refresh()
	sim.cultivate(g.get_cultivation_required()+g.Storm.capacity(g)+860.)
	sim.r.seconds=1100
	view.refresh()
	await shot("金丹劫-十成")
	await hit(view.storm_button)
	await shot("封存修为")
	await hit(find_button("引动雷劫",view.storm))
	rite=view.storm
	assert(rite.phase=="casting" and g.realm==3)
	assert(rite.result.bank>429.99 and rite.result.bank<430.01)
	var save=load("res://core/utils/save_utils.gd").load_game(2)
	assert(save.realm==3 and is_zero_approx(save.storm_bank))
	aim(Vector2(190,448))
	while rite.strike<1: await process_frame
	await snap("金丹雷劫-第一道")
	while rite.strike<3: await process_frame
	await frames(2)
	await snap("金丹雷劫")
	await check_tide(rite)
	await shot("渡劫成功")
	await hit(find_button("继续修行",view.storm))
	await frames(3)
	assert(not view.storm_button.visible and g.realm==3 and g.sub_level==1)
	g.set_realm(3,9)
	g.recalculate_stats()
	sim.refresh()
	sim.cultivate(g.get_cultivation_required()+g.Storm.capacity(g))
	view.enter("realm_forest",false)
	await frames(6)
	assert(view.page=="交锋" and view.storm_button.visible)
	await shot("交锋-渡劫")
	await hit(view.storm_button)
	prefs.interface_motion=false
	await hit(find_button("引动雷劫",view.storm))
	assert(view.storm.phase=="result" and g.realm==4 and sim.current()=="realm_forest")
	assert(not view.storm.tide_started and view.storm.field.qi.frames.index==-1)
	key(KEY_ESCAPE)
	await frames(4)
	assert(not is_instance_valid(view.storm) and not view.storm_button.visible)
	view.enter("",false)
	await frames(4)
	prefs.interface_motion=true
	g.set_realm(8,9)
	g.cultivation=0
	g.recalculate_stats()
	sim.refresh()
	sim.cultivate(g.get_cultivation_required()+g.Storm.capacity(g)*.99999)
	view.refresh()
	for size in [Vector2i(1920,1080),Vector2i(1600,900),Vector2i(1280,720)]:
		if DisplayServer.get_name()!="headless": root.size=size
		await frames(5)
		await hit(view.storm_button)
		assert(view.storm.odds.text=="99.9%")
		assert(view.storm.hint.size.x<=865)
		await shot("九重天劫-"+str(size.x))
		key(KEY_ESCAPE)
		await frames(2)
	sim.cultivate(g.Storm.capacity(g)*.52)
	view.refresh()
	await hit(view.storm_button)
	await shot("九重天劫-封存")
	await hit(find_button("引动雷劫",view.storm))
	var t=sim.r.seconds
	view.previous_tick=Time.get_ticks_msec()
	view.set_process(true)
	rite=view.storm
	await check_tide(rite)
	assert(rite.strike==9 and g.realm==9 and sim.r.seconds-t<=1)
	await shot("九重天劫-结果")
	key(KEY_ESCAPE)
	await frames(80)
	assert(sim.r.seconds>t)
	if DisplayServer.get_name()!="headless":
		await large_window()
	view.queue_free()
	await frames(5)
	await root.get_node("AudioManager").drain()
	print("STORM UI PASS | weather, 3 standard resolutions, trial, cancel, skip, result persisted, battle, reduced motion")
	quit()

func check_tide(rite):
	var count=0
	var prev=-1
	var q=rite.field.qi
	while rite.phase=="casting":
		if q.kind==q.Form.TIDE:
			assert(rite.result.won and rite.strike==rite.result.bolts and rite.timer>=rite.duration)
			assert(q.frames.index>=prev and q.frames.index<q.Frames.TIDE_COUNT)
			assert(q.frames.front.texture!=null and q.frames.front.texture==q.frames.back.texture)
			if prev<92 and q.frames.index>=92:
				await snap("渡劫灵潮-"+str(rite.strike))
			prev=q.frames.index
			count+=1
		await process_frame
	assert(count>0 and prev>=120 and rite.phase=="result")
	assert(q.frames.index==-1 and q.frames.front.texture==null and q.frames.back.texture==null)
	print("TIDE PASS | ",rite.strike," strikes, ",count," updates, last frame ",prev)

func cycles():
	var scene=view.meditation
	var last=Vector4.ZERO
	var max_delta=0.
	for sec in range(10801):
		scene.set_sky(sec)
		var now=Vector4(scene.night,scene.warmth,scene.clouds,scene.rain)
		if sec>0: max_delta=maxf(max_delta,(now-last).length())
		last=now
		if sec%45==0: await process_frame
	assert(max_delta<.031)
	print("PASS 3 accelerated day cycles, 10800 one-second light / weather transitions, max step ",max_delta)

func large_window():
	view.set_process(false)
	root.size=Vector2i(3840,2160)
	await frames(6)
	var render_size=root.get_texture().get_image().get_size()
	assert(render_size==Vector2i(3840,2160),str("Unexpected viewport ",render_size))
	view.sim.r.seconds=2540
	view.refresh()
	await shot("高境静修-3840")
	view.leave()
	await frames(4)
	load("res://ui/visit_scroll.gd").begin(view,5)
	await frames(7)
	await hit(view.storm_button)
	assert(view.storm.odds.text=="100%")
	await shot("金丹雷劫-确认3840")
	await hit(find_button("引动雷劫",view.storm))
	var rite=view.storm
	while rite.strike<1: await process_frame
	await frames(2)
	await snap("金丹雷劫-3840")
	key(KEY_ESCAPE)
	await frames(4)
	assert(rite.phase=="result" and view.g.realm==3)
	await hit(find_button("继续修行",rite))
	assert(not view.storm_button.visible)
	print("PASS offscreen 3840x2160, confirmation, lightning, skip, return")
