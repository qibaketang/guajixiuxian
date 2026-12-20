extends "res://tests/courtyard.gd"
## Check real keyboard/mouse navigation, scrolling, inventory integrity and the wear preview.
var db
var g
var ids={}
func seed_items(place):
	for trial in [false,true]:
		var pool=db.get_entry("chests",("trial_" if trial else "")+place+"0").pool
		for template in pool:
			var uid = g.gear_seq
			g.gear_seq += 1
			ids[template]=uid
			g.gears.append({"uid":uid,"template":template,"quality":uid%12,"refine":uid%3,"nurture":3690,"copies":5 if uid%4==0 else 0,"spirit":0})
func named(title):
	for b in view.ui.find_children("*","Button",true,false):
		if b.accessibility_name==title: return b
	assert(false,"missing "+title)
	return null
func shot(title):
	aim(Vector2(755,123))
	view.life=0
	view.note.hide()
	await frames(4)
	await snap(title)
	await frames(3)

func inspect_picker(slot):
	var previous=view.page
	var hero=view.hero_window
	var target=hero.slots[slot]
	aim(target.get_global_rect().get_center())
	await frames(4)
	assert(root.gui_get_hovered_control()==target)
	await hit(target)
	assert(view.page==previous and is_instance_valid(hero.picker) and hero.picker.slot==slot)
	key(KEY_ESCAPE)
	await frames(3)
	assert(view.page==previous and view.hero_window==hero and not is_instance_valid(hero.picker))

func run():
	if not OS.get_environment("APPDATA").ends_with("JadeInventory"):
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
	await shot("初入仙门")
	await inspect_picker("weapon")
	key(KEY_ESCAPE)
	await frames(3)
	assert(view.page=="静修" and not is_instance_valid(view.hero_window))
	await route("行囊")
	await hit(view.reliquary.filters["法宝"])
	assert(view.reliquary.tiles.size()==0)
	view.preview("realm_forest","artifact_forest")
	await frames(3)
	assert(view.get_child(-1) is ColorRect)
	key(KEY_ESCAPE)
	await frames(4)
	assert(g.gears.is_empty() and g.chests.starter==1 and view.sim.current()=="")
	g.set_realm(6,1)
	g.crystal=27602
	g.cultivation=g.get_cultivation_required()*.421
	seed_items("forest")
	g.equipped_gear={"weapon":ids.weapon_forest,"armor":ids.armor_forest,"mind":ids.mind_forest,"artifact_1":ids.artifact_forest}
	for k in ["hat","neck","boots"]: g.equipped_gear[k]=ids[k+"_forest"]
	g.equipped_gear["manual_1"]=ids.g_qingxin
	g.equipped_gear["spell_1"]=ids.spell_forest
	g.equipped_gear["ring_1"]=ids.ring_forest
	g.recalculate_stats()
	view.sim.refresh()
	view.show_page("静修")
	var worn_id=ids.armor_forest
	var before=g.equipped_gear.duplicate()
	for dim in prefs.get_resolutions():
		if DisplayServer.get_name()!="headless": root.size=dim
		await frames(4)
		var previous=view.page
		await route("角色")
		await shot("角色总览-"+str(dim.x))
		await inspect_picker("armor")
		view.browsed["行囊"]=worn_id
		await hit(view.hero_window.close_button)
		await route("行囊")
		assert(view.page=="行囊" and view.reliquary.current==worn_id)
		await shot("行囊藏品-"+str(dim.x))
		await hit(named("关闭行囊"))
		assert(view.page==previous)
		await route("行囊")
		await hit(view.reliquary.filters["法宝"])
		await shot("法宝蕴养-"+str(dim.x))
		assert(view.reliquary.tiles.size()==2)
		await hit(view.reliquary.filters["术法"])
		await shot("行囊术法-"+str(dim.x))
		assert(view.reliquary.tiles.size()==6)
		view.preview("realm_ravine","mind_ravine")
		await frames(3)
		if dim.x==1600: await shot("听雨篇寻访")
		assert(view.get_child(-1) is ColorRect)
		key(KEY_ESCAPE)
		await frames(4)
		assert(g.equipped_gear==before and g.gears.size()==20 and view.sim.current()=="")
		await hit(named("关闭行囊"))
		print("PORTRAIT / COLLECTION PASS ",dim)
	for region in ["ravine","mountain","volcano","abyss"]: seed_items(region)
	view.navigate("行囊")
	await frames(4)
	var last=g.gears[-1]
	var b=view.reliquary.tiles[last.uid]
	b.grab_focus()
	await frames(5)
	key(KEY_ENTER)
	await frames(3)
	assert(view.scroll.scroll_vertical>0 and view.reliquary.current==last.uid)
	var offset=view.scroll.scroll_vertical
	await hit(view.reliquary.card.try_button)
	assert(view.hero_window.picker.current==last.uid and not view.reliquary.visible)
	await hit(find_button("返回行囊",view.hero_window))
	assert(view.reliquary.visible and view.scroll.scroll_vertical==offset and view.reliquary.current==last.uid)
	await hit(find_button("来源"))
	assert(view.get_child(-1) is ColorRect)
	key(KEY_ESCAPE)
	await frames(4)
	assert(view.page=="行囊" and view.reliquary.current==last.uid and view.scroll.scroll_vertical==offset)
	await hit(find_button("可升星"))
	assert(view.reliquary.current>=0)
	var item=g.find_gear(view.reliquary.current)
	var count=item.copies
	var level=int(item.refine)
	var bag=view.reliquary
	await hit(find_button("升星"))
	key(KEY_ESCAPE)
	await frames(3)
	assert(item.copies==count and item.refine==level)
	await hit(find_button("升星"))
	await hit(find_button("消耗 %d 件并升星"%(1<<level),view.get_child(-1)))
	assert(item.refine==level+1 and item.copies==count-(1<<level))
	assert(view.reliquary==bag and view.bag_filter=="可升星")
	assert(bag.tiles.has(item.uid)==(item.copies>=(1<<int(item.refine))))
	assert(g.gears.size()==100 and g.equipped_gear==before)
	print("RELIQUARY PASS 100 items, keyboard scroll and selection, preview cancel, upgrade exactly once")
	view.queue_free()
	await frames(3)
	await root.get_node("AudioManager").drain()
	quit()
