extends SceneTree
## D48. All fixtures are built from actual saves, under a separate userdata directory.
const FOREST = "realm_forest"
const Capture = preload("res://tests/capture.gd")
var view
var g
var save
var sim

func _initialize():
	run.call_deferred()

func run():
	if not OS.get_environment("APPDATA").ends_with("BixiaoReturn"):
		quit(2)
		return
	g = root.get_node("GameState")
	save = load("res://core/utils/save_utils.gd")
	root.get_node("SettingsManager").interface_motion = false
	view = load("res://main.tscn").instantiate()
	root.add_child(view)
	view.set_process(false)
	if DisplayServer.get_name()!="headless":
		root.size = Vector2i(1600,900)
	await process_frame
	if not await meditation() or not await progress() or not await fallback() or not await pairing():
		quit(1)
		return
	view.queue_free()
	await process_frame
	await root.get_node("AudioManager").drain()
	print("D48 RETURN LOOP PASS")
	quit()

func snap(title):
	if DisplayServer.get_name()=="headless": return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img = root.get_texture().get_image()
	assert(img.save_png(Capture.file(title))==OK)

func fresh(slot=1,realm=1):
	view.start(slot,true)
	g.set_realm(realm,1)
	g.talent_id = "talent_jingxin_common"
	g.recalculate_stats()
	sim = view.sim
	sim.r.root = "金"
	sim.rng.seed = 4263
	sim.r.seed = str(sim.rng.state)
	sim.refresh()
	view.life = 0
	view.note.hide()

func at_level(level):
	assert(sim.select(FOREST))
	var m = sim.battle()
	m.level = level
	m.best = level-1
	m.stable = level-1
	sim.spawn(FOREST,m)
	return m

func snapshot():
	return JSON.parse_string(JSON.stringify(g.to_dict(),"",true,true))

func restore(state):
	g.from_dict(state.duplicate(true))
	sim = load("res://journey.gd").new()
	sim.init()
	view.sim = sim
	view.last_summary.clear()
	view.life = 0
	view.note.hide()

func login_after(seconds):
	var slot = g.current_slot
	var state = snapshot()
	state.last_save_time = Time.get_unix_time_from_system()-seconds
	assert(save.save_game(slot,state))
	view.start(slot,false)
	sim = view.sim

func press(label,scope=null):
	if not scope: scope = view.ui
	for button in scope.find_children("*","Button",true,false):
		if button.text==label and not button.disabled:
			button.pressed.emit()
			return true
	return false

func close_report():
	assert(view.get_child(-1) is ColorRect)
	assert(root.gui_get_focus_owner().text=="继续挂机")
	assert(press("继续挂机",view.get_child(-1)))
	await process_frame
	assert(view.get_child(-1)==view.note)
	return true

func replay(times):
	var original = snapshot()
	for i in times:
		view.report()
		assert(press("回看离线收益",view.get_child(-1)))
		await process_frame
		await process_frame
		assert(await close_report())
		assert(original==snapshot())
	return true

func meditation():
	fresh(1)
	g.cave_id = "cave_03"
	g.owned_caves.append("cave_03")
	g.cultivation = 20.0
	sim.refresh()
	var initial = snapshot()
	sim.advance(28800)
	var end = [g.get_step(),g.cultivation,g.hp_max,int(sim.r.still_seconds),sim.r.seed]
	restore(initial)
	login_after(36000)
	var receipt = view.last_summary.duplicate(true)
	assert(receipt.elapsed>=36000 and receipt.seconds==28800 and receipt.capped)
	assert(receipt.location=="听雨洞" and receipt.track.is_empty())
	assert(receipt.before.balance==20 and receipt.after.balance==g.cultivation)
	assert(receipt.after.step>receipt.before.step and receipt.after.hp>receipt.before.hp)
	assert(receipt.coins==0 and receipt.loot.is_empty() and receipt.wins==0)
	var actual = [g.get_step(),g.cultivation,g.hp_max,int(sim.r.still_seconds),sim.r.seed]
	assert(end==actual,str([end,actual]))
	await snap("听雨洞归来")
	assert(await close_report())
	assert(view.page=="静修" and sim.current()=="" and g.cave_id=="cave_03")
	assert(await replay(4))
	login_after(0)
	assert(view.get_child(-1)==view.note and view.last_summary.place=="cave_03")
	assert(await replay(2))
	sim.advance(1)
	assert(sim.r.still_seconds==28801 and g.cave_id=="cave_03")
	print("CAVE PASS 10h capped to 8h = live, 6 replays without claims, ",receipt.realm," HP ",receipt.hp)
	return true

func progress():
	fresh(2,6)
	assert(view.last_summary.is_empty())
	at_level(18)
	login_after(9)
	var data = view.last_summary
	assert(view.page=="交锋" and data.track.start==18 and data.track.level==27)
	assert(data.track.new==9 and data.track.best==26 and data.track.target==0)
	assert(data.wins==9 and data.coins==g.crystal and sim.battle().level==27)
	await snap("幽林推层归来")
	assert(await close_report())
	assert(await replay(3))
	sim.advance(1)
	assert(sim.battle().level>=27 and sim.r.seconds==10)
	assert(view.last_summary.track.level==27)
	print("ADVANCE PASS ",data.route,", no manual next floor or duplicate settlement")
	return true

