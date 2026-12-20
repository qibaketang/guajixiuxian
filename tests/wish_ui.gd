extends "res://tests/outfit_ui.gd"
func panel():
	assert(view.get_child(-1) is ColorRect)
	return view.get_child(-1).get_child(0)

func atlas_loop():
	await route("秘境")
	view.preview("realm_ravine","mind_ravine")
	await frames(4)
	var book=panel()
	assert(book.pressed_id=="mind_ravine")
	assert(book.buttons.size()==20)
	var saved=sim.r.maps.duplicate(true)
	await shot("藏品图鉴-听雨篇")
	await hit(book.wish_button)
	assert(sim.r.wish==book.pressed_id)
	await hit(book.buttons["weapon_trial_ravine"])
	await hit(book.wish_button)
	assert(sim.r.wish=="weapon_trial_ravine")
	await hit(book.wish_button)
	assert(sim.r.wish=="")
	await hit(book.buttons.mind_ravine)
	await hit(find_button("松间听雨 ›",book))
	assert(view.page=="组合" and view.outfit.selected=="rain")
	await hit(view.outfit.wish_button)
	assert(sim.r.wish=="rain")
	key(KEY_ESCAPE)
	await frames(3)
	assert(view.page=="秘境" and saved==sim.r.maps and sim.r.spent==0)
	for id in db.get_all("secret_realms"):
		view.preview(id)
		await frames(3)
		book=panel()
		assert(book.buttons.size()==20)
		for k in book.buttons.keys():
			book.choose(k)
			await frames(1)
			check_text(book.detail)
		await hit(book.close_button)
		assert(sim.r.wish=="rain" and sim.current()=="")
	print("WISH PASS 100 items, rates, sources, choose, replace, cancel, jump to pair, untouched activity")

func chest_loop():
	g.set_realm(6,1)
	g.recalculate_stats()
	sim.refresh()
	g.chests={"forest2":128,"ravine3":131,"trial_forest4":12,"abyss2":8}
	var seed_before=sim.r.seed
	seed(1542)
	await route("宝匣")
	var t=view.treasury
	await hit(t.buttons.forest2)
	await shot("宝匣-追踪高亮")
	await hit(t.category_buttons[4])
	assert(view.box_tab==4 and view.treasury.counts.size()==2)
	var b=view.treasury
	assert(b.buttons.has("forest2") and b.buttons.has("ravine3"))
	var prior=b.buttons.ravine3
	g.chests.ravine3+=1
	view.refresh()
	assert(view.treasury==b and prior==b.buttons.ravine3)
	await hit(b.buttons.ravine3)
	await hit(find_button("掉落预览"))
	assert(panel().pressed_id=="mind_ravine")
	await hit(panel().close_button)
	await shot("宝匣-只开相关")
	await hit(view.treasury.open_all)
	assert(view.box_count==260 and g.chests.trial_forest4==12 and g.chests.abyss2==8)
	assert(view.loot_note.wish.complete and view.loot_note.wish.id=="rain")
	assert(sim.r.seed==seed_before and sim.current()=="" and g.equipped_gear.is_empty())
	await shot("开匣-追踪集齐")
	t=view.treasury
	assert(g.find_gear(t.focus_key).template in ["g_qingxin","mind_ravine"])
	await hit(t.result_filters["组合"])
	assert(t.buttons.size()==t.result_groups["组合"].size())
	await hit(t.footer)
	assert(view.page=="组合" and view.outfit.selected=="rain" and view.outfit.plan.ready)
	await hit(view.outfit.pair_button)
	assert("rain" in sim.combos)
	await hit(view.outfit.close_button)
	assert(view.page=="开箱收获" and view.treasury.replay and sim.Wish.info(sim).worn)
	await hit(view.treasury.result_filters["可升星"])
	await shot("开匣-可升星")
	assert(g.chests.abyss2==8 and g.chests.trial_forest4==12)
	print("WISH PASS selected chest groups, inventory live updates, 260 relevant rolls, feedback, equip pair and replay")
	
func upgrade_loop():
	var t=view.treasury
	var item=g.find_gear(t.focus_key)
	assert(t.promote_action!=null)
	var n=int(item.copies)
	var level=int(item.refine)
	await hit(t.promote_action)
	assert(panel().target==level+1)
	await hit(panel().cancel)
	assert(item.copies==n and item.refine==level)
	await hit(t.promote_action)
	var rank=panel().top
	await hit(panel().steps[rank])
	var cost=(1<<rank)-(1<<level)
	assert(panel().quote.cost==cost)
	await shot("升星-多星对比")
	await hit(panel().confirm)
	assert(view.page=="开箱收获" and view.treasury.replay and item.copies==n-cost and item.refine==rank)
	var extra
	for obj in g.gears:
		if obj.template=="artifact_forest": extra=obj
	assert(extra!=null)
	extra.copies=31
	extra.refine=0
	extra.nurture=4500.
	g.equipped_gear.artifact_1=extra.uid
	g.recalculate_stats()
	sim.refresh()
	view.show_page("行囊")
	view.star(extra.uid)
	await frames(3)
	await hit(panel().steps[5])
	var saved=panel().quote.duplicate()
	var expected=extra.duplicate()
	expected.refine=5
	var power=g.power_of(g.stats_with(g.equipped_gear,null,expected))
	await shot("升星-法宝五星")
	await gray_check("法宝升星")
	g.current_slot=-1
	var before=g.to_dict().duplicate(true)
	await hit(panel().confirm)
	assert(extra.refine==0 and extra.copies==31 and "退回" in panel().effect.text)
	assert(g.to_dict()==before)
	g.current_slot=2
	await hit(panel().confirm)
	assert(extra.copies==0 and extra.refine==5 and extra.nurture==4500.)
	assert(g.get_power()==power and sim.ability.artifact_1.stars==5)
	var stars=load("res://core/systems/star_refinement.gd")
	assert(not stars.commit(sim,saved))
	for rank1 in range(5):
		for rank2 in range(rank1+1,6):
			var total=0
			for r in range(rank1,rank2): total+=1<<r
			assert(stars.cost(rank1,rank2)==total)
	assert(stars.highest({"template":"mind_forest","quality":2,"refine":0,"copies":100})==0)
	assert(g.autosave())
	view.leave()
	view.start(2,false)
	var loaded=g.find_gear(extra.uid)
	assert(loaded.refine==5 and loaded.copies==0 and loaded.nurture>=4500.)
	print("UPGRADE PASS every step sum, cancel, receipt shortcut, 5-star thresholds, refusal rollback, stale proposal, save/reload")
	
func run():
	if not OS.get_environment("APPDATA").ends_with("WishBrowser"):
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
	await atlas_loop()
	await chest_loop()
	await upgrade_loop()
	print("WISH COMPLETE")
	sim=null
	view.queue_free()
	await frames(5)
	await root.get_node("AudioManager").drain()
	quit()
