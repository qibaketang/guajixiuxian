extends "res://tests/river.gd"
const FIRE="artifact_volcano"
const ROCK="artifact_trial_mountain"

func wear(template,slot,stars=0):
	var g=view.g
	g.gears.append({"uid":g.gear_seq,"template":template,"quality":1,"refine":stars,"copies":0,"nurture":357.,"spirit":0})
	g.equipped_gear[slot]=g.gear_seq
	g.gear_seq+=1
	g.recalculate_stats()
	view.sim.refresh()

func tile(caption):
	for b in view.get_child(-1).find_children("*","Button",true,false):
		if b.accessibility_name=="器谱"+caption:
			await hit(b)
			check_text()
			return
	assert(false,"missing seal "+caption)

func run():
	if not OS.get_environment("APPDATA").ends_with("ForgeRiverTest"):
		quit(2)
		return
	await isolated()
	var g=view.g
	var sim=view.sim
	var f=sim.forge
	var db=root.get_node("DataDB")
	await route("坊市")
	await hit(find_button("百炉巷"))
	assert(find_button("元婴可辨识",view.get_child(-1)).disabled)
	await letter("试读战谱")
	await tile("赤羽印")
	await picture("试读-无后续火术")
	await letter("离开")
	assert(not f.state.visited and f.state.active=="")
	g.set_realm(6,1)
	wear(FIRE,"artifact_1",3)
	wear(ROCK,"artifact_2")
	wear("spell_volcano","spell_1")
	g.auto_breakthrough=false
	view.show_page("坊市")
	await frames(3)
	await hit(find_button("百炉巷"))
	await picture("百炉巷-见闻烬")
	await letter("拜访闻烬")
	await tile("赤羽印")
	await letter("启用借火")
	await letter("再想想")
	assert(f.state.active=="")
	await letter("启用借火")
	await picture("借火-确认")
	await letter("确认改选")
	assert(f.state.active==FIRE)
	await letter("离开")
	view.build("推层",true)
	await frames(2)
	await route("坊市")
	await hit(find_button("百炉巷"))
	await letter("已访 · 打开器谱")
	await tile("镇岳印")
	await letter("启用裂山")
	await letter("确认改选")
	assert(f.state.active==ROCK)
	await letter("离开")
	view.build("挑战",true)
	await frames(2)
	view.build("推层",false)
	await frames(2)
	assert(f.state.active==FIRE)
	view.build("挑战",false)
	await frames(2)
	assert(f.state.active==ROCK)
	view.build("推层",false)
	await frames(2)
	assert(f.state.active==FIRE)
	view.enter("realm_forest",false)
	await frames(3)
	var battle=sim.battle()
	battle.hp=9999999
	battle.foe.max=battle.hp
	sim.attributes["命中"]=120.
	sim.advance(4)
	view.refresh()
	assert(battle.pending=="借火")
	await picture("交锋-借火")
	await hit(find_button("战斗记录"))
	await letter("器性记录")
	await frames(3)
	var panel=view.get_child(-1).get_child(0)
	assert(panel.real and panel.ledger_rows[1].text.contains("等待"))
	sim.advance(3)
	await frames(4)
	assert(panel.ledger_rows[1].text.contains("火术"))
	await picture("借火-实战记录")
	await letter("离开")
	await route("坊市")
	for dim in prefs.get_resolutions():
		if DisplayServer.get_name()!="headless": root.size=dim
		await frames(5)
		await hit(find_button("百炉巷"))
		await picture("百炉巷-"+str(dim.x))
		await letter("已访 · 打开器谱")
		for k in sim.Temper.EFFECTS:
			await tile(db.get_entry("gear",k).name)
			if k in [FIRE,ROCK,"artifact_forest","artifact_trial_volcano"]:
				await picture(sim.Temper.title(k)+"-演练-"+str(dim.x))
		await letter("离开")
		print("FORGE WINDOWS PASS ",dim)
	await hit(find_button("百炉巷"))
	await letter("已访 · 打开器谱")
	await letter("恢复守常")
	await letter("确认改选")
	await letter("离开")
	assert(f.state.active=="" and battle.temper==FIRE)
	view.queue_free()
	await frames(5)
	await root.get_node("AudioManager").drain()
	print("FORGE UI COMPLETE")
	quit()
