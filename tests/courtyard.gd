extends "res://tests/interaction.gd"
## Test real button targets using independent player data and an active ordinary encounter.
const ORDER = ["角色","洞府","秘境","行囊","宝匣","坊市","世界","宗门","设置"]
func hit(control):
	assert(control.visible and not control.disabled)
	var point=control.get_global_rect().get_center()
	# A native cursor event may arrive during a scene change. Re-aim before
	# pressing, always at the same point. Never bypass actual hit testing.
	aim(point)
	for attempt in 3:
		await frames(2)
		# Resize and focus events may move the native pointer between frames.
		# Hit-test at the actual click position again before sending button down.
		aim(point)
		if control.is_hovered(): break
	assert(control.is_hovered(),str(control.accessibility_name," ",control.text," occluded ",point," by ",root.gui_get_hovered_control()," on ",view.page," at ",root.size))
	click(true)
	click(false)
	await frames(2)

func route(dest):
	for b in view.ui.find_children("*","Button",true,false):
		if b.accessibility_name==dest:
			var previous=view.page
			await hit(b)
			if dest=="角色":
				assert(view.page==previous and is_instance_valid(view.hero_window))
			else:
				assert(view.page==("洞天" if dest=="洞府" else dest),dest)
			return
	assert(false,dest+" missing")

func return_from_hero_action(previous):
	assert(not is_instance_valid(view.hero_window))
	key(KEY_ESCAPE)
	await frames(3)
	assert(view.page==previous and is_instance_valid(view.hero_window))
	key(KEY_ESCAPE)
	await frames(3)
	assert(view.page==previous and not is_instance_valid(view.hero_window))

func inspect_buttons():
	var nav={}
	for b in view.ui.find_children("*","Button",true,false):
		var label=b.accessibility_name
		assert(label not in ["法宝","功法"])
		if label in ORDER:
			nav[label]=b.get_global_rect()
	assert(nav.size()==ORDER.size())
	for i in ORDER.size():
		var rect=nav[ORDER[i]]
		if i in [1,2,3,4,5]: assert(rect.position.x>nav[ORDER[i-1]].end.x)
		if i==7: assert(rect.position.y>nav[ORDER[i-1]].end.y)
		for b in view.ui.find_children("*","Button",true,false):
			if b.accessibility_name==ORDER[i] or not b.is_visible_in_tree(): continue
			assert(not rect.intersects(b.get_global_rect()),str(ORDER[i]," overlaps ",b.text))

func equip_and_cancel_removal(slot):
	var page=view.page
	var uid=view.reliquary.current
	await hit(view.reliquary.card.try_button)
	assert(view.hero_window.picker.current==uid and view.hero_window.picker.slot==slot)
	await hit(find_button("确认穿戴",view.hero_window))
	assert(view.page==page and view.g.equipped_gear.get(slot,-1)==uid)
	await hit(view.reliquary.card.try_button)
	assert(view.get_child(-1) is ColorRect)
	key(KEY_ESCAPE)
	await frames(2)
	assert(view.get_child(-1)==view.note and view.page==page and view.g.equipped_gear.get(slot,-1)==uid)

