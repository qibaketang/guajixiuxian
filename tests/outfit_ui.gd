extends "res://tests/collections.gd"
var sim

func stock():
	g.set_realm(6,5)
	g.cultivation=g.get_cultivation_required()*.41
	for region in ["forest","ravine","mountain","volcano","abyss"]: seed_items(region)
	g.equipped_gear={"weapon":ids.weapon_forest,"armor":ids.armor_forest,"mind":ids.mind_forest,"manual_1":ids.g_qingxin,
		"ring_1":ids.ring_forest,"ring_2":ids.ring_ravine,"artifact_1":ids.artifact_forest,"artifact_2":ids.artifact_ravine,
		"spell_1":ids.spell_forest,"spell_2":ids.spell_mountain,"spell_3":ids.spell_ravine,
		"hat":ids.hat_forest,"boots":ids.boots_forest,"neck":ids.neck_forest}
	sim.forge.state.visited=true
	sim.forge.state.active="artifact_forest"
	sim.r.still_seconds=7200
	sim.r.imprint="still"
	g.recalculate_stats()
	sim.refresh()
	view.refresh()

func steps():
	await route("角色")
	await hit(view.hero_window.actions["组合"])
	assert(view.outfit.cards.size()==11 and view.back_page()=="角色")
	await hit(view.outfit.cards["rain"])
	await hit(view.outfit.wish_button)
	assert(sim.r.wish=="rain" and sim.Wish.info(sim).missing.size()==2)
	await shot("组合图鉴-追踪")
	await hit(view.outfit.targets.g_qingxin)
	assert(view.get_child(-1) is ColorRect and view.page=="组合")
	key(KEY_ESCAPE)
	await frames(3)
	await hit(view.outfit.tabs["搭配"])
	assert(view.back_page()=="角色")
	await hit(view.outfit.cards["挑战"])
	await hit(view.outfit.save_button)
	assert(sim.r.builds.has("挑战") and sim.r.builds["挑战"].is_empty())
	key(KEY_ESCAPE)
	await frames(5)
	assert(is_instance_valid(view.hero_window) and view.page=="静修")
	key(KEY_ESCAPE)
	await frames(4)
	stock()
	var original=g.equipped_gear.duplicate()
	await route("角色")
	await hit(view.hero_window.actions["搭配"])
	await hit(view.outfit.cards["静修"])
	await hit(view.outfit.save_button)
	assert(view.outfit.changes.is_empty() and view.outfit.accept_button.disabled)
	await shot("搭配预设-生效")
	await hit(view.outfit.tabs["组合"])
	await hit(view.outfit.filters["可激活"])
	await hit(view.outfit.cards["burn"])
	assert(view.outfit.plan.ready and view.outfit.plan.eq.spell_3==ids.spell_ravine)
	await hit(view.outfit.slots.spell_3)
	await hit(view.outfit.slots.artifact_1)
	var predicted=view.outfit.plan.eq.duplicate()
	var delta=view.compare_loadout(predicted)
	var power=g.get_power()
	assert(predicted.spell_3==ids.spell_volcano and predicted.artifact_1==ids.artifact_volcano)
	assert(g.equipped_gear==original)
	await shot("组合图鉴-一键配齐")
	await hit(view.outfit.pair_button)
	assert(view.get_child(-1) is ColorRect)
	await shot("组合图鉴-拆组保护")
	await hit(find_button("取消",view.get_child(-1)))
	assert(g.equipped_gear==original and sim.forge.state.active=="artifact_forest")
	await hit(view.outfit.pair_button)
	await hit(find_button("确认配齐",view.get_child(-1)))
	assert(g.equipped_gear==predicted and sim.forge.state.active=="" and "burn" in sim.combos)
	assert(is_equal_approx(g.get_power(),power+delta.power))
	await hit(view.outfit.cards["rain"])
	await hit(view.outfit.pair_button)
	await hit(find_button("确认配齐",view.get_child(-1)))
	assert("rain" in sim.combos and "tide" not in sim.combos)
	await shot("组合图鉴-已激活")
	await hit(view.outfit.tabs["搭配"])
	await hit(view.outfit.cards["推层"])
	await hit(view.outfit.save_button)
	await hit(view.outfit.cards["静修"])
	assert(view.outfit.changes.size()==4,str(view.outfit.changes))
	await shot("搭配预设-逐件对比")
	await gray_check("搭配预设")
	await hit(view.outfit.save_button)
	await shot("搭配预设-覆盖保护")
	key(KEY_ESCAPE)
	await frames(4)
	assert(sim.r.builds["静修"]==original)
	await hit(view.outfit.accept_button)
	assert(g.equipped_gear==original and sim.forge.state.active=="artifact_forest")
	await hit(view.outfit.cards["挑战"])
	await hit(view.outfit.seats.artifact_2)
	assert(view.outfit.diff_panel.get_parent().scroll_vertical>0)
	await hit(view.outfit.accept_button)
	assert(view.get_child(-1) is ColorRect)
	await hit(find_button("取消",view.get_child(-1)))
	assert(g.equipped_gear==original)
	await hit(view.outfit.save_button)
	await hit(find_button("确认覆盖",view.get_child(-1)))
	assert(sim.r.builds["挑战"]==original)
	print("DESK PASS 11 pairs, track and source, return hero, suggestions and slot override, cancel/apply, empty set & overwrite protection")
	await hit(view.outfit.close_button)
	assert(is_instance_valid(view.hero_window) and view.page=="静修")

