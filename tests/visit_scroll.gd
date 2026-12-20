extends "res://tests/river.gd"
var Save
func stored():
	var hashes=[]
	for i in 4:
		for ext in ["",".bak",".before_lineage",".before_world",".writing"]:
			var path=Save._slot_path(i)+ext
			hashes.append(FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "")
	return hashes

func run():
	if not OS.get_environment("APPDATA").ends_with("VisitRiverTest"):
		quit(2)
		return
	Save=load("res://core/utils/save_utils.gd")
	prefs=root.get_node("SettingsManager")
	prefs.interface_motion=false
	view=load("res://main.tscn").instantiate()
	root.add_child(view)
	view.set_process(false)
	await frames(5)
	await picture("启程-试游")
	for i in [1,2,3]:
		view.start(i,true)
		view.g.crystal=477+i
		view.leave()
		await frames(3)
	var before=stored()
	assert(before[0]=="" and before[5]!="" and before[10]!="" and before[15]!="")
	await hit(find_button("试游天南"))
	await letter("返回山门")
	assert(not view.g.has_save)
	for index in 4:
		var dim=prefs.get_resolutions()[index%3]
		if DisplayServer.get_name()!="headless": root.size=dim
		await frames(5)
		await hit(find_button("试游天南"))
		await picture("试游天南-"+str(dim.x))
		await letter(["御剑天南","双印问火","山门掌印","雪夜守桥"][index])
		await frames(7)
		assert(view.g.current_slot==0 and view.g.realm==6 and view.g.gears.size()==11 and view.g.has_save)
		assert(view.sim.lineage.row(0).merit==144)
		if index==0:
			assert(view.page=="世界" and not view.atlas.model.known(1))
			await hit(view.atlas.regions[1])
			assert(view.atlas.model.known(1))
			await hit(find_button("收起舆图"))
		elif index==1:
			assert(view.page=="行囊" and view.bag_filter=="法宝")
			await picture("试游-借火")
			await letter("启用借火")
			await letter("确认改选")
			await letter("离开")
			var seen=false
			for tick in 120:
				view.sim.advance(1)
				if view.sim.battle().get("temper_notes",[]).any(func(t): return t.contains("火术")): seen=true
				if view.sim.forge.state.last.get("artifact_volcano",[]).any(func(t): return t.contains("火术")): seen=true
			assert(seen,"No fire spell within 120 ticks")
			assert(view.sim.forge.state.active=="artifact_volcano")
			print("SAMPLE TRACK ",view.sim.battle().level," ",view.sim.forge.state.last)
		elif index==2:
			await letter("接掌山门")
			await letter("确认接印")
			await letter("议事")
			await letter("定议")
			await letter("确认定议")
			await letter("返回山门")
			assert(view.sim.lineage.rank_name(0)=="掌门")
		else:
			await picture("试炼塔-开塔")
			await letter("开启试炼塔")
			var line=view.sim.lineage
			for i in 3:
				if DisplayServer.get_name()!="headless": root.size=prefs.get_resolutions()[i]
				await frames(5)
				await picture("试炼塔-第"+str(i+1)+"层")
				await letter(["折枝","赤羽印","玄潮印"][i])
				await letter("推演七回合")
				assert(line.row(2).court.tower==i)
				await picture("试炼塔-失手"+str(i+1))
				await letter(["压阵","镇岳印","磐岩印"][i])
				await letter("推演七回合")
				await picture("试炼塔-过关"+str(i+1))
				await letter("再试一次")
				assert(line.row(2).court.tower==i+1)
				if i<2: await letter("下一层")
			await letter("返回山门")
			await hit(find_button("议事厅"))
			await letter("试炼塔")
			await picture("试炼塔-再访")
			await letter("返回山门")
			assert(view.sim.r.spent==0)
		view.sim.advance(500)
		view.g.autosave()
		await route("设置")
		await picture("试游-结束-"+str(dim.x))
		await hit(find_button("结束试游"))
		assert(view.page=="启程" and not view.g.has_save and before==stored())
		print("TOUR PASS ",dim," no file changed")
	view.start(2,false)
	await frames(2)
	assert(view.g.current_slot==2 and view.g.crystal==479 and view.g.realm==1 and view.g.gears.is_empty())
	assert(not Save.has_save(0))
	view.queue_free()
	await frames(5)
	await root.get_node("AudioManager").drain()
	print("TOUR COMPLETE")
	quit()
