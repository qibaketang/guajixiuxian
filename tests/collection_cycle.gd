extends SceneTree
## Exercise the shipping inventory views in place with a transient character.
func _initialize():
	start.call_deferred()

func sample():
	return [int(Performance.get_monitor(Performance.OBJECT_COUNT)),int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))]

func start():
	if not OS.get_environment("APPDATA").ends_with("ReleaseCycle"):
		quit(2)
		return
	var main=load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	root.get_node("SettingsManager").interface_motion=false
	var visit=load("res://ui/visit_scroll.gd")
	visit.begin(main,1)
	for i in 6: await process_frame
	assert(main.g.has_save and main.g.current_slot==0)
	main.get_child(-1).get_child(0).dismiss()
	await process_frame
	var baseline=[]
	var prior
	for cycle in 32:
		for dest in ["全部","术法","法宝"]:
			main.filter_items(dest,"")
			for i in 3: await process_frame
			assert(not prior or not is_instance_valid(prior.get_ref()),"Detached collection still lives")
			prior=weakref(main.reliquary)
			assert(main.page=="行囊" and main.bag_filter==dest and is_instance_valid(main.reliquary.card))
			var page=main.reliquary
			if page.tiles.size()>1: page.choose(page.tiles.keys().back())
			if dest=="全部":
				page.choose(main.g.equipped_gear.artifact_1)
				var held=page.current
				var gear=main.g.equipped_gear.duplicate()
				page.card.try_button.pressed.emit()
				await process_frame
				var hero=weakref(main.hero_window)
				assert(main.hero_window.fitting_from_bag and not page.visible)
				main.hero_window.back()
				for i in 3: await process_frame
				assert(not is_instance_valid(hero.get_ref()))
				assert(page.visible and page.current==held and main.g.equipped_gear==gear)
				page.query.text="法宝"
				page.query.text_changed.emit("法宝")
			else:
				page.filters[dest].pressed.emit()
		main.open_journal()
		var tome=weakref(main.battle_record.get_child(-1))
		for n in [1,2,3]:
			tome.get_ref().switch(n)
			await process_frame
		tome.get_ref().reveal_sample(cycle%12)
		main.battle_record.queue_free()
		for i in 12: await process_frame
		assert(not is_instance_valid(tome.get_ref()),"Journal still alive")
		if cycle in [1,11,21,31]:
			var values=sample()
			print("after ",cycle+1," passes [objects, nodes, orphan nodes] ",values)
			if baseline.is_empty(): baseline=values
			assert(values[1]==baseline[1] and values[2]<=baseline[2] and values[0]<baseline[0]+20)
	main.leave()
	main.queue_free()
	for i in 8: await process_frame
	assert(not is_instance_valid(prior.get_ref()))
	await root.get_node("AudioManager").drain()
	print("COLLECTION CYCLE PASS 96 transitions, 32 hero returns and 32 journal cycles")
	quit()