func seats_test():
	var hero=view.hero_window
	assert(hero.slots.size()==15)
	await hit(hero.slots.spell_1)
	var original=g.equipped_gear.duplicate()
	assert(hero.picker.tiles.size()==9)
	await shot("角色-术法顺序")
	await drag_to(hero.slots.spell_1,hero.slots.weapon.get_global_rect().get_center())
	assert(g.equipped_gear==original)
	await drag_to(hero.slots.spell_1,hero.slots.spell_3.get_global_rect().get_center())
	assert(g.equipped_gear.spell_1==original.spell_3 and g.equipped_gear.spell_3==original.spell_1)
	await drag_to(hero.slots.spell_3,hero.slots.spell_1.get_global_rect().get_center())
	assert(g.equipped_gear==original)
	await hit(hero.slots.ring_2)
	await hit(hero.picker.tiles[ids.ring_mountain])
	assert(hero.picker.current==ids.ring_mountain and g.equipped_gear==original)
	await hit(find_button("确认穿戴",hero))
	assert(g.equipped_gear.ring_2==ids.ring_mountain)
	await press_at(hero.slots.ring_2,MOUSE_BUTTON_RIGHT)
	assert(not g.equipped_gear.has("ring_2"))
	await hit(hero.slots.ring_2)
	await drag_to(hero.picker.tiles[original.ring_2],hero.slots.ring_2.get_global_rect().get_center())
	assert(g.equipped_gear==original)
	await hit(hero.slots.artifact_1)
	await hit(hero.picker.tiles[ids.artifact_volcano])
	await shot("角色-器性提示")
	key(KEY_ESCAPE)
	await frames(3)
	assert(g.equipped_gear==original and sim.forge.state.active=="artifact_forest")
	await hit(hero.close_button)
	await route("行囊")
	view.reliquary.select_equipped(ids.spell_volcano)
	await frames(4)
	await hit(view.reliquary.card.try_button)
	hero=view.hero_window
	assert(hero.picker.current==ids.spell_volcano and hero.picker.slot=="spell_1")
	await hit(hero.slots.spell_3)
	assert(hero.picker.current==ids.spell_volcano and hero.picker.slot=="spell_3")
	await shot("角色-选择替换")
	await hit(hero.close_button)
	assert(g.equipped_gear==original and view.page=="行囊" and view.reliquary.visible)
	print("SLOTS PASS hero preview, swap, remove, drag, loss warning, requested uid")

func check_sources(notes):
	for k in sim.attributes.keys()+["气血","攻击","防御","战力","静修每分","胜局每分","败局每分"]:
		var breakdown=notes.rows(sim,k)
		var n=1. if k=="修为获取" else 0.
		for row in breakdown:
			if row[2]=="×": n*=row[1]
			else: n+=row[1]
		if k=="修为获取": n=100.*(n-1.)
		assert(is_equal_approx(n,float(notes.amount(sim,k))),str(k," reconstructed=",n," actual=",notes.amount(sim,k)))
		assert(notes.explanation(k)!="")
	print("ATTRIBUTES PASS reconstructed all ",sim.attributes.size()+7," displayed values")

