extends "res://tests/reliquary.gd"
## Use fixed frame rate and a disposable campaign. Exercise mouse capture and actual drag targets.
func press_at(node,button=MOUSE_BUTTON_LEFT,twice=false):
	aim(node.get_global_rect().get_center())
	await frames(2)
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=pointer
		e.global_position=pointer
		e.button_index=button
		e.pressed=down
		e.double_click=twice and down
		root.push_input(e,true)
	await frames(3)

func drag_to(node,point):
	var start=node.get_global_rect().get_center()
	aim(start)
	await frames(2)
	click(true)
	await frames(2)
	for i in 6:
		var e=InputEventMouseMotion.new()
		e.position=start.lerp(point,(i+1)/6.0)
		e.global_position=e.position
		e.relative=e.position-pointer
		e.button_mask=MOUSE_BUTTON_MASK_LEFT
		pointer=e.position
		root.push_input(e,true)
		await frames(2)
	click(false)
	await frames(3)

func run():
	if not OS.get_environment("APPDATA").ends_with("HeroInventory"):
		quit(2)
		return
	prefs=root.get_node("SettingsManager")
	prefs.interface_motion=false
	db=root.get_node("DataDB")
	view=load("res://main.tscn").instantiate()
	root.add_child(view)
	view.set_process(false)
	await frames(2)
	view.start(2,true)
	g=view.g
	await route("角色")
	var win=view.hero_window
	assert(win.slots.size()==15 and win.slots.artifact_2.locked)
	await hit(win.slots.artifact_2)
	assert(win.picker.tiles.is_empty())
	await hit(win.close_button)
	assert(not is_instance_valid(view.hero_window))
	g.set_realm(6,5)
	g.cultivation=g.get_cultivation_required()*.64
	for region in ["forest","ravine","mountain","volcano","abyss"]: seed_items(region)
	g.equipped_gear={"ring_1":ids.ring_forest,"ring_2":ids.ring_ravine,"manual_1":ids.g_qingxin,"artifact_1":ids.artifact_forest,"spell_1":ids.spell_forest,"mind":ids.mind_forest}
	for k in ["hat","neck","boots","weapon","armor"]: g.equipped_gear[k]=ids[k+"_forest"]
	g.recalculate_stats()
	view.sim.refresh()
	view.refresh()
	await hit(named("查看修士"))
	win=view.hero_window
	var home=win.position
	await drag_to(win.title,win.title.get_global_rect().get_center()+Vector2(102,42))
	assert(win.position==home+Vector2(102,42),str(win.position))
	await hit(win.close_button)
	await route("角色")
	win=view.hero_window
	assert(win.position==home+Vector2(102,42))
	await drag_to(win.title,Vector2(1599,899))
	assert(win.position+win.size==Vector2(1592,892))
	await press_at(win.title,MOUSE_BUTTON_LEFT,true)
	assert(win.position==home)
	print("HERO PASS portrait / close / drag / bounds / reopen / recenter")
	if DisplayServer.get_name()!="headless":
		root.size=Vector2i(1920,1080)
		await frames(4)
	await shot("角色全身与穿戴")
	var before=g.equipped_gear.duplicate()
	await hit(win.slots.weapon)
	var choice=ids.weapon_mountain
	await hit(win.picker.tiles[choice])
	assert(win.picker.current==choice and g.equipped_gear==before)
	await shot("角色换装对比")
	await hit(find_button("确认穿戴",win))
	assert(g.equipped_gear.weapon==choice and not is_instance_valid(win.picker))
	assert(win.slots.weapon.uid==choice and win.fields.power.text==str(int(g.get_power())))
	await press_at(win.slots.weapon,MOUSE_BUTTON_RIGHT)
	assert(not g.equipped_gear.has("weapon"))
	await hit(win.slots.weapon)
	await press_at(win.picker.tiles[ids.weapon_forest],MOUSE_BUTTON_LEFT,true)
	assert(g.equipped_gear==before and not is_instance_valid(win.picker))
	await hit(win.slots.ring_1)
	await hit(win.picker.tiles[ids.ring_ravine])
	await hit(find_button("确认互换",win))
	assert(g.equipped_gear.ring_2==ids.ring_forest and g.equipped_gear.ring_1==ids.ring_ravine)
	print("HERO PASS compare / confirm / right-click / double-click / swap")
	await drag_to(win.slots.ring_1,win.slots.ring_2.get_global_rect().get_center())
	assert(g.equipped_gear==before)
	await hit(win.slots.weapon)
	await drag_to(win.picker.tiles[choice],win.slots.armor.get_global_rect().get_center())
	assert(g.equipped_gear==before)
	await drag_to(win.picker.tiles[choice],win.slots.weapon.get_global_rect().get_center())
	assert(g.equipped_gear.weapon==choice)
	await drag_to(win.slots.weapon,win.stats.get_global_rect().get_center())
	assert(not g.equipped_gear.has("weapon"))
	print("HERO PASS drag to swap / reject mismatched / equip / remove")
	for dest in ["属性","组合","搭配","器性"]:
		await hit(view.hero_window.actions[dest])
		assert(not is_instance_valid(view.hero_window))
		if dest=="器性": assert(view.get_child(-1) is ColorRect)
		else: assert(view.page==dest)
		key(KEY_ESCAPE)
		await frames(4)
		assert(view.page=="静修" and is_instance_valid(view.hero_window),dest)
	win=view.hero_window
	g.set_realm(9,9)
	g.recalculate_stats()
	view.sim.refresh()
	view.refresh()
	for dim in prefs.get_resolutions():
		if DisplayServer.get_name()!="headless": root.size=dim
		await frames(3)
		for k in ["气血","攻击","防御","速度","power","cultivation"]:
			var field=win.fields[k]
			assert(field.get_minimum_size().x<=field.size.x and field.position.x+field.size.x<=field.get_parent().size.x,str(k,field.size))
		await hit(win.slots.armor)
		assert(win.picker.tiles.size()>0)
		await hit(find_button("返回属性",win))
		assert(not is_instance_valid(win.picker))
	print("HERO PASS full realm and selection at all resolutions")
	var secs=view.sim.r.seconds
	view.previous_tick=Time.get_ticks_msec()
	view._process(1.01)
	assert(view.sim.r.seconds>secs and is_instance_valid(view.hero_window))
	key(KEY_ESCAPE)
	await frames(2)
	view.enter("realm_forest",false)
	await frames(2)
	await route("角色")
	secs=view.sim.r.seconds
	view.previous_tick=Time.get_ticks_msec()
	view._process(1.01)
	assert(view.sim.r.seconds>secs and view.page=="交锋")
	await hit(view.hero_window.close_button)
	assert(view.page=="交锋" and view.sim.current()=="realm_forest")
	print("HERO PASS actions / return / meditation and battle continue")
	view.queue_free()
	await frames(3)
	await root.get_node("AudioManager").drain()
	quit()