func run():
	if not OS.get_environment("APPDATA").ends_with("CourtyardTest"):
		quit(2)
		return
	prefs=root.get_node("SettingsManager")
	prefs.interface_motion=false
	view=load("res://main.tscn").instantiate()
	root.add_child(view)
	view.set_process(false)
	await frames(3)
	view.start(1,true)
	view.life=0
	view.note.hide()
	var g=view.g
	var sim=view.sim
	g.cultivation=36
	view.refresh()
	aim(Vector2(700,300))
	await frames(3)
	await snap("松风台")
	await route("世界")
	await hit(find_button("五境录"))
	await hit(find_button("断魂涧"))
	assert(view.world_action[1].disabled and sim.current()=="")
	key(KEY_ESCAPE)
	await frames(3)
	assert(view.page=="世界")
	key(KEY_ESCAPE)
	await frames(3)
	assert(view.g._can_auto_break() and not view.storm_button.visible)
	assert(view.status.text=="修为  36" and view.mail_btn.accessibility_name=="案上来信")
	inspect_buttons()
	await route("行囊")
	await hit(view.reliquary.filters["术法"])
	await snap("行囊-术法初始")
	key(KEY_ESCAPE)
	await frames(2)
	g.set_realm(6,1)
	g.recalculate_stats()
	g.crystal=128600
	g.cultivation=g.get_cultivation_required()*.659
	var loot=load("res://core/systems/loot_system.gd")
	loot.add_chest("forest0",256)
	loot.open_many("forest0",256)
	loot.add_chest("forest3",7)
	sim.refresh()
	view.show_page("静修")
	for dim in prefs.get_resolutions():
		if DisplayServer.get_name()!="headless": root.size=dim
		await frames(5)
		aim(Vector2(760,272))
		await frames(3)
		inspect_buttons()
		await snap("静修-"+str(dim.x))
		for dest in ORDER:
			await route(dest)
			if dim.x==1600:
				aim(Vector2(714,470))
				await frames(3)
				await snap("页面-"+dest)
			assert(sim.current()=="")
			key(KEY_ESCAPE)
			await frames(3)
			assert(view.page=="静修" and not is_instance_valid(view.hero_window))
		await route("秘境")
		await hit(find_button("挂机 · 第 1 层"))
		assert(view.page=="交锋")
		var m=sim.battle()
		m.level=100
		m.best=99
		sim.spawn("realm_forest",m)
		view.refresh()
		aim(Vector2(656,242))
		await frames(4)
		inspect_buttons()
		await snap("交锋-"+str(dim.x))
		var start=sim.r.seconds
		for dest in ORDER:
			await route(dest)
			view.previous_tick=Time.get_ticks_msec()
			view._process(1.0)
			assert(sim.current()=="realm_forest")
			key(KEY_ESCAPE)
			await frames(3)
			assert(view.page=="交锋" and not is_instance_valid(view.hero_window))
		assert(sim.r.seconds>=start+ORDER.size())
		await hit(view.activity)
		assert(view.get_child(-1) is ColorRect)
		if dim.x==1600: await snap("战斗记录")
		await hit(find_button("修行收益",view.get_child(-1)))
		await frames(3)
		assert(view.get_child(-1) is ColorRect)
		assert(find_button("继续挂机",view.get_child(-1))!=null)
		key(KEY_ESCAPE)
		await frames(3)
		await hit(find_button("回府打坐"))
		assert(view.page=="静修")
		sim.r.maps.clear()
		sim.r.last_map=""
		view.show_page("静修")
		print("COURT NAV PASS ",dim," 9 routes x idle and combat")
	await route("世界")
	await hit(find_button("五境录"))
	await hit(find_button("断魂涧"))
	assert(sim.current()=="")
	await hit(view.world_action[1])
	assert(sim.current()=="realm_ravine")
	await route("角色")
	await hit(view.hero_window.slots.imprint)
	assert(view.page=="山海志")
	await return_from_hero_action("交锋")
	await route("宗门")
	await hit(find_button("听泉观"))
	assert(view.sect_index==1)
	await route("行囊")
	await hit(view.reliquary.filters["术法"])
	for uid in view.reliquary.tiles:
		if g.find_gear(uid).template=="mind_forest": await hit(view.reliquary.tiles[uid])
	await equip_and_cancel_removal("mind")
	assert(view.page=="行囊" and view.bag_filter=="术法" and g.equipped_gear.has("mind"))
	await hit(view.reliquary.filters["法宝"])
	await snap("行囊-法宝")
	await equip_and_cancel_removal("artifact_1")
	assert(view.page=="行囊" and g.equipped_gear.has("artifact_1"))
	await hit(view.activity)
	assert(view.page=="交锋" and sim.current()=="realm_ravine")
	g.crystal=9.87654e13
	g.chests["forest0"]=1204
	view.refresh()
	await frames(3)
	assert(view.badges["宝匣"].text=="99+")
	await snap("大数值")
	view.enter("realm_forest",true)
	await frames(2)
	assert(sim.r.trial=="realm_forest" and view.badges.is_empty())
	await hit(view.activity)
	await frames(2)
	for i in 30:
		view.previous_tick=Time.get_ticks_msec()
		view._process(1.0)
		if sim.r.trial=="": break
	await frames(4)
	assert(view.get_child(-1)==view.note and sim.r.trial=="" and sim.current()=="realm_ravine")
	print("COURT PASS world switch, chronicle, sect preview, equip mind + artifact and return, trial ends with log open")
	view.queue_free()
	await frames(3)
	await root.get_node("AudioManager").drain()
	quit()