func fallback():
	fresh(3)
	var m = at_level(100)
	m.recent = {"98":"11111","99":"00100"}
	# A nearly defeated player abandons the boss for the proven fallback floor.
	m.life = 1
	m.stable = 98
	login_after(4)
	m = sim.battle()
	var d = view.last_summary
	assert(d.track.start==100 and d.track.level==98 and d.track.target==100)
	assert(d.track.retry>0 and d.track.retry<=180 and d.track.new==0)
	assert("重试第 100 层" in view.subtitle.text and "回刷第 98 层" in d.route)
	await snap("幽林回刷归来")
	assert(await close_report())
	assert(await replay(2))
	m.retry = 0
	view.update_battle()
	assert("本场结束后" in view.subtitle.text)
	await snap("幽林待战")
	var n = 0
	while m.level!=100 and n<120:
		sim.advance(1)
		n += 1
	assert(m.level==100 and m.turn==0 and sim.r.spent==0)
	sim.resume_game(405)
	assert(m.target==100 and m.recent["100"].ends_with("000") and sim.r.spent==0)
	print("RETRY PASS ",d.route,", pending battle completed before retry, two more cycles without trial charges")
	return true

func add_item(template):
	var uid = g.gear_seq
	g.gear_seq += 1
	g.gears.append({"uid":uid,"template":template,"quality":3,"refine":0,"nurture":0,"copies":0,"spirit":0})
	return uid

func pairing():
	fresh(2,2)
	g.equipped_gear.armor = add_item("armor_forest")
	var mind = add_item("mind_forest")
	g.recalculate_stats()
	sim.refresh()
	var m = at_level(200)
	var original = snapshot()
	sim.advance(2)
	var raw = m.life
	sim.advance(1)
	var hurt = raw-m.life
	var health = m.hp
	sim.advance(1)
	var normal = health-m.hp
	assert(hurt>0 and normal>0 and sim.tide_rebound==0 and m.turn==4)
	restore(original)
	m = sim.battle()
	assert(g.slot_unlocked("mind") and not sim.shield and view.gear_destination(mind)=="mind")
	view.show_page("行囊")
	await snap("一件成组")
	view.reliquary.choose(mind)
	assert(view.reliquary.card.target=="mind" and "回澜" in view.reliquary.card.effect.text)
	await snap("回澜换装预览")
	assert(press("×",view.reliquary) and view.page=="交锋")
	view.show_page("行囊")
	assert(g.equipped_gear.size()==1 and not sim.shield and m.turn==0)
	assert(press("去试穿",view.reliquary.card))
	assert(press("确认穿戴",view.hero_window))
	await process_frame
	assert(view.note.text.contains("激活 回澜") and "已激活" in view.reliquary.card.effect.text)
	assert(g.equipped_gear.size()==2 and g.equipped_gear.mind==mind and sim.shield and sim.combos==["tide"])
	assert(g.equipped_gear.armor==original.equipped_gear.armor and m.foe==original.journey.maps[FOREST].foe)
	assert(m.turn==0 and sim.r.seed==original.journey.seed)
	view.life = 0
	view.note.hide()
	assert(press("×",view.reliquary) and view.page=="交锋")
	var paired = snapshot()
	sim.advance(2)
	var before = m.life
	sim.advance(1)
	var blocked = before-m.life
	var charge = sim.tide_charge(g.hp_max)
	assert(blocked<hurt and sim.tide_absorbed==hurt-blocked and m.shield==charge)
	assert("回澜抵挡" in sim.logline)
	view.update_battle()
	await snap("回澜第三回合")
	var ready = snapshot()
	health = m.hp
	sim.advance(1)
	assert(m.turn==4 and m.shield==0 and sim.tide_rebound==charge and "回澜反震" in sim.logline)
	assert(health-m.hp==normal+charge)
	view.update_battle()
	await snap("回澜反震")
	var live = snapshot()
	restore(paired)
	sim.resume_game(4)
	assert(snapshot().journey==live.journey)
	restore(ready)
	login_after(0)
	assert(sim.shield and sim.battle().shield==charge)
	sim.advance(1)
	assert(sim.tide_rebound==charge and sim.battle().hp==live.journey.maps[FOREST].hp)
	restore(ready)
	m = sim.battle()
	sim.attributes["命中"]=0
	sim.advance(1)
	assert(m.shield==charge and sim.tide_rebound==0)
	sim.attributes["命中"]=105
	sim.advance(1)
	assert(m.shield==0 and sim.tide_rebound==charge)
	restore(ready)
	sim.select("")
	view.show_page("行囊")
	view.equip(mind,"mind")
	assert(not sim.shield and "失去组合" in view.note.text)
	assert(sim.select(FOREST) and sim.battle().shield==0)
	sim.advance(1)
	assert(sim.tide_rebound==0 and sim.battle().hp==health-normal)
	print("TIDE PASS real forest 200, same RNG, R3 damage ",hurt," -> ",blocked,", R4 hit ",normal," -> ",normal+charge,", reload/miss/removal/live-offline equal")
	return true
