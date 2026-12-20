extends "res://tests/hero_court.gd"
## Use an isolated campaign, real Control hit tests, Ctrl+F and drag input.
func search_for(s):
	var field=view.reliquary.query
	var e=InputEventKey.new()
	e.keycode=KEY_F
	e.ctrl_pressed=true
	e.pressed=true
	root.push_input(e,true)
	await frames(2)
	assert(field.has_focus())
	for i in s.length():
		for down in [true,false]:
			var k=InputEventKey.new()
			k.pressed=down
			k.unicode=s.unicode_at(i)
			root.push_input(k,true)
	await frames(3)
	assert(view.reliquary.state.query==s,str(field.text,"/",view.reliquary.state.query,"/",s))

func gray_check(label):
	if DisplayServer.get_name()=="headless": return
	# Test-only display treatment, drawn over the live viewport.
	var proof=ColorRect.new()
	proof.size=Vector2(1600,900)
	proof.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var material=ShaderMaterial.new()
	material.shader=Shader.new()
	material.shader.code="""
shader_type canvas_item;
uniform sampler2D rendered : hint_screen_texture, filter_nearest, repeat_disable;
void fragment() {
	vec3 rgb = texture(rendered,SCREEN_UV).rgb;
	COLOR = vec4(vec3(dot(rgb,vec3(0.2126,0.7152,0.0722))),1.0);
}
"""
	proof.material=material
	view.add_child(proof)
	await frames(3)
	await shot(label+"-灰度检查")
	proof.queue_free()
	await frames(2)