func check_text(container):
	for l in container.find_children("*","Label",true,false):
		if not l.visible or l.text.is_empty(): continue
		if l.has_meta("wrapped"):
			assert(l.get_line_count()<=l.get_visible_line_count(),str(l.text," visible ",l.get_visible_line_count(),"/",l.get_line_count()))
		elif l.clip_text:
			var font=l.get_theme_font("font")
			var width=font.get_string_size(l.text,HORIZONTAL_ALIGNMENT_LEFT,-1,l.get_theme_font_size("font_size")).x
			if width>l.size.x+1:
				assert(l.tooltip_text==l.text,str(l.text," width ",width," / ",l.size.x))

func attributes_test():
	await route("角色")
	await hit(view.hero_window.actions["属性"])
	var desk=view.outfit
	var notes=load("res://ui/attribute_notes.gd")
	var snapshot=g.to_dict().duplicate(true)
	check_sources(notes)
	for group in 3:
		if group!=desk.group: await hit(desk.groups[group])
		for k in desk.keys.keys():
			if k!=desk.selected: await hit(desk.keys[k])
			assert(k==desk.selected)
			check_text(desk)
			if k=="破甲" and group==0: await shot("属性-战斗结算")
			elif k==sim.r.root+"系增伤": await shot("属性-五行")
			elif k=="静修每分": await shot("属性-挂机收益")
	assert(g.to_dict()==snapshot)
	await hit(desk.groups[0])
	await hit(desk.keys["攻击"])
	assert(desk.candidates.size()>0)
	await hit(desk.item_hint)
	assert(view.page=="行囊" and view.reliquary.query.text=="攻击" and not view.reliquary.tiles.is_empty())
	await hit(named("关闭行囊"))
	view.enter("realm_forest",false)
	await route("角色")
	await hit(view.hero_window.actions["属性"])
	var secs=sim.r.seconds
	for i in 3:
		var event=InputEventKey.new()
		event.keycode=KEY_TAB
		event.ctrl_pressed=true
		event.pressed=true
		root.push_input(event,true)
		await frames(3)
		assert(view.page==["组合","搭配","属性"][i] and view.back_page()=="角色",view.page)
		view.previous_tick=Time.get_ticks_msec()
		view._process(1.01)
		assert(sim.current()=="realm_forest")
	assert(sim.r.seconds>secs)
	key(KEY_ESCAPE)
	await frames(5)
	assert(is_instance_valid(view.hero_window) and view.page=="交锋")
	key(KEY_ESCAPE)
	await frames(3)
	assert(not is_instance_valid(view.hero_window))
	print("ATTRIBUTES PASS every row, bounded text, item search, ctrl-tab, hero return during idle")
	g.set_realm(9,9)
	g.recalculate_stats()
	sim.refresh()
	check_sources(notes)
	for dim in prefs.get_resolutions():
		if DisplayServer.get_name()!="headless": root.size=dim
		await frames(3)
		view.show_page("属性")
		await frames(3)
		desk=view.outfit
		await hit(desk.groups[2])
		check_text(desk)
		await hit(desk.tabs["搭配"])
		await hit(view.outfit.cards["推层"])
		await shot("配装对比-"+str(dim.x))
		await hit(view.outfit.tabs["组合"])
		await hit(view.outfit.cards["burn"])
		await shot("组合搭配-"+str(dim.x))
		await hit(view.outfit.tabs["属性"])
		await hit(view.outfit.close_button)
	print("ATTRIBUTES PASS desk navigation at all resolutions")
	
func run():
	if not OS.get_environment("APPDATA").ends_with("OutfitBrowser"):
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
	sim=view.sim
	await steps()
	await seats_test()
	await attributes_test()
	print("DESK COMPLETE")
	sim=null
	view.queue_free()
	await frames(5)
	await root.get_node("AudioManager").drain()
	quit()
