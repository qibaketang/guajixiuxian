extends SceneTree
var game
func _initialize():
	run.call_deferred()

func snap(label):
	if is_instance_valid(game): game.note.hide()
	for i in 12: await process_frame
	await RenderingServer.frame_post_draw
	var frame = root.get_texture().get_image()
	assert(frame.get_size()==Vector2i(1920,1080))
	assert(frame.save_png("res://../Steam/screenshots/"+label+".png")==OK)
	print(label)

func run():
	if not OS.get_environment("APPDATA").ends_with("ChangshengStoreReview"):
		quit(2)
		return
	var view=load("res://main.tscn").instantiate()
	game = view
	root.add_child(view)
	await process_frame
	root.size=Vector2i(1920,1080)
	if DisplayServer.get_name()!="headless": root.position = Vector2i(-4000,-4000)
	view.set_process(false)
	view.start(1,true)
	view.note.visible=false
	var sim=view.sim
	sim.advance(580)
	view.refresh()
	await snap("01-meditation")
	view.first_chest()
	await snap("02-first-loot")
	view.selected=view.g.gears[0].uid
	view.wear("weapon")
	view.enter("realm_forest",false)
	sim.advance(1)
	view.refresh()
	await snap("03-forest")
	sim.resume_game(28800)
	view.refresh()
	view.report()
	await snap("04-return")
	view.get_child(-1).queue_free()
	await process_frame
	view.show_page("宝匣")
	view.open_inventory()
	await snap("05-harvest")
	view.show_page("行囊")
	view.show_page("组合")
	await snap("06-combos")
	view.show_page("秘境")
	await snap("09-realms")
	view.show_page("山海志")
	view.chronicle.equip()
	await snap("11-chronicle")
	view.show_page("洞天")
	await snap("10-caves")
	view.show_page("秘境")
	view.trial_preview("realm_forest")
	await snap("07-challenge")
	view.get_child(-1).queue_free()
	await process_frame
	view.enter("realm_ravine",false)
	assert(sim.current()=="realm_ravine")
	sim.advance(1)
	view.refresh()
	await snap("08-ravine")
	view.queue_free()
	await process_frame
	print("STORE PASS")
	await root.get_node("AudioManager").drain()
	quit()
