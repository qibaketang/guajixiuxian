extends "res://tests/collections.gd"
## A disposable campaign. Exercise the shared HUD, preview and real progress meter.
func run():
	if not OS.get_environment("APPDATA").ends_with("GrowthUI"):
		quit(2)
		return
	prefs=root.get_node("SettingsManager")
	prefs.interface_motion=false
	db=root.get_node("DataDB")
	view=load("res://main.tscn").instantiate()
	root.add_child(view)
	view.set_process(false)
	await frames(5)
	view.start(1,true)
	g=view.g
	g.talent_id="talent_fuyuan_yellow"
	g.recalculate_stats()
	var sim=view.sim
	sim.refresh()
	sim.r.seconds=840
	sim.advance(21)
	view.refresh()
	assert(g.growth_ticks()==3 and view.status.text=="修为  21")
	assert(view.pace.text.contains("1.00 / 秒") and not view.meter.show_percentage)
	assert(view.meter.value==35. and view.meditation.nearing==.35)
	assert(not view.storm_button.visible and view.activity.text=="修行录")
	for button in view.ui.find_children("*","Button",true,false):
		assert(not button.text.begins_with("续战") and not button.text.contains("自动突破"))
	await shot("炼气初修")
	await gray_check("炼气初修")
	prefs.interface_motion=true
	sim.advance(36)
	view.refresh()
	await frames(24)
	await shot("松风台-灵气将满")
	sim.r.still_seconds=177
	view.previous_tick=Time.get_ticks_msec()
	view._process(3.)
	assert(view.note.text.begins_with("山海志") and not view.note.visible)
	await frames(29)
	assert(g.sub_level==2 and g.growth_ticks()==0 and view.status.text=="修为  60")
	await snap("松风台-晋升")
	await frames(130)
	view.previous_tick=Time.get_ticks_msec()
	view._process(0.)
	assert(not is_instance_valid(view.promotion_banner) and view.note.visible)
	prefs.interface_motion=false
	view.trial_preview("realm_forest")
	await frames(3)
	var reward=view.trial_prize.text
	sim.advance(75)
	view.refresh()
	assert(reward!=view.trial_prize.text and g.sub_level==3)
	view.trial_prize.get_parent().get_parent().queue_free()
	await frames(3)
	# 对照版面的筑基雨景，修为、战力与速率由正式配置计算。
	g.set_realm(2,2)
	g.talent_id="talent_jingxin_common"
	g.cultivation=.87*g.get_cultivation_required()
	g.crystal=316
	g.recalculate_stats()
	sim.refresh()
	sim.r.seconds=4370
	prefs.interface_motion=true
	if DisplayServer.get_name()!="headless": root.size=Vector2i(1600,900)
	view.refresh()
	await frames(12)
	await shot("松风台-筑基雨景")
	prefs.interface_motion=false
	g.cultivation=0.
	g.set_realm(9,8)
	g.cave_id="cave_04"
	g.owned_caves.append("cave_04")
	var demo=load("res://ui/visit_scroll.gd")
	demo.gear(g,"manual_abyss","manual_1",3)
	demo.gear(g,"neck_abyss","neck",0)
	for piece in g.gears: piece.quality=8
	g.recalculate_stats()
	sim.refresh()
	sim.cultivate(.638*g.get_cultivation_required())
	view.show_page("静修")
	view.refresh()
	assert(g.growth_ticks()==6 and view.status.text.contains(MathUtils.grouped_total(g.total_cultivation())))
	for dim in [Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]:
		if DisplayServer.get_name()!="headless": root.size=dim
		await frames(6)
		view.refresh()
		assert(view.pace.size.x<=310 and view.status.size.x<=289,str(view.pace.size," ",view.status.size))
		assert(not view.headers[1].get_global_rect().intersects(view.status.get_global_rect()))
		await shot("渡劫八层-"+str(dim.x))
		view.trial_preview("realm_abyss")
		await frames(3)
		assert(view.trial_prize.text.contains(view.num(g.trial_cultivation())))
		assert(view.trial_prize.size.x<=625)
		await shot("挑战收益-"+str(dim.x))
		view.trial_prize.get_parent().get_parent().queue_free()
		await frames(4)
		print("PASS progress + trial preview ",dim)
	await route("角色")
	assert(view.hero_window.fields.cultivation.text==MathUtils.grouped_total(g.total_cultivation()))
	await shot("累计修为-角色")
	view.hero_window.back()
	await frames(4)
	sim.cultivate(g.get_cultivation_required()-g.cultivation)
	view.refresh()
	assert(g.at_limit() and view.meter.value==100 and not view.storm_button.visible)
	view.queue_free()
	await frames(6)
	await root.get_node("AudioManager").drain()
	print("GROWTH UI PASS | live preview, early and late HUD, hero, cap")
	quit()
