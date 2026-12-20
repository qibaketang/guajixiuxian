extends "res://tests/atlas.gd"
## Follow actual buttons, including the uncommitted, replay and back paths.
func check_text():
	for l in view.find_children("*","Label",true,false):
		if not l.has_meta("wrapped") or not l.is_visible_in_tree(): continue
		var fixed=l.get_meta("wrapped")
		if l.size.x>fixed.x+1. or l.get_line_count()>l.get_visible_line_count():
			print("OVERFLOW ",l.size," ",fixed," ",l.get_line_count()," ",l.get_visible_line_count()," ",l.text.left(26))
			assert(false,l.text)
			
func picture(title):
	await super.picture(title)
	check_text()

func letter(caption):
	assert(view.get_child(-1) is ColorRect,"No book: "+caption)
	await hit(find_button(caption,view.get_child(-1)))
	check_text()

func hides(caption,node=null):
	if node==null: node=view
	for c in node.find_children("*","Control",true,false):
		if not c.is_visible_in_tree(): continue
		if c is Label or c is Button:
			assert(not c.text.contains(caption) and not c.accessibility_name.contains(caption),caption)
		assert(not c.tooltip_text.contains(caption))

func isolated():
	assert(OS.get_environment("APPDATA").ends_with("RiverTest"))
	prefs=root.get_node("SettingsManager")
	prefs.interface_motion=false
	view=load("res://main.tscn").instantiate()
	root.add_child(view)
	view.set_process(false)
	await frames(4)
	view.start(1,true)
	await frames(2)

func run():
	if not OS.get_environment("APPDATA").ends_with("RiverTest"):
		quit(2)
		return
	await isolated()
	var g=view.g
	var sim=view.sim
	var book=sim.river
	var before=sim.r.seed
	for id in book.SPOTS:
		assert(World.area_at(book.SPOTS[id][1])==book.SPOTS[id][2],id)
	assert(not book.spot_known("yard") and not book.allowed("w02"))
	assert(not book.consult() and not book.use_chart() and not book.decide("w02","den"))
	await hit(find_button("案上来信"))
	hides("藏潮坞")
	hides("抱月楼")
	await picture("天南尺牍-渡边问路")
	await letter("送药过桥")
	await picture("天南尺牍-推演")
	await letter("再想想")
	assert(not book.state.has("w01"))
	await letter("先挂渡灯")
	await letter("确认回信")
	assert(book.state.w01=="lamp" and book.state.letter)
	assert(not book.decide("w01","herbs"))
	await letter("另一路 · 试读")
	await letter("返回本卷")
	await letter("查看旧信")
	hides("藏潮坞")
	await picture("天南尺牍-竹叶封泥")
	await letter("定位芦溪镇")
	assert(view.page=="世界" and view.atlas.model.pos==World.START)
	var a=view.atlas
	assert(not book.state.has("town") and not book.state.has("yard") and not a.spot_pins.yard.visible)
	hides("藏潮坞")
	await hit(find_button("到访芦溪镇"))
	assert(book.state.town and not book.has_yard())
	await picture("芦溪镇船匠")
	await hit(find_button("比对封泥"))
	assert(book.state.seal and not book.state.has("yard") and not book.consult())
	await picture("藏潮坞-找到位置")
	await hit(find_button("到访藏潮坞"))
	assert(book.state.yard and book.state.ship)
	await hit(find_button("细看船模"))
	await picture("百年前的船模")
	await letter("合卷")
	assert(sim.r.seed==before)
	var at=a.model.pos
	view.leave()
	view.start(1,false)
	await frames(3)
	sim=view.sim
	book=sim.river
	assert(book.state.w01=="lamp" and book.state.ship and book.has_yard())
	await route("秘境")
	view.preview("realm_forest","artifact_forest")
	await frames(4)
	await letter("图上定位")
	a=view.atlas
	assert(a.selected==3 and a.model.pos==at)
	await picture("出处定位-幽林秘境")
	await hit(find_button("返回图鉴"))
	assert(view.page=="秘境" and view.source_trace.is_empty())
	await letter("返回")
	await route("世界")
	a=view.atlas
	assert(a.model.pos==at and book.spot_known("yard"))
	await hit(find_button("定位"))
	await hit(a.spot_pins.yard)
	await hit(find_button("重访藏潮坞"))
	assert(a.model.pos==at)
	await hit(find_button("关闭"))
	await hit(find_button("尺牍"))
	await letter("藏潮坞")
	await letter("看看白芦渡")
	await picture("白芦渡-灯火")
	await hit(find_button("关闭"))
	print("AF55 PASS manual clue, map, visit, ship, seal, reload, return, RNG")
	g.set_realm(2,1)
	view.refresh()
	await hit(find_button("全图"))
	await hit(a.regions[1])
	assert(a.model.known(1))
	await hit(find_button("地点"))
	a.places(1)
	await frames(3)
	assert(not book.invited() and not a.model.teleport(5))
	hides("抱月楼")
	await hit(find_button("寒灯街    ·    月牙鹰哨"))
	hides("抱月楼")
	await picture("月牙鹰哨")
	await letter("循声寻巢")
	assert(not book.invited())
	await letter("确认回信")
	assert(book.invited() and book.school_known(3) and not book.state.has("nest"))
	assert(not book.decide("whistle","courier"))
	await letter("雪中认人")
	assert(book.greet_snow()=="lamp")
	await picture("上游的回音")
	await letter("护送药车")
	await letter("确认回信")
	await letter("合卷")
	assert(book.state.w02=="cart")
	await hit(find_button("全图"))
	await hit(a.regions[1])
	assert(a.sites[5].visible and a.spot_pins.nest.visible)
	await hit(a.sites[5])
	await hit(find_button("快速传送"))
	assert(a.model.pos==World.SITES[5][1] and sim.current()=="")
	await picture("抱月楼-鹰羽邀帖")
	view.leave()
	view.start(2,true)
	sim=view.sim
	book=sim.river
	assert(not book.has_yard() and not book.invited() and not book.state.has("w01"))
	g.set_realm(2,1)
	assert(book.decide("w01","herbs"))
	assert(book.greet_snow()=="herbs" and book.decide("w02","den"))
	assert(book.decide("whistle","courier") and not book.school_known(3))
	await route("世界")
	assert(view.atlas.model.explore(1) and book.school_known(3))
	view.leave()
	view.start(3,true)
	sim=view.sim
	book=sim.river
	g.set_realm(3,1)
	sim.select("realm_forest")
	assert(book.greet_snow()=="new")
	assert(book.decide("w02","den") and book.decide("w01","herbs") and book.state.late)
	assert(book.greet_snow()=="new")
	sim.advance(5)
	assert(sim.current()=="realm_forest")
	view.show_page("交锋")
	await route("世界")
	await hit(find_button("尺牍"))
	await letter("碑上留名")
	await picture("砚山来信")
	await letter("先拓碑文")
	await letter("确认回信")
	await letter("合卷")
	assert(book.state.w03=="rubbing" and sim.current()=="realm_forest")
	var prior=book.state.duplicate(true)
	sim.resume_game(3600)
	assert(book.state==prior)
	assert(not book.decide("w01","lamp"))
	print("AF62/75 PASS three greetings, backfill, two invitations, three slots, active and offline")
	view.queue_free()
	await frames(4)
	await root.get_node("AudioManager").drain()
	quit()
