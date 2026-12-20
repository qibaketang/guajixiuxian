extends "res://tests/courtyard.gd"
## Real mouse interaction, synthetic chest inventory, isolated save slot.
func portrait(label):
	aim(Vector2(743,102))
	await frames(6)
	await snap(label)

func run():
	if not OS.get_environment("APPDATA").ends_with("TreasuryTest"):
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
	var db=root.get_node("DataDB")
	var loot=load("res://core/systems/loot_system.gd")
	g.crystal=13800
	g.cultivation=26
	view.refresh()
	await frames(3)
	if DisplayServer.get_name()!="headless":
		root.size=Vector2i(1600,900)
		await frames(5)
		assert(root.size==Vector2i(1600,900))
	var start=g.cave_id
	await route("洞府")
	await hit(view.map_cards.cave_03.pick)
	assert(g.cave_id==start and g.crystal==13800 and view.gallery.active=="cave_03")
	await portrait("洞府对比-1600")
	var price=db.get_entry("caves","cave_03").price
	g.crystal=price
	view.refresh()
	await hit(view.map_cards.cave_03.run)
	assert(g.crystal==0 and g.cave_id=="cave_03" and view.page=="静修")
	await route("秘境")
	var before=sim.r.maps.duplicate(true)
	await hit(view.map_cards.realm_ravine.pick)
	assert(view.map_cards.realm_ravine.run.disabled and view.gallery.trial.disabled)
	assert(sim.current()=="" and sim.r.spent==0 and sim.r.maps==before)
	await hit(find_button("掉落预览"))
	assert(view.get_child(-1) is ColorRect and sim.r.maps==before)
	key(KEY_ESCAPE)
	await frames(3)
	await hit(view.map_cards.realm_forest.run)
	assert(sim.current()=="realm_forest")
	await route("秘境")
	await hit(view.map_cards.realm_mountain.pick)
	assert(sim.current()=="realm_forest" and sim.r.spent==0 and not sim.r.maps.has("realm_mountain"))
	await portrait("秘境画卷-1600")
	print("GALLERY PASS preview, buy once, locked bosses, unchanged activity and attempts")
	seed(6243)
	for pair in [["forest1",13],["forest4",3],["ravine2",7],["forest0",42],["trial_forest4",12],["trial_ravine3",9],["trial_forest1",4]]:
		loot.add_chest(pair[0],pair[1])
	await route("宝匣")
	assert(view.treasury.counts.size()==8)
	await hit(view.treasury.buttons.trial_forest4)
	assert(g.chests.trial_forest4==12)
	await portrait("宝匣陈列-1600")
	await hit(find_button("秘藏"))
	assert(view.treasury.counts.size()==3 and view.box_tab==2)
	loot.add_chest("forest1",2)
	view.refresh()
	await frames(3)
	assert(view.box_tab==2 and view.treasury.counts.size()==3)
	prefs.interface_motion=true
	await hit(find_button("全开本类"))
	assert(view.page=="开箱收获" and view.box_count==25)
	assert(g.chests.forest1==15 and g.chests.starter==1 and g.chests.trial_forest4==0)
	var t=view.treasury
	var total=0
	var best=15
	for uid in t.records:
		var record=view.drops[uid]
		assert(record.best<=best and record.chest.begins_with("trial_"))
		best=record.best
		total+=record.count
	assert(total==25 and t.beam.rare and t.beam.phase<1.0)
	await frames(9)
	await snap("珍品显现-1600")
	aim(Vector2(438,470))
	click(true)
	click(false)
	await frames(2)
	assert(t.beam.phase==1.0 and t.sequence==null)
	await portrait("开匣收获-1600")
	var spent=g.chests.duplicate(true)
	var items=g.gears.duplicate(true)
	await hit(t.buttons[t.records[1]])
	assert(t.focus_key==t.records[1] and t.beam.phase==1.0)
	await hit(find_button("宝匣"))
	assert(view.box_tab==0 and view.treasury.counts.size()==5)
	await hit(find_button("上次收获"))
	assert(view.treasury.replay and view.treasury.beam.phase==1)
	assert(g.chests==spent and g.gears==items and sim.current()=="realm_forest")
	await hit(find_button("宝匣"))
	prefs.interface_motion=false
	await hit(view.treasury.buttons.ravine2)
	await hit(find_button("开一个"))
	assert(view.box_count==1 and g.chests.ravine2==6 and view.treasury.beam.phase==1.0)
	await portrait("单件收获-1600")
	await hit(find_button("宝匣"))
	await hit(view.treasury.buttons.ravine2)
	await hit(find_button("全开本组  ×6"))
	assert(view.box_count==6 and g.chests.ravine2==0 and g.chests.starter==1)
	await hit(find_button("宝匣"))
	await hit(find_button("一键全开"))
	assert(view.box_count==61 and view.treasury.beam.phase==1)
	for n in g.chests.values(): assert(n==0)
	for dim in prefs.get_resolutions():
		if DisplayServer.get_name()!="headless": root.size=dim
		await frames(4)
		await portrait("连开收获-"+str(dim.x))
		await hit(find_button("宝匣"))
		assert(view.treasury.open_all.disabled)
		await hit(find_button("上次收获"))
		assert(view.box_count==61 and view.treasury.replay)
	var current=view.treasury.focus_key
	g.set_realm(6,1)
	view.refresh()
	assert(view.treasury.focus_key==current and view.treasury.beam.phase==1.0)
	# Use the same receipt before and after equipping. Returning must not replay loot.
	t=view.treasury
	var sword=-1
	for uid in t.records:
		if g.find_gear(uid).template=="weapon_forest": sword=uid
	assert(sword!=-1)
	# A second weapon is needed even if the random drops contain only the gift sword.
	var other_sword=g.gear_seq
	g.gear_seq+=1
	g.gears.append({"uid":other_sword,"template":"g_iron_sword","quality":0,"refine":0,"nurture":0,"copies":0,"spirit":0})
	t.select(sword,false)
	await frames(3)
	var gear_count=g.gears.size()
	var boxes=g.chests.duplicate()
	await route("角色")
	await hit(view.hero_window.slots.weapon)
	assert(view.hero_window.picker.tiles.has(other_sword))
	await hit(view.hero_window.picker.tiles[other_sword])
	await hit(find_button("确认穿戴",view.hero_window))
	await hit(view.hero_window.close_button)
	assert(view.treasury==t and t.focus_key==sword)
	await hit(find_button("去试穿",t.details))
	assert(view.hero_window.picker.current==sword)
	await hit(find_button("确认穿戴",view.hero_window))
	await hit(view.hero_window.close_button)
	assert(t.focus_key==sword and t.beam.phase==1.0)
	assert(g.equipped_gear.weapon==sword and find_button("查看角色",t.details)!=null)
	assert(g.gears.size()==gear_count and g.chests==boxes)
	print("RECEIPT PASS targeted hero, same selection, updated actions, no repeat rewards")
	await hit(find_button("行囊详情"))
	assert(view.page=="行囊" and sim.current()=="realm_forest")
	view.leave()
	view.start(1,false)
	assert(view.drops.is_empty() and view.box_count==0 and view.box_selection.is_empty())
	for n in g.chests.values(): assert(n==0)
	prefs.interface_motion=true
	loot.add_chest("forest4",3)
	for n in 3:
		view.unpack("forest4",1)
		var frame=view.treasury
		assert(frame.beam.phase<1.0)
		await frames(29)
		assert(frame.beam.phase==1.0 and not frame.cover.visible)
		assert(g.chests.forest4==2-n and view.box_count==1)
	prefs.interface_motion=false
	if DisplayServer.get_name()!="headless": root.size=Vector2i(1280,720)
	for key_id in db.get_all("chests"): loot.add_chest(key_id,123456 if key_id=="forest4" else 1)
	view.show_page("宝匣")
	await frames(6)
	assert(view.treasury.buttons.size()==56)
	await hit(view.treasury.buttons.forest4)
	await portrait("全品类宝匣-1280")
	var filter = ColorRect.new()
	filter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	filter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var gray = Shader.new()
	gray.code = """shader_type canvas_item;
uniform sampler2D screen_tex: hint_screen_texture, filter_nearest;
void fragment(){
	vec3 base=texture(screen_tex,SCREEN_UV).rgb;
	COLOR=vec4(vec3(dot(base,vec3(0.2126,0.7152,0.0722))),1.);
}"""
	filter.material = ShaderMaterial.new()
	filter.material.shader = gray
	root.add_child(filter)
	await frames(12)
	await snap("宝匣灰度-1280")
	filter.queue_free()
	await frames(2)
	await hit(find_button("赠礼与旧藏"))
	assert(view.treasury.counts.size()==6)
	await hit(view.treasury.buttons.chest_wood)
	await hit(find_button("开启"))
	assert(view.box_count==1 and g.chests.chest_wood==0 and g.chests.forest4==123456)
	print("ARCHIVE PASS all 56 tiles, six-digit balance and old chest")
	print("TREASURY PASS tab, group, single, all, skipped motion, replay, persistence and route")
	view.queue_free()
	await frames(3)
	await root.get_node("AudioManager").drain()
	quit()
