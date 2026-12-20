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
	assert(view.meter.growth_marks and g.growth_ticks()==3)
	assert(view.pace.text.contains("60.00") and view.eta.text.contains("40%"))
	await shot("炼气初修")
	await gray_check("炼气初修")
	sim.advance(39)
	view.refresh()
	assert(g.sub_level==2 and g.growth_ticks()==0)
	view.trial_preview("realm_forest")
	await frames(3)
	var reward=view.trial_prize.text
	sim.advance(75)
	view.refresh()
	assert(reward!=view.trial_prize.text and g.sub_level==3)
	view.trial_prize.get_parent().get_parent().queue_free()
	await frames(3)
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
	assert(g.growth_ticks()==6 and view.eta.text.contains("70%"))
	for dim in [Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]:
		if DisplayServer.get_name()!="headless": root.size=dim
		await frames(6)
		view.refresh()
		assert(view.pace.size.x<=530 and view.eta.size.x<=525,str(view.pace.size," ",view.eta.size))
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
	assert(view.hero_window.progress.growth_marks)
	await shot("分段成长-角色")
	view.hero_window.back()
	await frames(4)
	sim.cultivate(g.get_cultivation_required()-g.cultivation)
	view.refresh()
	assert(g.at_limit() and not view.meter.growth_marks and not view.storm_button.visible)
	view.queue_free()
	await frames(6)
	await root.get_node("AudioManager").drain()
	print("GROWTH UI PASS | live preview, early and late HUD, hero, cap")
	quit()
