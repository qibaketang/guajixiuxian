extends SceneTree
var game
func _initialize():
	run.call_deferred()

func snap(label):
	if is_instance_valid(game): game.note.hide()
	if DisplayServer.get_name() != "headless":
		for i in 12: await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(preload("res://tests/capture.gd").file(label))==OK)

func press_label(scope,caption):
	for node in scope.find_children("*","Button",true,false):
		if node.text==caption and not node.disabled:
			node.pressed.emit()
			return true
	push_error("Missing enabled button "+caption)
	return false

func run():
	if not OS.get_environment("APPDATA").ends_with("ChangshengUIReview"):
		quit(2)
		return
	var view = load("res://main.tscn").instantiate()
	game = view
	root.add_child(view)
	await process_frame
	if DisplayServer.get_name()!="headless": root.position = Vector2i(-4000,-4000)
	view.set_process(false)
	await snap("山门新版")
	view.start(3,true)
	view.note.visible = false
	assert(view.meditation.visible and not view.art.visible)
	await snap("静修新版")
	var sim = view.sim
	var g = view.g
	for tab in ["洞天","秘境","宝匣","行囊","设置","坊市","静修"]:
		view.show_page(tab)
		await process_frame
		if tab in ["设置","洞天","坊市","宝匣"]: await snap(tab+"初始")
	view.show_page("设置")
	assert(press_label(view.ui,"关闭"))
	var prefs = root.get_node("SettingsManager")
	prefs.load_settings()
	assert(not prefs.battle_text)
	assert(press_label(view.ui,"开启"))
	assert(prefs.battle_text)
	view.show_page("静修")
	assert(view.badges["宝匣"].visible)
	view.show_page("宝匣")
	assert(press_label(view.ui,"开启"))
	assert(g.gears.size()==1 and view.page=="开箱收获")
	await snap("山门赠礼")
	assert(press_label(view.ui,"装入 青梢剑"))
	assert(g.equipped_gear.weapon==1)
	assert(press_label(view.ui,"去换装"))
	assert(press_label(view.hero_window,"卸下"))
	await process_frame
	assert(not g.equipped_gear.has("weapon"))
	assert(not view.badges["宝匣"].visible)
	view.show_page("宝匣")
	await snap("宝匣空页")
	view.show_page("行囊")
	assert(press_label(view.ui,"去试穿"))
	assert(press_label(view.hero_window,"确认穿戴"))
	await process_frame
	assert(view.page=="行囊" and g.equipped_gear.weapon==1)
	# Restore the original empty loadout for the wear preview and combat checks.
	view.equip(1,"weapon")
	view.equip(1,"")
	assert(view.hero_window.picker.current==1 and not view.reliquary.visible)
	await snap("换装对比")
	view.hero_window.dismiss()
	await process_frame
	view.show_page("角色")
	await snap("新卷穿戴")
	view.hero_window.dismiss()
	await process_frame
	view.show_page("秘境")
	await process_frame
	await snap("秘境列表")
	assert(view.scroll.get_v_scroll_bar().max_value<=view.scroll.size.y)
	assert(view.map_cards["realm_ravine"].run.disabled and not view.map_cards["realm_forest"].run.disabled)
	assert(press_label(view.ui,"限次挑战"))
	await snap("挑战预览")
	assert(press_label(view.get_child(-1),"暂不挑战"))
	await process_frame
	assert(sim.r.spent==0 and sim.r.trial=="")
	assert(press_label(view.ui,"掉落预览"))
	await snap("秘境掉落")
	assert(press_label(view.get_child(-1),"返回"))
	await process_frame
	assert(view.ui.focus_behavior_recursive==Control.FOCUS_BEHAVIOR_INHERITED)
	g.token = 0
	g.energy = 0
	assert(press_label(view.ui,"挂机 · 第 1 层"))
	assert(view.page=="交锋")
	sim.advance(2)
	view.refresh()
	assert(not view.meditation.visible and view.art.visible)
	await snap("自动推关")
	view.reward_notice(["forest2"])
	await snap("掉落提醒")
	view.show_page("秘境")
	assert(view.map_cards["realm_forest"].run.text.contains("挂机中"))
	view.activity.pressed.emit()
	assert(view.page=="交锋" and sim.current()=="realm_forest")
	var saved = JSON.parse_string(JSON.stringify(g.to_dict()))
	sim.advance(28800)
	var expected = [g.get_step(),g.crystal,g.chests.duplicate(),sim.battle().level,sim.battle().turn,sim.r.wins]
	print("8h ",expected)
	assert(sim.r.wins>10 and sim.battle().best>=10)
	g.from_dict(saved)
	sim.init()
	sim.resume_game(28800)
	print("offline ",sim.summary)
	var actual = [g.get_step(),g.crystal,g.chests,int(sim.battle().level),int(sim.battle().turn),int(sim.r.wins)]
	print("replay ",actual)
	assert(expected==actual)
	view.show_page("交锋")
	assert(sim.summary.seconds==28800 and sim.summary.capped)
	view.report()
	assert(sim.summary.is_empty())
	await snap("闭关收益")
	assert(press_label(view.get_child(-1),"查看宝匣"))
	await process_frame
	assert(view.page=="宝匣" and sim.current()=="realm_forest")
	view.activity.pressed.emit()
	view.report()
	await snap("修行记录")
	var before_report = g.to_dict().duplicate(true)
	assert(press_label(view.get_child(-1),"回看离线收益"))
	await process_frame
	await process_frame
	assert(view.last_summary.seconds==28800)
	assert(g.to_dict()==before_report)
	assert(press_label(view.get_child(-1),"继续挂机"))
	await process_frame
	var level = sim.battle().level
	g.set_realm(6,1)
	g.recalculate_stats()
	sim.refresh()
	assert(sim.select("realm_ravine"))
	assert(sim.battle().level==1)
	assert(sim.select("realm_forest") and sim.battle().level==level)
	for i in 3:
		assert(sim.select("realm_forest",true))
		while sim.r.trial!="": sim.advance(1)
	assert(not sim.select("realm_forest",true))
	view.show_page("秘境")
	assert(view.map_cards["realm_forest"].trial.disabled)
	assert(sim.select("realm_forest"))
	view.show_page("宝匣")
	await snap("宝匣新版")
	var boxes = 0
	for n in g.chests.values(): boxes += int(n)
	view.open_inventory()
	assert(view.box_count==boxes and view.page=="开箱收获")
	var accounted = 0
	for entry in view.drops.values(): accounted += entry.count
	assert(accounted==boxes)
	for n in g.chests.values(): assert(n==0)
	await snap("开箱收获")
	for kind in ["可升星","术法","法宝","全部"]:
		view.filter_items(kind)
	view.show_page("行囊")
	await snap("行囊新版")
	await process_frame
	var bar = view.scroll.get_v_scroll_bar()
	var offset = clampi(int(bar.max_value-bar.page),0,122)
	view.scroll.scroll_vertical = offset
	assert(view.scroll.scroll_vertical==offset)
	view.show_page("行囊")
	await process_frame
	await process_frame
	assert(view.scroll.scroll_vertical==offset)
	view.filter_items("武器")
	await process_frame
	assert(view.scroll.scroll_vertical==0)
	view.filter_items("全部")
	var count = g.gears.size()
	view.leave()
	view.start(3,false)
	assert(view.g.gears.size()==count)
	assert(view.sim.battle().level==level)
	print("saved gear ",count)
	sim = view.sim
	assert(sim.select(""))
	view.show_page("静修")
	for i in range(1,10):
		g.set_realm(i,1)
		var open = 0
		for k in g.SLOT_KEYS:
			if g.slot_unlocked(k): open+=1
		assert(open==[4,7,10,12,13,14,14,14,14][i-1])
	g.set_realm(6,1)
	g.recalculate_stats()
	sim.refresh()
	for slot in g.SLOT_KEYS:
		var key = g.slot_base(slot)+"_forest"
		if slot=="manual_1": key="g_qingxin"
		if slot=="spell_2": key="spell_ravine"
		if slot=="spell_3": key="spell_mountain"
		if slot=="ring_2": key="ring_ravine"
		if slot=="artifact_2": key="artifact_ravine"
		var uid = 0
		for item in g.gears:
			if item.template==key: uid=item.uid
		if uid==0:
			uid = g.gear_seq
			g.gear_seq += 1
			g.gears.append({"uid":uid,"template":key,"quality":0,"spirit":0,"refine":0,"copies":0,"nurture":0})
		view.inspect_slot(slot,uid)
		assert(view.hero_window.picker.current==uid)
		assert(press_label(view.hero_window,"确认穿戴"))
		if is_instance_valid(view.hero_window): view.hero_window.dismiss()
		await process_frame
	assert(g.equipped_gear.size()==14)
	assert(sim.chase and sim.shield)
	var other = g.equipped_gear.duplicate()
	other.erase("spell_2")
	assert(view.compare_loadout(other).combos.contains("失去 逐影"))
	assert(is_zero_approx(view.compare_loadout(g.equipped_gear).speed))
	view.build("推层",true)
	var sword = g.find_gear(g.equipped_gear.weapon)
	sword.copies = 2
	sword.refine = 0
	view.star(sword.uid)
	await snap("升星预览")
	assert(press_label(view.get_child(-1),"取消"))
	await process_frame
	assert(sword.refine==0 and sword.copies==2)
	view.star(sword.uid)
	assert(press_label(view.get_child(-1),"消耗 1 件并升星"))
	await process_frame
	assert(sword.refine==1 and sword.copies==1)
	view.equip(sword.uid,"weapon")
	assert(not sim.chase)
	view.build("推层",false)
	assert(sim.chase)
	view.show_page("角色")
	await snap("角色全身")
	view.hero_window.dismiss()
	await process_frame
	for cave in root.get_node("DataDB").get_all("caves"):
		g.cave_id = cave
		view.show_page("静修")
		assert(view.meditation.visible)
		await snap(cave+"静修")
	g.cave_id = "cave_01"
	var a = g.find_gear(g.equipped_gear.artifact_1)
	var b = g.find_gear(g.equipped_gear.artifact_2)
	sim.advance(1801)
	assert(g.nurture_level(a)>=1 and g.nurture_level(b)>=1)
	view.show_page("属性")
	await snap("角色属性")
	view.show_page("搭配")
	await snap("搭配预设")
	assert(press_label(view.ui,"组合图鉴"))
	await snap("组合图鉴")
	assert(view.page=="组合")
	var previous = g.equipped_gear.duplicate()
	view.show_page("角色")
	assert(view.hero_window.Picker.apply_slot(view.hero_window,"spell_2",previous.spell_1))
	assert(sim.ability.spell_1.name=="掠影诀")
	assert(view.hero_window.Picker.apply_slot(view.hero_window,"spell_2",previous.spell_2))
	view.hero_window.dismiss()
	await process_frame
	assert(previous==g.equipped_gear)
	view.filter_items("术法","spell_1")
	assert(view.slot_focus=="spell_1")
	view.filter_items("全部")
	var loot_engine=load("res://core/systems/loot_system.gd")
	loot_engine.add_chest("volcano0",100)
	var replacement=-1
	for i in 100:
		var found=loot_engine.open_chest("volcano0")
		if found.gear.template=="spell_volcano":
			replacement=found.gear.uid
			break
	assert(replacement!=-1 and g.equipped_gear==previous)
	var before_swap=g.get_power()
	g.recalculate_stats()
	assert(is_equal_approx(before_swap,g.get_power()))
	view.equip(replacement,"")
	assert(previous==g.equipped_gear)
	view.hero_window.pick("spell_3")
	assert(view.hero_window.picker.current==replacement)
	assert(press_label(view.hero_window,"确认穿戴"))
	await process_frame
	view.equip(previous.ring_2,"ring_2")
	view.equip(previous.artifact_2,"artifact_2")
	var expected_gear=previous.duplicate()
	expected_gear.spell_3=replacement
	expected_gear.erase("ring_2")
	expected_gear.erase("artifact_2")
	assert(expected_gear==g.equipped_gear,str(expected_gear," found ",g.equipped_gear))
	view.build("挑战",true)
	view.build("推层",false)
	assert(previous==g.equipped_gear)
	view.build("静修",true)
	assert(sim.select("realm_mountain"))
	var m = sim.battle()
	m.level = 100
	m.best = 99
	m.stable = 99
	m.recent = {"70":"11111"}
	assert(sim.fallback_level(m,100)==99)
	m.recent = {"96":"11111","98":"11110","99":"10100"}
	assert(sim.fallback_level(m,100)==98)
	sim.spawn("realm_mountain",m)
	view.show_page("交锋")
	await snap("首领战")
	sim.resolve("realm_mountain",m,false,false)
	assert(m.level==98 and m.target==100 and m.retry==180)
	m.retry = 0
	sim.resolve("realm_mountain",m,true,false)
	assert(m.level==100 and m.foe.type=="首领")
	sim.resolve("realm_mountain",m,true,false)
	assert(m.level==101 and m.target==0 and m.life==g.hp_max)
	assert(sim.kind(110)=="精英" and sim.kind(101)=="普通")
	view.leave()
	view.start(3,false)
	assert(g.equipped_gear.size()==14 and view.sim.chase)
	assert(view.sim.r.builds.size()==3)
	view.build("挑战",false)
	assert(expected_gear==g.equipped_gear)
	view.build("静修",false)
	assert(previous==g.equipped_gear)
	view.show_page("交锋")
	assert(g.find_gear(g.equipped_gear.weapon).refine==1)
	assert(g.find_gear(g.equipped_gear.weapon).copies==1)
	assert(view.sim.battle().level==101)
	for i in 10:
		view._process(1.0)
		await process_frame
	view.enter("",false)
	view._process(1.1)
	assert(view.page=="静修")
	view.enter("realm_forest",false)
	assert(view.page=="交锋")
	view._process(1.0)
	var legacy = g.to_dict()
	legacy.erase("journey")
	var save = load("res://core/utils/save_utils.gd")
	assert(save.save_game(2,legacy))
	view.leave()
	view.start(2,false)
	assert(FileAccess.file_exists("user://saves/save_2.json.before_journey"))
	assert(view.sim.current()=="")
	var old_seconds=view.sim.r.seconds
	view.previous_tick=Time.get_ticks_msec()-61000
	view._process(0.016)
	assert(view.sim.r.seconds>=old_seconds+61 and view.last_summary.seconds>=61)
	view.enter("realm_forest",true)
	view.withdraw()
	assert(view.sim.r.trial=="realm_forest")
	view.withdraw()
	assert(view.sim.r.trial=="" and view.sim.r.spent==1 and view.sim.current()=="")
	view.enter("realm_forest",true)
	view.sim.battle().hp=1
	view.sim.attributes["命中"]=105
	view._process(1.1)
	assert(view.sim.r.last_trial.won and view.sim.r.spent==2 and view.page=="静修")
	view.report()
	await snap("挑战战报")
	assert(press_label(view.get_child(-1),"继续挂机"))
	await process_frame
	for id in root.get_node("DataDB").get_all("secret_realms"):
		assert(view.sim.select(id))
		var boss = view.sim.battle()
		boss.level = 100
		boss.best = 99
		view.sim.spawn(id,boss)
		view.show_page("交锋")
		await snap(id+"首领")
		view.sim.advance(20)
		assert(boss.time>=0)
	var db = root.get_node("DataDB")
	var pools = []
	for key in db.get_all("chests"):
		var d = db.get_entry("chests",key)
		if not d.has("pool") or key=="starter": continue
		assert(d.pool.size()==10)
		for tpl in d.pool:
			assert(db.has_entry("gear",tpl))
		if d.grade==0:
			for tpl in d.pool:
				assert(not pools.has(tpl))
				pools.append(tpl)
	assert(pools.size()==100)
	if DisplayServer.get_name()!="headless":
		root.size = Vector2i(1600,900)
		await process_frame
		view.show_page("交锋")
		await snap("战斗大窗")
		root.size = Vector2i(1920,1080)
		await process_frame
		view.show_page("秘境")
		await snap("秘境大窗")
		root.size = Vector2i(1024,768)
		await process_frame
		view.show_page("交锋")
		await snap("四比三战斗")
		root.size = Vector2i(1280,720)
		await process_frame
		view.enter("",false)
		g.set_realm(9,8)
		g.cultivation=g.get_cultivation_required()*.997
		g.crystal=9876543210
		g.recalculate_stats()
		view.sim.refresh()
		view.show_page("静修")
		view.life=0
		view.note.visible=false
		await snap("渡劫静修")
		g.last_save_time=Time.get_unix_time_from_system()
		var old_rev=view.sim.r.seconds
		view.sim.resume_game(28800)
		assert(view.sim.r.seconds-old_rev==28800)
		view.report()
		await snap("渡劫收益")
	print("UI navigation, preview, chest, idle report, map locks PASS")
	print("5 boss mechanics, 100 loot templates PASS")
	print("14 slots, combo, stars, builds, nurture, retry PASS")
	for player in root.get_node("AudioManager").get_children():
		if player is AudioStreamPlayer:
			player.stop()
	var deadline = Time.get_ticks_msec()+250
	while Time.get_ticks_msec()<deadline:
		OS.delay_msec(10)
		await process_frame
	view.queue_free()
	await process_frame
	await process_frame
	print("PASS")
	quit()
