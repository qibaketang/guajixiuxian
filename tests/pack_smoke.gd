extends SceneTree
## Independent entry test against an exported --main-pack, no project files
## required outside the pack except this launcher.
func _initialize():
	run.call_deferred()

func run():
	if not OS.get_environment("APPDATA").ends_with("ReleaseTour"):
		quit(2)
		return
	assert(ProjectSettings.get_setting("application/config/version")=="0.35.4")
	var main=load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var visit=load("res://ui/visit_scroll.gd")
	main.start(0,true)
	var sequence=main.meditation.qi.frames
	for tide in [false,true]:
		var opened=sequence.open(tide)
		assert(opened)
		var count=sequence.TIDE_COUNT if tide else sequence.GENTLE_COUNT
		for frame in count:
			var decoded=sequence.sample(float(frame)/sequence.FPS,main.meditation.palm,1.)
			assert(decoded and sequence.index==frame)
		sequence.clear()
		print("PACK PASS sequence ",count)
	main.g.talent_id="talent_fuyuan_yellow"
	main.sim.refresh()
	main.sim.advance(60)
	assert(main.g.sub_level==2 and main.g.growth_ticks()==0)
	main.sim.advance(2370)
	assert(main.g.gate_ready() and main.g.Storm.status(main.g).odds==1000)
	main.leave()
	await process_frame
	print("PACK PASS growth 60s / 2430s")
	for i in 7:
		visit.begin(main,i)
		for frame in 6: await process_frame
		assert(main.g.has_save and main.g.current_slot==0)
		if i==0:
			assert(main.page=="世界")
			assert(main.atlas.model.explore(1))
			main.atlas.show_site(4)
		elif i==6:
			assert(main.g.realm==1 and main.g.Storm.status(main.g).odds==500)
			main.open_storm()
			main.storm.back()
			await process_frame
			assert(main.g.gate_ready())
		elif i==5:
			assert(main.page=="静修" and main.g.gate_ready() and main.storm_button.visible)
			main.open_storm()
			main.storm.confirm()
			for frame in 68: await process_frame
			assert(main.g.realm==3 and not main.g.gate_ready() and main.storm.result.won)
			main.storm.finish()
			main.storm.back()
			await process_frame
		elif i==4:
			var journal=main.get_child(-1).get_child(-1)
			assert(journal.page==2 and journal.last_event.level==400 and not journal.last_event.win)
			journal.switch(3)
			assert(journal.estimates.size()==4 and journal.estimates["挑战"].wins>journal.estimates["当前"].wins)
			journal.pick("挑战")
			journal.open_presets()
			for frame in 4: await process_frame
			assert(main.page=="搭配" and main.outfit.selected=="挑战")
			main.outfit.accept_button.pressed.emit()
			assert("sea" in main.sim.combos)
			main.show_page("行囊")
			main.reliquary.card.try_button.pressed.emit()
			await process_frame
			assert(main.hero_window.fitting_from_bag and not main.reliquary.visible)
			main.hero_window.back()
			await process_frame
			assert(main.reliquary.visible)
			for page in ["属性","组合"]:
				main.show_page(page)
				await process_frame
				assert(is_instance_valid(main.outfit))
			main.show_page("宝匣")
			main.open_inventory()
			assert(main.page=="开箱收获" and main.box_count>0)
			await process_frame
			main.preview("realm_forest")
			await process_frame
			assert(main.get_child(-1).get_child(0).buttons.size()==20)
			main.get_child(-1).queue_free()
		else:
			var panel=main.get_child(-1).get_child(0)
			if i==1:
				assert(main.page=="行囊" and main.bag_filter=="法宝")
				panel.select("artifact_volcano")
				panel.propose("artifact_volcano")
				panel.apply_now()
				assert(main.sim.forge.state.active=="artifact_volcano")
			if i==2:
				panel.ask("head",true)
				panel.commit()
				assert(main.sim.lineage.rank_name(0)=="掌门")
				panel.flip(2)
				panel.ask("policy",1)
				panel.commit()
				assert(main.sim.lineage.row(0).court.policy==1)
			if i==3:
				panel.start_tower()
				for step in 3:
					panel.select_stage(step)
					panel.select_kit([1,0,2][step])
					panel.test_kit()
					assert(panel.report.won and panel.report.first)
			panel.dismiss()
		await process_frame
		main.show_page("静修")
		main.navigate("角色")
		await process_frame
		assert(is_instance_valid(main.hero_window) and main.hero_window.slots.size()==15)
		main.hero_window.pick("weapon")
		assert(main.hero_window.picker.slot=="weapon")
		main.hero_window.dismiss()
		await process_frame
		for dest in ["行囊","功法","法宝"]:
			main.navigate(dest)
			await process_frame
			assert(main.page=="行囊" and is_instance_valid(main.reliquary.card))
			assert(main.bag_filter=={"行囊":"全部","法宝":"法宝","功法":"术法"}[dest])
		main.leave()
		await process_frame
		print("PACK PASS ",i)
	main.queue_free()
	for j in 6: await process_frame
	await root.get_node("AudioManager").drain()
	print("EXPORTED TOUR PASS")
	quit()
