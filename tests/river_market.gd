extends "res://tests/river.gd"
func run():
	if not OS.get_environment("APPDATA").ends_with("RiverTest"): quit(2); return
	await isolated()
	var sim=view.sim
	var book=sim.river
	var g=view.g
	g.crystal=799
	view.move_in("cave_02")
	assert(g.cave_id=="cave_01" and g.crystal==799)
	g.crystal=800
	view.move_in("cave_02")
	assert(g.cave_id=="cave_02" and g.crystal==0)
	view.move_in("cave_01")
	g.crystal=119
	await route("坊市")
	assert(not book.buy(0))
	await picture("常售货单")
	await hit(find_button("访松针集"))
	assert(view.market_index==0 and book.state.market0)
	await picture("松针集-温芦")
	await hit(find_button("购入   120 晶石"))
	assert(find_button("确认购入").disabled and not book.buy(0))
	g.add_crystal(1)
	view.refresh()
	await hit(find_button("确认购入"))
	assert(g.crystal==0 and book.owned(0) and not book.buy(0))
	await hit(find_button("布置洞府"))
	await letter("摆在松风台")
	assert(book.placed(0) and not book.placed(0,"cave_02"))
	await picture("洞府收藏-芦花灯")
	await letter("青云洞")
	await letter("摆在青云洞")
	await letter("收回卷中")
	assert(book.placed(0) and not book.placed(0,"cave_02"))
	await letter("收起画卷")
	key(KEY_ESCAPE)
	await frames(3)
	assert(view.page=="静修" and view.meditation.decorations.has(0))
	await picture("松风台-渡灯")
	g.crystal=1548
	g.set_realm(3,1)
	g.recalculate_stats()
	sim.refresh()
	await route("世界")
	var model=view.atlas.model
	assert(model.explore(1) and model.explore(2))
	for i in 3:
		view.enter_market(i)
		await frames(2)
		await hit(find_button("常售"))
		view.buy("rune_attack")
	assert(g.crystal==0 and g.upgrades.rune_attack==3)
	print("AF61 PASS cave 799/800 and 3 purchases across towns = 1548")
	g.crystal=1220
	var base_rate=sim.sitting_rate
	var stats=g.get_power()
	for i in [1,2]:
		await hit(find_button(book.MARKETS[i]))
		await hit(find_button("购入   %d 晶石"%book.FURNITURE[i][1]))
		await hit(find_button("确认购入"))
		await hit(find_button("布置洞府"))
		await letter("摆在松风台")
		await letter("收起画卷")
	assert(g.crystal==0 and book.layout().size()==3)
	g.add_crystal(4000)
	for i in 3: assert(not book.buy(i))
	assert(g.crystal==4000)
	assert(book.read_old())
	await route("世界")
	model=view.atlas.model
	assert(book.visit("town",model) and book.consult() and book.visit("yard",model))
	view.show_page("洞天")
	await frames(3)
	await hit(find_button("洞府陈设"))
	await letter("百年船模")
	await letter("摆在松风台")
	assert(book.placed(3) and not book.placed(2) and book.owned(2))
	assert(book.layout().size()==3 and book.layout("cave_02").is_empty())
	assert(sim.sitting_rate==base_rate and g.get_power()==stats)
	await picture("洞府陈设-船模")
	await letter("收起画卷")
	view.leave()
	view.start(1,false)
	sim=view.sim
	book=sim.river
	await frames(3)
	assert(book.placed(3) and not book.placed(2) and book.owned(2) and book.owned(0))
	assert(book.layout().size()==3 and g.crystal==4000)
	assert(view.meditation.decorations.size()==3)
	print("AF63 PASS four keepsakes, two layouts, exact prices, reload, unchanged stats")
	for cave in ["cave_01","cave_02","cave_03","cave_04"]:
		g.add_crystal(9000)
		view.move_in(cave)
		for i in [0,1,2 if cave in ["cave_02","cave_04"] else 3]:
			if not book.placed(i): assert(book.exhibit(i))
		view.show_page("静修")
		await picture("陈设-"+cave)
		key(KEY_H)
		await picture("陈设赏景-"+cave)
		key(KEY_H)
		await frames(2)
	assert(book.decide("w01","herbs"))
	assert(book.decide("w02","cart"))
	assert(book.decide("w03","rubbing"))
	var stage=sim.track("realm_forest")
	stage.level=100
	sim.spawn("realm_forest",stage)
	stage.turn=3
	stage.poison=1
	sim.attributes["闪避"]=0
	sim.retaliation(stage,true)
	assert(book.state.cleanse.turn==3 and stage.poison==0)
	stage=sim.track("realm_ravine")
	stage.level=100
	sim.spawn("realm_ravine",stage)
	stage.foe.atk=g.hp_max*.7+g.defense
	stage.turn=1
	sim.retaliation(stage,false)
	assert(book.state.peril.turn==1)
	for dim in prefs.get_resolutions():
		if DisplayServer.get_name()!="headless": root.size=dim
		await frames(5)
		for i in 3:
			view.enter_market(i)
			await frames(2)
			await picture(book.MARKETS[i]+"-"+str(dim.x))
			await hit(find_button(view.village.CLUES[i]))
			await picture(book.MARKETS[i]+"-指点-"+str(dim.x))
			await hit(find_button("收起指点"))
			await hit(find_button("布置洞府"))
			await picture(book.MARKETS[i]+"-藏品-"+str(dim.x))
			await letter("收起画卷")
		print("TOWN PASS ",dim)
	view.queue_free()
	await frames(4)
	await root.get_node("AudioManager").drain()
	quit()
