extends SceneTree
## Isolated saves only. With a graphics driver this also verifies physical canvas sizes.
var game
var display = DisplayServer.get_name()!="headless"

func _initialize():
	run.call_deferred()

func snap(label,res=Vector2i(1280,720)):
	if not display: return
	root.size = res
	root.position = Vector2i(-6000,-4000)
	game.note.hide()
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	assert(image.get_size()==res)
	assert(image.save_png(preload("res://tests/capture.gd").file(label))==OK)
	print(label,"  ",res)

func key(code):
	var event = InputEventKey.new()
	event.keycode = code
	event.pressed = true
	game._input(event)

func press(caption):
	for b in game.ui.find_children("*","Button",true,false):
		if (b.text==caption or b.accessibility_name==caption) and not b.disabled:
			b.pressed.emit()
			return
	assert(false,"Button not found "+caption)

func run():
	if not OS.get_environment("APPDATA").ends_with("ChangshengChronicle"):
		quit(2)
		return
	var prefs = root.get_node("SettingsManager")
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.start(1,true)
	game.life = 0
	game.note.hide()
	var sim = game.sim
	var g = game.g
	assert(sim.imprints.size()==6)
	assert(sim.sitting_rate==sim.gain and not sim.activate_imprint("still"))
	key(KEY_H)
	assert(not game.ui.visible)
	sim.advance(179)
	assert(sim.imprint_rank("still")==0 and sim.r.still_seconds==179)
	await snap("松风台赏景-4K",Vector2i(3840,2160))
	key(KEY_ESCAPE)
	assert(game.ui.visible)
	press("赏景")
	assert(not game.ui.visible)
	var click = InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_LEFT
	game._input(click)
	assert(game.ui.visible)
	game.show_page("山海志")
	assert(game.chronicle.selected=="still")
	sim.advance(1)
	game.refresh()
	assert(sim.imprint_rank("still")==1 and sim.discoveries.has("still"))
	press("佩上道印")
	assert(sim.r.imprint=="still" and is_equal_approx(sim.sitting_rate,sim.gain*1.05))
	var previous = g.to_dict().duplicate(true)
	if display:
		game.show_page("静修")
		game.meditation.awaken()
		game.meditation.time += .84
		await snap("松风印初悟")
	sim.resume_game(1800)
	assert(sim.summary.discoveries==["松风印 · 入微"])
	assert(is_equal_approx(sim.sitting_rate,sim.gain*1.08))
	var expected = g.cultivation
	g.from_dict(previous)
	sim.init()
	for i in 1800: sim.advance(1)
	assert(is_equal_approx(g.cultivation,expected) and sim.r.still_seconds==1980)
	game.show_page("山海志")
	game.refresh()
	await snap("山海志静修")
	press("卸下道印")
	assert(sim.r.imprint=="" and sim.sitting_rate==sim.gain)
	press("佩上道印")
	assert(g.autosave())
	var save = load("res://core/utils/save_utils.gd")
	var stored = save.load_game(1)
	assert(stored.journey.imprint=="still" and stored.journey.still_seconds==1980)
	game.chronicle.select("realm_forest")
	assert(not sim.activate_imprint("realm_forest"))
	press("前往挂机")
	assert(game.page=="交锋" and sim.r.active=="realm_forest")
	sim.advance(1)
	game.refresh()
	await snap("幽林交锋-1440p",Vector2i(2560,1440))
	assert(sim.r.still_seconds==1980)
	sim.resume_game(28800)
	assert(sim.imprint_rank("realm_forest")>0 and sim.summary.discoveries.size()==1)
	game.show_page("山海志")
	game.chronicle.select("realm_forest")
	press("佩上道印")
	assert(sim.sitting_rate==sim.gain)
	var boost = sim.attributes["晶石获取"]
	var rank = sim.imprint_rank("realm_forest")
	var value = sim.imprints.realm_forest.values[rank-1]
	await snap("山海志")
	press("卸下道印")
	assert(is_equal_approx(sim.attributes["晶石获取"],boost-value))
	press("佩上道印")
	game.build("推层",true)
	assert(sim.activate_imprint("still"))
	game.build("静修",true)
	assert(game.compare_loadout(g.equipped_gear,"realm_forest").speed<0)
	game.build("推层",false)
	assert(sim.r.imprint=="realm_forest")
	game.build("静修",false)
	assert(is_equal_approx(sim.sitting_rate,sim.gain*1.08))
	game.build("推层",false)
	assert(sim.select("realm_forest",true))
	assert(not sim.activate_imprint("") and not sim.activate_imprint("still"))
	sim.advance(150)
	assert(sim.r.trial=="" and sim.r.imprint=="realm_forest")
	var legacy = g.to_dict().duplicate(true)
	legacy.journey.erase("still_seconds")
	legacy.journey.erase("imprint")
	legacy.journey.erase("build_imprints")
	assert(save.save_game(2,legacy))
	g.from_dict(save.load_game(2))
	sim.init()
	assert(sim.r.still_seconds==0 and sim.r.imprint=="" and sim.imprint_rank("realm_forest")>=rank)
	assert(not sim.activate_imprint("unknown"))
	assert(sim.activate_imprint("realm_forest"))
	game.build("静修",false)
	assert(sim.r.imprint=="realm_forest" and sim.activate_imprint(""))
	print("Imprint presets, legacy presets and preview PASS")
	for id in sim.imprints:
		var d = sim.imprints[id]
		assert(d.values.size()==4 and d.lines.size()==4)
		if id=="still": continue
		var m = sim.track(id)
		var base = sim.attributes[d.stat]
		for i in 4:
			m.best = d.thresholds[i]
			assert(sim.imprint_rank(id)==i+1 and sim.activate_imprint(id))
			assert(is_equal_approx(sim.attributes[d.stat],base+d.values[i]))
		assert(sim.activate_imprint(""))
	print("Six seals, equip, online/offline, challenge lock, save migration PASS")
	game.show_page("设置")
	if not display:
		var initial = prefs.fullscreen
		key(KEY_F11)
		assert(prefs.fullscreen!=initial)
		key(KEY_F11)
		assert(prefs.fullscreen==initial)
	if not prefs.scene_detail: game.set_detail()
	press("场景精绘  开")
	assert(not prefs.scene_detail)
	prefs.scene_detail = true
	prefs.load_settings()
	assert(not prefs.scene_detail)
	press("场景精绘  关")
	assert(prefs.scene_detail and game.meditation.background.material.get_shader_parameter("detail_enabled"))
	var db = root.get_node("DataDB")
	for key in ["caves","secret_realms"]:
		for row in db.get_all(key).values():
			var tex = load(row.background)
			assert(tex.get_width()>=1600 and tex.get_height()>=900 and tex.get_image().has_mipmaps())
	print("Scenic mode, detail setting, scene mipmaps PASS")
	game.queue_free()
	await process_frame
	await root.get_node("AudioManager").drain()
	print("CHRONICLE PASS")
	quit()