func run():
	if not OS.get_environment("APPDATA").ends_with("NewCollectionReview"):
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
	await route("行囊")
	assert(view.reliquary.tiles.size()==1 and view.reliquary.current==view.reliquary.PILL)
	await shot("新卷行囊")
	await hit(view.reliquary.filters["可升星"])
	await search_for("回澜")
	await hit(find_button("开启赠礼"))
	assert(view.page=="开箱收获" and g.gears.size()==1)
	await hit(find_button("装入 青梢剑"))
	assert(view.page=="行囊" and view.reliquary.current==g.equipped_gear.weapon and view.bag_filter=="全部")
	assert(view.reliquary.query.text=="")
	view.leave()
	view.start(2,true)
	await frames(3)
	g=view.g
	assert(not g.slot_unlocked("artifact_2") and not g.slot_unlocked("spell_2"))
	g.set_realm(6,5)
	g.cultivation=g.get_cultivation_required()*.41
	for region in ["forest","ravine","mountain","volcano","abyss"]: seed_items(region)
	g.equipped_gear={"weapon":ids.weapon_forest,"armor":ids.armor_forest,"mind":ids.mind_forest,"manual_1":ids.g_qingxin,"ring_1":ids.ring_forest,"ring_2":ids.ring_ravine,"artifact_1":ids.artifact_forest,"artifact_2":ids.artifact_ravine,"spell_1":ids.spell_forest,"spell_2":ids.spell_mountain,"spell_3":ids.spell_ravine,"hat":ids.hat_forest,"boots":ids.boots_forest,"neck":ids.neck_forest}
	for item in g.gears:
		if db.get_entry("gear",item.template).type in ["spell","manual","mind"]:
			item.copies=mini(item.copies,item.refine)
	g.find_gear(ids.artifact_forest).nurture=13730
	g.find_gear(ids.artifact_ravine).nurture=29380
	g.find_gear(ids.artifact_mountain).nurture=92000
	g.recalculate_stats()
	view.sim.refresh()
	view.refresh()
	if DisplayServer.get_name()!="headless": root.size=Vector2i(1600,900)
	await frames(5)
	await route("行囊")
	var shelf=view.reliquary
	var before=g.equipped_gear.duplicate()
	assert(shelf.tiles.size()==101)
	for b in shelf.find_children("*","Button",true,false):
		assert(b.text not in ["穿戴","卸下","组合图鉴","搭配预设","穿戴位","详细属性","前往宝匣"])
	await hit(shelf.filters["丹药"])
	assert(shelf.tiles.keys()==[shelf.PILL] and shelf.card.try_button==null)
	await shot("行囊-回气丹")
	await hit(shelf.filters["全部"])
	await hit(shelf.tiles[ids.weapon_forest])
	await shot("行囊-百件藏品")
	await gray_check("行囊")
	var late=ids.artifact_trial_abyss
	shelf.select_equipped(late)
	await frames(5)
	var late_scroll=view.scroll.scroll_vertical
	assert(late_scroll>0)
	await hit(shelf.card.try_button)
	var picker=view.hero_window.picker
	var tile=picker.tiles[late]
	assert(picker.current==late)
	assert(tile.get_parent().get_parent().get_global_rect().encloses(tile.get_global_rect()))
	await hit(view.hero_window.close_button)
	assert(view.scroll.scroll_vertical==late_scroll and shelf.current==late and g.equipped_gear==before)
	print("HANDOFF PASS last row candidate visible, X restores inventory, gear unchanged")
	await search_for("松间听雨")
	assert(shelf.tiles.size()==2 and shelf.tiles.has(ids.g_qingxin) and shelf.tiles.has(ids.mind_ravine))
	await hit(shelf.tiles[ids.mind_ravine])
	await shot("行囊-搜索组合")
	await hit(shelf.card.try_button)
	assert(not shelf.visible and view.hero_window.picker.current==ids.mind_ravine and g.equipped_gear==before)
	key(KEY_ESCAPE)
	await frames(2)
	assert(g.equipped_gear==before and shelf.visible and shelf.state.query=="松间听雨" and shelf.current==ids.mind_ravine)
	await hit(shelf.card.try_button)
	await shot("角色-行囊试穿")
	var original=shelf.card
	g.set_realm(7,1)
	g.recalculate_stats()
	view.sim.refresh()
	view.refresh()
	await frames(3)
	assert(is_instance_valid(original) and original==shelf.card)
	assert(view.hero_window.picker.current==ids.mind_ravine)
	await hit(find_button("确认穿戴",view.hero_window))
	assert(shelf.visible and shelf.card.worn=="mind" and shelf.state.query=="松间听雨")
	assert(g.equipped_gear.mind==ids.mind_ravine and "松间听雨" in view.pair_names(g.equipped_gear))
	await search_for("空无一物")
	assert(shelf.tiles.is_empty())
	await hit(find_button("清除筛选"))
	assert(shelf.tiles.size()==101 and shelf.query.text=="")
	await hit(shelf.sort_button)
	await hit(find_button("品质优先",view.get_child(-1)))
	assert(shelf.state.sort==1 and g.find_gear(shelf.tiles.keys()[0]).quality==11)
	await hit(shelf.filters["防具"])
	for uid in shelf.tiles:
		assert(db.get_entry("gear",g.find_gear(uid).template).type in ["ring","hat","neck","armor","boots"])
	print("SHELF PASS empty / search / compare / cancel / replace / sort / filter")
	await hit(shelf.filters["法宝"])
	shelf=view.reliquary
	assert(shelf.tiles.size()==10)
	await hit(shelf.tiles[ids.artifact_mountain])
	assert(shelf.card.meter.value==100.0)
	await shot("行囊-法宝详情")
	await hit(shelf.card.try_button)
	await hit(view.hero_window.slots.artifact_2)
	assert(view.hero_window.picker.current==ids.artifact_mountain)
	var primary=g.equipped_gear.artifact_1
	var expected=g.equipped_gear.duplicate()
	expected.artifact_2=ids.artifact_mountain
	var power=g.power_of(g.stats_with(expected))
	await shot("角色-法宝对照")
	await gray_check("角色试穿")
	await hit(find_button("确认穿戴",view.hero_window))
	assert(g.equipped_gear.artifact_1==primary and g.equipped_gear.artifact_2==ids.artifact_mountain)
	assert(is_equal_approx(g.get_power(),power))
	await hit(shelf.tiles[primary])
	assert(shelf.current==primary)
	var meter=shelf.card.meter.value
	view.previous_tick=Time.get_ticks_msec()
	view._process(3.0)
	assert(shelf.card.meter.value>meter)
	await hit(shelf.filters["术法"])
	assert(shelf.tiles.size()==30)
	var other=g.equipped_gear.spell_1
	shelf.select_equipped(ids.spell_volcano)
	await frames(4)
	assert(shelf.current==ids.spell_volcano)

	var offset=view.scroll.scroll_vertical
	await hit(shelf.card.try_button)
	await hit(view.hero_window.slots.spell_2)
	assert(view.hero_window.picker.current==ids.spell_volcano)
	await hit(find_button("确认穿戴",view.hero_window))
	assert(view.scroll.scroll_vertical==offset and shelf.current==ids.spell_volcano)
	assert(g.equipped_gear.spell_2==ids.spell_volcano and g.equipped_gear.spell_1==other)
	await hit(shelf.card.try_button)
	await hit(find_button("卸下",view.hero_window))
	assert(not g.equipped_gear.has("spell_2"))
	view.filter_items("术法","spell_2")
	await frames(3)
	var picked=view.reliquary.current
	await hit(view.reliquary.card.try_button)
	await hit(find_button("确认穿戴",view.hero_window))
	assert(view.slot_focus=="" and view.reliquary.current==picked and g.equipped_gear.spell_2==picked)
	print("SHELF PASS breakthrough during confirm / relic and spell targeting / slot and chest returns")
	await hit(named("关闭行囊"))
	assert(view.page=="静修")
	for id in ["g_gather_array","g_kill_array","g_river_cauldron"]:
		var uid=g.gear_seq
		g.gear_seq+=1
		ids[id]=uid
		g.gears.append({"uid":uid,"template":id,"quality":0,"refine":0,"nurture":0,"copies":0,"spirit":0})
	await route("行囊")
	shelf=view.reliquary
	assert(shelf.tiles.size()==104)
	await check_catalog(shelf)
	await search_for("阵法")
	assert(shelf.tiles.size()==2 and shelf.card.try_button==null)
	assert(shelf.card.heading.text.contains("暂无穿戴位"))
	await search_for("山河鼎")
	assert(shelf.tiles.size()==1 and shelf.card.effect.text.contains("暂无器性"))
	await hit(named("关闭行囊"))
	print("SHELF PASS legacy formations and relics")
	view.enter("realm_forest",false)
	await frames(3)
	for category in ["全部","法宝","术法"]:
		var page="行囊"
		await route(page)
		await hit(view.reliquary.filters[category])
		var seconds=view.sim.r.seconds
		view.previous_tick=Time.get_ticks_msec()
		view._process(1.01)
		assert(view.sim.r.seconds>seconds and view.page==page)
		await hit(named("关闭"+page))
		assert(view.page=="交锋" and view.sim.current()=="realm_forest")
	print("SHELF PASS spell selection / replace specified slot / remove / all close buttons / combat continues")
	view.queue_free()
	await frames(5)
	await root.get_node("AudioManager").drain()
	quit()

func check_catalog(shelf):
	for uid in shelf.tiles:
		if uid==shelf.PILL: continue
		shelf.choose(uid)
		await frames(1)
		var details=shelf.card
		var text=details.effect
		assert(text.get_line_count()<=text.get_visible_line_count(),str(uid," ",text.text))
		for label in [details.base,details.mods,details.progress,details.heading]:
			if not label.visible: continue
			var f=label.get_theme_font("font")
			var w=f.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x
			if w>label.size.x+1:
				print("Check text width ",label.text," ",w," / ",label.size.x)
				assert(label.tooltip_text==label.text)
	print("SHELF PASS 103 entries and preview label bounds")
