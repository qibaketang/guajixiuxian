extends Control
const Style = preload("res://ui/ink_theme.gd")
const Ink = preload("res://ui/inkwork.gd")
const JadeButton = preload("res://ui/jade_button.gd")
const INK = Style.INK
const DARK = Style.DARK
const BRONZE = Style.BRONZE
const PINE = Style.PINE
const TEA = Style.TEA
const SEAL = Style.SEAL
const BORDER = Style.RULE
var g = GameState
var art = preload("res://vista.gd").new()
var page := ""
var ui := Control.new()
var content: Control
var note := Label.new()
var life := 0.0
var closing := false
var previous_tick := 0
var retreat_until := 0
var status: Label
var meter: ProgressBar
var sim
var selected = -1
var last_summary := {}
var slot_id = 1
var eta
var hero_hp
var enemy_hp
var hpbar
var foebar
var stance
var intent
var heading
var subtitle
var log_label
var income
var battle_record
var ruler
var temper_status
var reliquary
var outfit
var outfit_state={}
const OUTFITS={
	"属性":preload("res://ui/outfit_attributes.gd"),
	"组合":preload("res://ui/outfit_pairs.gd"),
	"搭配":preload("res://ui/outfit_presets.gd"),
}
var shelf_state={}
var browsed = {}
var bag_filter = "全部"
var slot_focus = ""
var drops = {}
var box_count = 0
var grade_colors = Style.GRADES


func _ready():
	Engine.max_fps = 60
	get_tree().auto_accept_quit = false
	AudioManager.set_focused(DisplayServer.get_name()!="headless" and get_window().has_focus())
	theme = Style.theme(load("res://assets/fonts/LXGWWenKaiLite-Regular.ttf"))
	for layer in [art,meditation,ui]:
		add_child(layer)
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(note)
	note.visible = false
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.mouse_filter = MOUSE_FILTER_IGNORE
	note.add_theme_font_size_override("font_size",22)
	note.add_theme_color_override("font_color",Style.WHITE)
	var slip = skin(Color("193730f5"),Style.GOLD)
	slip.corner_detail = 1
	slip.set_corner_radius_all(8)
	slip.set_content_margin(SIDE_LEFT,26)
	slip.set_content_margin(SIDE_RIGHT,26)
	slip.shadow_size = 4
	slip.shadow_color = Color("2a180f47")
	note.add_theme_stylebox_override("normal",slip)
	g.save_failed.connect(func(): tell("保存失败，请检查磁盘空间后重试"))
	show_page("启程")

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		AudioManager.set_focused(false)
		Engine.max_fps = 15 if SettingsManager.quiet_background else 60
		if g.has_save: g.autosave()
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN and is_node_ready():
		AudioManager.set_focused(true)
		Engine.max_fps = 60
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready(): close_game()

func close_game():
	if closing: return
	closing = true
	set_process(false)
	set_process_unhandled_key_input(false)
	ui.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	if g.has_save: g.autosave()
	await AudioManager.drain()
	get_tree().quit()

func _exit_tree():
	AudioManager.stop_all()
	preload("res://ui/atlas_plates.gd").finish()

func _input(event):
	if closing: return
	if is_instance_valid(atlas) and get_child(-1)==note and atlas.handle_key(event):
		get_viewport().set_input_as_handled()
		return
	var key = event is InputEventKey and event.pressed and not event.echo
	if is_instance_valid(storm) and not (key and event.keycode==KEY_F11):
		if key and event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			storm.back()
		return
	if key and get_child(-1)==note and is_instance_valid(outfit) and outfit.handle_key(event):
		get_viewport().set_input_as_handled()
		return
	if key and get_child(-1)==note and is_instance_valid(reliquary) and reliquary.handle_key(event):
		get_viewport().set_input_as_handled()
		return
	if key and event.keycode==KEY_F11:
		if not SettingsManager.set_fullscreen(not SettingsManager.fullscreen):
			tell("从独立窗口启动后可切换全屏")
		if page=="设置": show_page("设置")
	elif not ui.visible:
		if event is InputEventMouseButton and event.pressed or key and event.keycode in [KEY_H,KEY_ESCAPE]:
			ui.show()
		else: return
	elif key and event.keycode==KEY_H and page=="静修" and get_child(-1)==note:
		enjoy_view()
	else: return
	get_viewport().set_input_as_handled()

func enjoy_view():
	ui.hide()
	note.hide()

func _unhandled_key_input(event):
	if is_instance_valid(storm) or not event.is_action_pressed("ui_cancel"): return
	var top = get_child(-1)
	if is_instance_valid(hero_window) and top==hero_window.shade:
		hero_window.back()
	elif top is ColorRect:
		top.queue_free()
	elif page=="重开":
		show_page("启程")
	elif not art.title and not art.combat and page!="静修":
		show_page(back_page())

func place_note():
	var width = maxf(280,note.get_minimum_size().x)
	note.size = Vector2(width,41)
	var top = 254 if art.combat else (110 if page=="静修" else 87)
	note.position = Vector2(roundf(800-width*.5),top)

func tell(s):
	if is_instance_valid(hero_window): hero_window.feedback(s)
	note.text = s
	place_note()
	note.visible = ui.visible
	life = 3.2

func skin(col,edge):
	return Style.box(col,edge)

func put(n,x,y,w,h,parent=ui):
	if parent==ui and content!=null: parent = content
	parent.add_child(n)
	n.position = Vector2(x,y)
	n.size = Vector2(w,h)
	return n

func panel(x,y,w,h):
	var p = put(Panel.new(),x,y,w,h)
	p.add_theme_stylebox_override("panel",skin(DARK,Color("e8c38c88")))
	return p

func txt(s,x,y,w,sz=24,col=INK,parent=ui):
	var l = put(Label.new(),x,y,w,sz+14,parent)
	l.text = s
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",col)
	return l

func btn(s,x,y,w,fn,hot=false,parent=ui):
	var b = put(JadeButton.new(),x,y,w,54,parent)
	b.text = s
	b.add_theme_font_size_override("font_size",23)
	Style.button(b,hot)
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.pressed.connect(func():
		var before = AudioManager.cue_serial
		var old_page = page
		fn.call()
		if not closing and before==AudioManager.cue_serial:
			AudioManager.play_sfx("page" if old_page!=page else "click"))
	return b

func bar(x,y,w,value,col):
	var b = put(preload("res://ui/spirit_meter.gd").new(),x,y,w,14)
	b.pigment = col
	b.value = value
	return b

func num(v):
	return MathUtils.format_number(v) if v>=100 else "%.2f"%v

func paper(x,y,w,h,decorated=true,parent=ui):
	var surface = preload("res://ui/paper.gd").new()
	surface.trim = decorated
	return put(surface,x,y,w,h,parent)

func paper_button(title,x,y,w,job,primary=false,parent=ui):
	return btn(title,x,y,w,job,primary,parent)

func glaze(x,y,w,h,trim=true,parent=ui):
	var p=paper(x,y,w,h,trim,parent)
	p.jade=true
	return p

func gilt(s,x,y,w,job,parent=ui):
	var b=btn(s,x,y,w,job,false,parent)
	b.amber=true
	return b

func dusk(s,x,y,w,job,parent=ui):
	var b=btn(s,x,y,w,job,true,parent)
	b.glass=true
	return b

var headers = []
var badges = {}
var activity
var pace
var seal_btn
var chronicle
var mail_btn
var manual_btn
var storm
var storm_button
var storm_bar
var climate_label
var retreat_label
var pulse_income=0.
var pulse_time=0
var idle_toggle
var map_cards = {}
var gallery
var chest_counts = {}
var box_tab=0
var box_selection={}
var fresh_open=false
var treasury
var scroll: ScrollContainer
var meditation = preload("res://ui/meditation.gd").new()


func block(x,y,w,h,col,parent=ui):
	var n = put(ColorRect.new(),x,y,w,h,parent)
	n.mouse_filter = MOUSE_FILTER_IGNORE
	n.color = col
	return n

func icon(id,x,y,side,tint=BRONZE,parent=ui):
	return put(preload("res://ui/glyph.gd").new(id,tint),x,y,side,side,parent)

const Collectible = preload("res://ui/collectible.gd")

func treasure(kind,x,y,side,tint,parent,template=""):
	if kind in Collectible.GEAR and template!="":
		var data=DataDB.get_entry("gear",template)
		if data.has("school"): return preload("res://ui/world_art.gd").token(self,parent,int(data.school),x,y,side)
		var region = data.get("source","")
		if region in Collectible.COLUMNS:
			return put(Collectible.new(region,"_trial_" in template,kind),x,y,side,side,parent)
	if kind not in Collectible.TYPES: return icon(kind,x+5,y+5,side-10,tint,parent)
	return put(Collectible.new(kind),x,y,side,side,parent)

func chest_icon(d,x,y,side,tint,parent):
	var source = d.get("source","")
	if source not in Collectible.COLUMNS or d.get("name","")=="山门赠礼": return icon("宝匣",x,y,side,tint,parent)
	return put(Collectible.new(source,d.get("trial",false),"",d.get("grade",0)),x,y,side,side,parent)

func center(s,x,y,w,sz=24,c=INK,parent=ui):
	var l = txt(s,x,y,w,sz,c,parent)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func outline(l,thick=6):
	l.add_theme_color_override("font_outline_color",Color("031725ee"))
	l.add_theme_constant_override("outline_size",thick)
	l.add_theme_color_override("font_shadow_color",Color("031725dd"))
	l.add_theme_constant_override("shadow_offset_y",2)
	return l

func stamp(x,y,s,parent=ui):
	var seal = put(Panel.new(),x,y,36,64,parent)
	seal.add_theme_stylebox_override("panel",skin(Color("b9452c"),Color("ffaf7a")))
	center(s[0]+"\n"+s[1],x,y+1,36,22,Color("ffe6bc"),parent)

func ornament(x,y,w,h,paint,parent=ui):
	var layer = put(Control.new(),x,y,w,h,parent)
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	layer.draw.connect(paint.bind(layer))
	return layer

func ribbon(x,y,width,parent=ui):
	ornament(x,y-5,width,10,Ink.divider,parent)

const HERO_NAME = "云无尘"
const Court = preload("res://ui/courtyard.gd")
const Folio = preload("res://ui/folio.gd")
var origin_page := "行囊"
var atlas
var market_index=-1
var village
var hall
var sect_tab=0
var sect_product=""
var source_trace={}
const Stalls=preload("res://ui/river_market.gd")
var map_view := {}
var world_index := 0
var sect_index := 0
var challenge_count
var hero_window
var hero_pos := Vector2.ZERO
var hero_return := {}
var challenge_return=""

func toggle_hero():
	if is_instance_valid(hero_window):
		hero_window.dismiss()
		return
	if closing or art.title or sim.r.trial!="" or get_child(-1)!=note: return
	if not hero_return.is_empty():
		var prev=hero_return
		hero_return={}
		bag_filter=prev.filter
		if prev.shelf.is_empty(): shelf_state.erase("行囊")
		else: shelf_state["行囊"]=prev.shelf
		slot_focus=prev.slot
		selected=prev.selected
		map_view=prev.map
		show_page(prev.page,false,prev)
		if prev.offset>0 and is_instance_valid(scroll): scroll.set_deferred("scroll_vertical",prev.offset)
	var shade=modal()
	var window=preload("res://ui/hero_court.gd").new()
	hero_window=put(window,0,0,window.WIDTH,window.HEIGHT,shade)
	window.setup(self,shade)
	if is_instance_valid(reliquary): reliquary.hide()

func hero_destination(dest):
	if dest=="器性":
		preload("res://ui/artifact_workshop.gd").open(self,false)
		var pane=get_child(-1)
		if pane!=note: pane.tree_exited.connect(toggle_hero,CONNECT_DEFERRED)
		return
	var offset=scroll.scroll_vertical if page in ["行囊","坊市","宝匣"] and is_instance_valid(scroll) else 0
	hero_return={"page":page,"target":dest,"origin":origin_page,"filter":bag_filter,"offset":offset,
		"slot":slot_focus,"selected":selected,"map":map_view.duplicate(),"shelf":shelf_state.get("行囊",{}).duplicate()}
	show_page(dest,true)

var world_action

func hud():
	headers.clear()
	badges.clear()
	activity = null
	challenge_count = null
	world_action = null
	seal_btn = null
	var primary = page in ["静修","交锋"]
	if not primary: block(0,0,1600,900,Color("021e2ac2"))
	Court.header(self,primary)

func return_to_run():
	if page in ["静修","交锋"]: report()
	else: show_page("静修")

func hud_refresh():
	Court.update(self)

func section():
	if page in ["属性","搭配","组合","山海志"]: return origin_page
	return {"洞天":"洞府","开箱收获":"宝匣","五境录":"世界"}.get(page,page)

func read_mail(chapter=""):
	if sim.r.trial!="" or get_child(-1)!=note: return
	if is_instance_valid(atlas):
		atlas.stop()
		atlas.close_card()
	preload("res://ui/river_mail.gd").open(self,chapter)

func enter_market(index):
	if sim.river.market(index):
		market_index=index
		show_page("坊市",true)

func navigate(dest):
	if dest in ["功法","法宝"]:
		show_page(dest,true)
		return
	if dest=="坊市": market_index=-1
	if dest=="宗门":
		sect_tab=0
		sect_product=""
		sect_index=sim.lineage.state.home if sim.lineage.state.home!=6 else 0
	if dest==page or (dest=="洞府" and page=="洞天"):
		show_page("静修")
		return
	if dest=="行囊":
		shelf_state.erase(dest)
		bag_filter = "全部"
		slot_focus = ""
	if dest=="世界":
		world_index = maxi(0,Collectible.COLUMNS.find(sim.current()))
	show_page("洞天" if dest=="洞府" else dest,true)

func back_page():
	if hero_return.get("target","")==page: return "角色"
	if page in OUTFITS and origin_page=="秘境" and challenge_return!="": return "挑战预览"
	if page=="五境录" or (page in ["坊市","宗门"] and not map_view.is_empty()): return "世界"
	if page=="开箱收获": return "行囊"
	if page in ["属性","搭配","组合","山海志"]: return origin_page
	return "静修"

func navigation():
	Court.menu(self)

func reveal(node,initial: float,duration: float):
	if not SettingsManager.interface_motion: return
	node.modulate.a = initial
	node.create_tween().tween_property(node,"modulate:a",1.0,duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func begin_content(changed_page):
	content = put(Control.new(),0,0,1600,900)
	content.mouse_filter = MOUSE_FILTER_IGNORE
	if changed_page: reveal(content,.36,.17)

func show_page(next,reset_scroll=false,restore={}):
	if next in ["功法","法宝"]:
		bag_filter="术法" if next=="功法" else "法宝"
		slot_focus=""
		shelf_state.erase("行囊")
		next="行囊"
		reset_scroll=true
	if next=="挑战预览":
		var id=challenge_return
		show_page("秘境",true)
		if sim.r.trial=="" and DataDB.has_entry("secret_realms",id):
			gallery.choose(id)
			trial_preview(id)
		return
	if next not in OUTFITS and next!="角色": challenge_return=""
	if next in ["角色","穿戴"]:
		toggle_hero()
		return
	if next!=hero_return.get("target",""): hero_return.clear()
	ui.show()
	if next!="世界": source_trace.clear()
	# Retain the camera while browsing a destination. A new trip starts at full extent.
	if not restore.is_empty():
		origin_page=restore.origin
	elif is_instance_valid(atlas) and next in ["坊市","宗门","山海志","五境录"]:
		map_view={"center":atlas.goal_center,"zoom":atlas.goal_zoom}
	elif next!=page and next!="世界" and not (page=="五境录" and next=="山海志"):
		map_view.clear()
	atlas=null
	village=null
	hall=null
	treasury=null
	if next=="宝匣" and page not in ["宝匣","开箱收获"]: box_tab=0
	reliquary = null
	outfit = null
	chronicle = null
	content = null
	var old_offset = scroll.scroll_vertical if not reset_scroll and page==next and page in ["行囊","坊市","宝匣"] and is_instance_valid(scroll) else 0
	gallery = null
	map_cards.clear()
	chest_counts.clear()
	for child in ui.get_children():
		ui.remove_child(child)
		child.queue_free()
	if next=="静修" and sim!=null and sim.current()!="": next = "交锋"
	selected = -1
	if next!="行囊": slot_focus = ""
	if restore.is_empty() and next in ["属性","搭配","组合","山海志"] and page not in ["属性","搭配","组合","山海志"]:
		origin_page = page if page in ["功法","法宝","世界","五境录","开箱收获","秘境","宝匣"] else ("静修" if next=="山海志" else "行囊")
	var changed_page = next!=page
	page = next
	art.title = page in ["启程","命簿","重开"]
	art.combat = page=="交锋"
	var music = "title"
	if not art.title:
		music = "trial" if sim.r.trial!="" else ("realm" if sim.current()!="" else "cave")
	AudioManager.play_bgm(music)
	art.phase = 2.0
	if life>0: place_note()
	art.visible = art.title or art.combat
	art.set_process(art.visible)
	meditation.visible = not art.visible and page!="世界"
	meditation.tile = int(DataDB.get_entry("caves",g.cave_id).get("tile",-1))
	if art.combat:
		art.region = int(DataDB.get_entry("secret_realms",sim.current()).tile)+2
		art.background.display(sim.current())
	elif art.title:
		art.background.display("gate")
	art.queue_redraw()
	if not art.title:
		meditation.arrange(sim.river)
		meditation.sync(sim)
		meditation.field=sim.current()=="" and sim.lineage.ticking_field()
	meditation.queue_redraw()
	if art.title:
		begin_content(changed_page)
		menu()
		return
	if page=="世界":
		badges.clear()
		headers.clear()
		world_action=null
		begin_content(changed_page)
		atlas=put(preload("res://ui/atlas.gd").new(),0,0,1600,900)
		atlas.open(self)
		map_view.clear()
		return
	hud()
	if sim.r.trial=="": navigation()
	begin_content(changed_page)
	if art.combat:
		battle_ui()
		return
	if page=="静修":
		home()
	elif page in ["行囊","法宝","功法"]:
		reliquary=put(preload("res://ui/reliquary.gd").new(),148,126,1304,642)
		reliquary.open(self)
		if old_offset>0: scroll.set_deferred("scroll_vertical",old_offset)
	elif page in ["宝匣","开箱收获"]:
		scroll=null
		treasury=put(preload("res://ui/treasury.gd").new(),0,0,1600,900)
		treasury.open(self)
		if old_offset>0 and is_instance_valid(scroll): scroll.set_deferred("scroll_vertical",old_offset)
	elif page in OUTFITS:
		scroll=null
		outfit=put(OUTFITS[page].new(),148,126,1304,642)
		outfit.open(self)
	else:
		paper(162,131,1276,634)
		ribbon(200,234,1200)
		var badge = "世界" if page=="五境录" else page
		icon(badge,202,173,42,SEAL)
		txt("洞府" if page=="洞天" else page,256,167,197,36,INK)
		var back = back_page()
		var back_text = ("返回战斗" if sim.current()!="" else "返回静修") if back=="静修" else "返回"+back
		btn(back_text,1200,168,166,show_page.bind(back))
		catalog()
		if old_offset>0 and is_instance_valid(scroll): scroll.set_deferred("scroll_vertical",old_offset)
	refresh()

func menu():
	ornament(0,0,1600,900,Ink.gate_wash)
	txt("长   生   问   道",142,112,455,30,Style.GOLD)
	ribbon(138,179,445)
	var title=txt("云海归途",120,189,562,118,Style.WHITE)
	title.add_theme_color_override("font_shadow_color",Color("06262d"))
	title.add_theme_constant_override("shadow_offset_x",2)
	title.add_theme_constant_override("shadow_offset_y",4)
	stamp(625,226,"山海")
	txt("云开九万里，独坐一峰青。",140,353,527,27,Style.GOLD)
	if page=="重开":
		paper(105,453,600,219)
		txt("重写第 %d 卷将清除其中的进度。"%slot_id,142,480,510,27)
		btn("确定重写",143,565,249,start.bind(slot_id,true),true)
		btn("保留并返回",410,565,243,show_page.bind("启程"))
		return
	var slots_data = []
	var recent = -1
	var last_time = 0.0
	for i in 3:
		var data = SaveUtils.load_game(i+1) if SaveUtils.has_save(i+1) else {}
		slots_data.append(data)
		if data.get("last_save_time",0)>last_time:
			last_time = data.last_save_time
			recent = i
	for i in 3:
		var exists = SaveUtils.has_save(i+1)
		var newer = SaveUtils.newer_slot(i+1)
		var y = 469+i*94
		var hot = i==maxi(0,recent)
		var data = slots_data[i]
		var caption = "初入山门"
		if exists:
			caption = "%s%d层"%[Enums.realm_name(int(data.get("realm",1))),int(data.get("sub_level",1))] if not data.is_empty() else "存档异常"
		if newer: caption = "需更新游戏"
		var slot = gilt("",134,y,438,start.bind(i+1,false)) if hot else dusk("",134,y,438,start.bind(i+1,false))
		slot.accessibility_name = "第 %d 卷   "%(i+1)+caption
		slot.size.y = 73
		var tint = INK if hot else Style.WHITE
		center("卷 "+["一","二","三"][i],4,17,104,23,tint,slot)
		block(107,20,1,33,Color(tint,.3),slot)
		var saved = not data.is_empty() and not newer
		txt(caption,130,6 if saved else 14,208,24 if saved else 27,tint,slot)
		if saved:
			var route = data.get("journey",{})
			var active = route.get("trial","")
			if active=="": active = route.get("active","")
			var place = DataDB.get_entry("caves",data.get("cave_id","cave_01")).get("name","洞府")+" · 静修"
			if active!="":
				place = DataDB.get_entry("secret_realms",active).name
				place += " · 试炼" if route.get("trial","")!="" else " · 第%d层"%route.maps[active].level
			txt(place,130,36,205,17,tint,slot)
		txt("锁定" if newer else "恢复  ›" if SaveUtils.needs_recovery(i+1) else ("续修  ›" if exists else "启程  ›"),336,18,95,21,tint,slot)
		if exists and not newer:
			var reset = dusk("重开",586,y+9,93,overwrite.bind(i+1))
			reset.add_theme_font_size_override("font_size",19)
	txt("卷中进度自动保存    ·    v"+str(ProjectSettings.get_setting("application/config/version")),138,789,510,20,Style.MIST)
	dusk("试游天南",1136,794,202,preload("res://ui/visit_scroll.gd").open.bind(self)).tooltip_text="体验卷不存档，随时返回"
	dusk("退出游戏",1355,794,187,close_game)


func overwrite(i):
	slot_id = i
	show_page("重开")

func start(i,fresh):
	if i==0 and (not fresh or g.has_save or page!="启程"): return
	if i!=0 and SaveUtils.newer_slot(i):
		tell("此卷由更高版本保存，请更新游戏后载入")
		return
	preload("res://ui/atlas_plates.gd").prepare(SettingsManager.scene_detail)
	slot_focus = ""
	origin_page = "行囊"
	hero_pos=Vector2.ZERO
	hero_return.clear()
	challenge_return=""
	map_view.clear()
	market_index=-1
	sect_index = 0
	sect_tab=0
	sect_product=""
	world_index = 0
	browsed.clear()
	outfit_state.clear()
	shelf_state.clear()
	last_summary.clear()
	drops.clear()
	loot_note.clear()
	box_tab=0
	box_count=0
	box_selection.clear()
	fresh_open=false
	bag_filter = "全部"
	if not fresh and SaveUtils.has_save(i):
		var data = SaveUtils.load_game(i)
		if data.is_empty():
			tell("此卷无法读取")
			return
		if not data.has("journey") and not SaveUtils.backup_legacy(i):
			tell("原存档备份失败，请检查可用空间")
			return
		if not data.get("journey",{}).has("river") and not SaveUtils.backup_world(i):
			tell("无法留下天南旧卷副本，请检查存储空间")
			return
		if data.get("journey",{}).has("river") and data.get("format_version",0)<2 and not SaveUtils.backup_lineage(i):
			tell("无法保留拜师前的旧卷，请检查存储空间")
			return
		if data.get("format_version",0)<3 and not SaveUtils.backup_storm(i):
			tell("无法备份渡劫更新前的存档，请检查存储空间")
			return
		if SaveUtils.needs_recovery(i): tell("原卷不可读，已恢复上一次备份")
		g.from_dict(data)
	else:
		g.current_slot=i
		g.reset_new_game()
		g.recalculate_stats()
		if i!=0:
			LootSystem.add_chest("starter")
			tell("山门赠礼已入匣，开启可得青梢剑")
	g.current_slot = i
	if g.talent_id=="": g.talent_id = "talent_jingxin_common"
	sim = preload("res://journey.gd").new()
	sim.init()
	var saved_receipt = sim.r.get("return_snapshot",{})
	if saved_receipt is Dictionary and saved_receipt.get("version",0)==1:
		last_summary = saved_receipt.duplicate(true)
	sim.resume_game(Time.get_unix_time_from_system()-g.last_save_time)
	remember_return()
	previous_tick = Time.get_ticks_msec()
	g.autosave()
	show_page("交锋" if sim.current()!="" else "静修")
	if not sim.summary.is_empty(): report()

func modal():
	note.hide()
	var shade = put(ColorRect.new(),0,0,1600,900,self)
	shade.color = Color("021d29ba")
	reveal(shade,.15,.16)
	var focus = get_viewport().gui_get_focus_owner()
	var prior_focus=weakref(focus) if focus else null
	if focus: focus.release_focus()
	ui.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	shade.tree_exiting.connect(func():
		ui.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		var previous=prior_focus.get_ref() if prior_focus else null
		if is_instance_valid(previous) and previous.is_inside_tree(): previous.grab_focus())
	return shade

func open_storm():
	if is_instance_valid(storm) or not g.gate_ready() or sim.r.trial!="": return
	if get_child(-1)!=note or page not in ["静修","交锋"]: return
	var shade=modal()
	storm=put(preload("res://ui/storm_rite.gd").new(),0,0,1600,900,shade)
	storm.setup(self,shade)

func remember_return():
	if sim.summary.is_empty(): return
	last_summary = sim.summary.duplicate(true)
	sim.r.return_snapshot = last_summary.duplicate(true)

func open_journal(tab=0,id="",challenge=false):
	if sim.r.trial!="": tab=1
	battle_record=modal()
	var pane=put(preload("res://ui/encounter_desk.gd").new(),128,97,1344,706,battle_record)
	pane.open(self,tab,id,challenge)

func report(replay=false):
	var data = last_summary if replay else sim.summary
	if not data.is_empty():
		var shade = modal()
		if not replay:
			remember_return()
			AudioManager.play_sfx("loot")
		preload("res://ui/return_receipt.gd").present(self,shade,data,replay)
		sim.summary.clear()
		return
	open_journal()

func action_button(label,x,y,w,job):
	var b = dusk(label,x,y,w,job)
	b.size.y = 48
	b.add_theme_font_size_override("font_size",21)
	return b

func home():
	outline(txt(DataDB.get_entry("caves",g.cave_id).name,45,563,164,35,Style.GOLD),4)
	retreat_label=outline(txt("·  静修中",190,575,155,23,Style.JADE),4)
	climate_label=outline(txt("",344,575,204,21,Style.MIST),4)
	pulse_time=sim.r.seconds
	pulse_income=sim.earned
	storm_bar=bar(46,646,440,0,Style.GOLD)
	pace = outline(txt("",46,620,526,23,Style.WHITE),4)
	eta = outline(txt("",46,659,519,21,Style.MIST),4)
	activity = action_button("修行记录",42,712,153,return_to_run)
	idle_toggle = action_button("",207,712,175,toggle)
	idle_toggle.tooltip_text="只自动突破小境界，九层圆满后须亲自渡劫"
	storm_button=gilt("渡 劫",207,712,175,open_storm)
	storm_button.size.y=48
	manual_btn = gilt("突 破",394,712,104,advance)
	manual_btn.size.y = 48
	mail_btn=action_button("案上来信",394,712,151,read_mail)
	mail_btn.tooltip_text="天南尺牍    ·    可随时合卷，原处照常修行"
	var gift = g.gears.is_empty() and (g.chests.get("starter",0)>0 or g.chests.get("chest_wood",0)>0)
	var action = ""
	var tip = ""
	var job = Callable()
	if gift:
		action = "开启赠礼"
		tip = "山门赠礼 · 领取青梢剑"
		job = first_chest
	elif not g.equipped_gear.has("weapon"):
		for gear in g.gears:
			if DataDB.get_entry("gear",gear.template).type=="weapon":
				action = "查看佩剑"
				tip = "装上佩剑提升战力"
				job = equip.bind(gear.uid,"")
				break
	if action=="" and sim.r.maps.has(sim.r.last_map):
		var id = sim.r.last_map
		var last = sim.track(id)
		action = "续战"+DataDB.get_entry("secret_realms",id).name+" · 第%d层"%last.level
		tip = "最高通关 %d 层"%last.best
		if last.target>0: tip += " · 待战 %d 层"%last.target
		job = enter.bind(id,false)
	var seal_x = 1164
	if action!="":
		var w = 300 if action.length()>5 else 196
		seal_x -= w+12
		var goal=gilt(action,1550-w,712,w,job)
		goal.size.y=48
		goal.add_theme_font_size_override("font_size",21)
		goal.tooltip_text = tip
	seal_btn = action_button("",seal_x,712,386,inspect_mark.bind("still"))
	seal_btn.add_theme_font_size_override("font_size",19)

func first_chest():
	unpack("starter" if g.chests.get("starter",0)>0 else "chest_wood",1)

func toggle():
	g.auto_breakthrough = not g.auto_breakthrough
	if g.auto_breakthrough: g.auto_stop_realm = -1
	g.autosave()
	show_page("静修")

func advance():
	var power=g.get_power()
	var health=g.hp_max
	if g.try_breakthrough():
		meditation.awaken()
		AudioManager.play_sfx("breakthrough")
		g.autosave()
		tell("突破至 "+g.get_realm_text()+"层    战力 %+.1f   气血 %+d"%[g.get_power()-power,g.hp_max-health])
	else:
		tell("修为不足或已达圆满")
	sim.refresh()
	refresh()

func time_left(seconds):
	if seconds>=86400: return "%d 天 %02d 时 %02d 分"%[int(seconds/86400),int(seconds/3600)%24,int(seconds/60)%60]
	if seconds<60: return "%d 秒"%maxi(0,ceili(seconds))
	if seconds>=3600: return "%d 时 %02d 分"%[int(seconds/3600),int(seconds/60)%60]
	return "%02d 分 %02d 秒"%[int(seconds/60),seconds%60]

func refresh():
	if is_instance_valid(hero_window): hero_window.refresh()
	if page=="世界":
		atlas.refresh()
		return
	hud_refresh()
	if is_instance_valid(trial_prize):
		trial_prize.text=trial_rewards()
	var gate=g.Storm.status(g)
	if page in ["静修","交锋"] and sim.r.trial=="":
		storm_button.visible=not gate.is_empty()
		if page=="交锋":
			temper_status.size.x=480 if storm_button.visible else 735
			if storm_button.visible: storm_button.text="渡劫  ·  "+gate.label
	if page=="静修":
		meditation.sync(sim)
		climate_label.text=meditation.sky_title
		retreat_label.text="·  待渡劫" if storm_button.visible else "·  静修中"
		idle_toggle.visible=not storm_button.visible and not g.at_limit()
		idle_toggle.text = "自动突破  "+("开" if g.auto_breakthrough else "关")
		var stage = sim.imprint_rank("still")
		var target = sim.imprints.still
		seal_btn.text = "松风印  ·  圆满    ›" if stage==4 else "松风印  ·  "+sim.RANKS[stage+1]+"还需 "+time_left(int(target.thresholds[stage])-int(sim.r.still_seconds))+"  ›"
		if stage>0 and sim.r.imprint=="": seal_btn.text = "已悟松风印  ·  前往佩戴  ›"
		seal_btn.tooltip_text = "山海志 · 累计静修可提升松风印"
		var need = g.get_cultivation_required()
		var finished = g.at_limit()
		pace.text = "已达最高境界" if finished else "修为 +%s / 分钟  ·  本次 +%s"%[num(60*sim.sitting_rate),num(sim.earned)]
		var left = sim.estimated_rest(need-g.cultivation)
		manual_btn.disabled = left>0 or finished
		manual_btn.visible = g.sub_level<9 and (not manual_btn.disabled or not g._can_auto_break())
		manual_btn.tooltip_text = "修为圆满后可手动突破"
		mail_btn.position.x=510 if manual_btn.visible else 394
		eta.text = "渡劫圆满" if finished else ("修为已满，随时可突破" if left==0 else "距圆满 "+time_left(left))
		if g.sub_level<9 and left>0 and g.growth_ticks()<9:
			eta.text+="    ·    下次成长 %d%%"%[(g.growth_ticks()+1)*10]
		elif g.sub_level<9 and left>0:
			eta.text+="    ·    "+("即将自动突破" if g._can_auto_break() else "圆满后可手动突破")
		meditation.field=sim.lineage.ticking_field()
		if meditation.field: eta.text+="   阵余 "+time_left(sim.lineage.row(1).field)
		pace.tooltip_text="洞府 ×%.1f    ·    "%g.get_cave_mult()+sim.Lineage.method_name(sim.lineage.state.method)+("    ·    聚灵阵 ×1.10" if meditation.field else "")
		if g.sub_level<9: pace.tooltip_text+="\n每一成修为自动提升攻击、防御和气血，突破时补齐最后一成。"
		pace.mouse_filter=Control.MOUSE_FILTER_PASS
		storm_bar.visible=storm_button.visible
		pace.position.y=606 if storm_button.visible else 620
		if storm_button.visible:
			storm_bar.value=gate.odds/10.
			pace.text=gate.name+"    ·    渡劫成功率  "+gate.label
			eta.text="距十成把握约 "+time_left(sim.estimated_rest(gate.remaining)) if gate.remaining>0 else "已封存 "+num(gate.bank)+" 修为    ·    后续按 %d%% 封存"%roundi(gate.factor*100)
			pace.tooltip_text="九层圆满    ·    静修和秘境修为均转为渡劫把握，十成必成"
		elif g.sub_level==9 and not finished:
			eta.text="距圆满 "+time_left(left)+"     圆满后可渡劫"
		# 含万亿单位的收益和长倒计时仍留在静修区内。
		for info in [pace,eta]:
			var sz=23 if info==pace else 21
			var width=526 if info==pace else 519
			var font=info.get_theme_font("font")
			while sz>17 and font.get_string_size(info.text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>width:
				sz-=1
			if info.get_theme_font_size("font_size")!=sz: info.add_theme_font_size_override("font_size",sz)
			info.size.x=width
	elif is_instance_valid(hall):
		hall.refresh()
	elif is_instance_valid(village):
		village.refresh()
	elif is_instance_valid(outfit):
		outfit.refresh()
	elif is_instance_valid(reliquary):
		reliquary.refresh()
	elif page=="五境录":
		Folio.refresh_world(self)
	elif page=="交锋":
		update_battle()
	elif is_instance_valid(gallery):
		gallery.refresh()
	elif is_instance_valid(treasury):
		treasury.refresh()
	elif page=="山海志":
		chronicle.refresh()

func _process(delta):
	life -= delta
	note.visible = ui.visible and life>0 and get_child(-1)==note
	if art.title or sim==null: return
	if is_instance_valid(storm) and storm.phase=="casting":
		previous_tick=Time.get_ticks_msec()
		return
	# Long stalls and suspended windows can give a clamped frame delta.
	var now = Time.get_ticks_msec()
	var gap = (now-previous_tick)*.001
	previous_tick = now
	if gap>2.0 and sim.r.trial=="":
		sim.resume_game(gap)
		remember_return()
		sim.summary.clear()
		sim.daily()
		g.autosave()
		previous_tick = Time.get_ticks_msec()
		tell("已补算暂停期间的挂机收益，可在修行记录回看")
		refresh()
		return
	var old_step = g.get_step()
	var old_ticks = g.growth_ticks()
	var was_ready = g.gate_ready()
	var was_certain = was_ready and g.storm_charge>=g.Storm.capacity(g)
	var old_power = g.get_power() if sim.r.fraction+delta>=1.0 else 0.0
	var old_hp = g.hp_max
	var was = sim.r.trial
	var prev = sim.r.seconds
	sim.advance(delta)
	if prev==sim.r.seconds: return
	sim.daily()
	if page=="静修" and sim.r.seconds-pulse_time>=6:
		sitting_feedback(old_step)
	if old_step!=g.get_step():
		if page=="静修": meditation.awaken()
		var unlocked = []
		for k in g.SLOT_KEYS:
			if g.OPEN_AT[g.SLOT_KEYS.find(k)]==g.realm and g.sub_level==1:
				unlocked.append(g.SLOT_NAMES[k])
		tell("突破至 "+g.get_realm_text()+"层   战力 %+.1f   气血 %+d"%[g.get_power()-old_power,g.hp_max-old_hp]+("    新增 "+"、".join(unlocked) if unlocked else ""))
	elif g.growth_ticks()>old_ticks and g.realm>=5 and was=="" and page in ["静修","交锋"]:
		tell("修为达 %d%%    战力 %+.1f    气血 %+d"%[g.growth_ticks()*10,g.get_power()-old_power,g.hp_max-old_hp])
	if g.gate_ready() and sim.r.trial=="" and not was_certain:
		var ready=g.Storm.status(g)
		if not was_ready or ready.odds==1000:
			AudioManager.play_sfx("breakthrough",-4.)
			if page=="静修": meditation.awaken()
			tell(ready.name+"已有十成把握    ·    后续修为按五成封存" if ready.odds==1000 else g.get_realm_text()+"层圆满    ·    可以渡劫，继续修炼可提高成功率")
			g.autosave()
	if was!="" and sim.r.trial=="":
		if is_instance_valid(battle_record): battle_record.queue_free()
		g.autosave()
		show_page("静修" if sim.current()=="" else "交锋")
		var won = sim.r.last_trial.won
		AudioManager.play_sfx("win" if won else "lose")
		tell(("%s  ·  %d 回合    "%[DataDB.get_entry("secret_realms",was).name,sim.r.last_trial.rounds])+sim.logline)
		life = 6.0
		return
	if sim.current()!="" and sim.battle().turn==0: g.autosave()
	if page=="交锋":
		var outcome = sim.logline
		if sim.battle().turn!=0:
			for j in sim.actions.size():
				var a = sim.actions[j]
				var friendly = a.guard or not a.player
				pop(a.message,Vector2(480 if friendly else 1115,426),Color("ffd1ac") if friendly else Color("aceedc"),j*.36)
		else:
			var gate=sim.journal.highlight
			if not gate.is_empty():
				var msg="闯过第 %d 层"%gate.level
				if gate.tries>1: msg="再战告捷    ·    第 %d 层"%gate.level
				elif gate.kind=="首领": msg="首领已破    ·    第 %d 层"%gate.level
				pop(msg,Vector2(800,394),Style.GOLD)
			else:
				pop("通关" if "得胜" in outcome else "回刷",Vector2(800,394),Color("aceedc"))
		if sim.battle().turn>0: art.play_turn(sim.actions)
		elif "得胜" in outcome: art.play_victory()
		if sim.battle().turn==0:
			if sim.last_drops.is_empty() and g.get_step()==old_step and get_child(-1)==note:
				AudioManager.play_sfx("clear" if "得胜" in outcome else "fail",-3.0)
		else: sound_turn()
	refresh()
	if not sim.last_drops.is_empty(): reward_notice(sim.last_drops)
	if not sim.discoveries.is_empty():
		if page=="静修": meditation.awaken()
		var notice = "山海志    "+"、".join(sim.discoveries.values())
		if old_step!=g.get_step():
			notice = note.text+"    ·    "+notice
		tell(notice)
		g.autosave()

	if not sim.lineage.news.is_empty():
		var text_note="    ·    ".join(sim.lineage.news)
		if not sim.discoveries.is_empty(): text_note=note.text+"    ·    "+text_note
		tell(text_note)
		g.autosave()

func sitting_feedback(old_step):
	var amount=sim.earned-pulse_income
	pulse_time=sim.r.seconds
	pulse_income=sim.earned
	if amount<=0 or g.get_step()!=old_step or g.gate_ready() or get_child(-1)!=note: return
	if not ui.visible or not SettingsManager.interface_motion: return
	var gain=outline(center("修为 +"+num(amount),592,249,416,25,Style.JADE),4)
	var tw=gain.create_tween()
	tw.tween_property(gain,"position:y",194.,1.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(gain,"modulate:a",0.,.68).set_delay(.87)
	tw.tween_callback(gain.queue_free)

func sound_turn():
	if not SettingsManager.combat_sounds or get_child(-1)!=note: return
	for j in sim.actions.size():
		var action = sim.actions[j]
		# 普通挂机只配我方一次出手，限次挑战再加对方的回应。
		if not action.player and sim.r.trial=="": continue
		var cue = "guard" if action.guard else ("hit" if action.player else "hurt")
		if not action.guard and not action.hit: cue = "evade"
		var strike = content.create_tween()
		strike.tween_interval(.12+j*.42)
		strike.tween_callback(play_turn_cue.bind(cue))

func play_turn_cue(cue):
	if not closing and page=="交锋" and get_child(-1)==note:
		AudioManager.play_sfx(cue,-5.0 if sim.r.trial=="" else -2.5)

func reward_notice(keys):
	if not badges.has("宝匣"): return
	if page=="交锋" and get_child(-1)==note: AudioManager.play_sfx("loot")
	if SettingsManager.interface_motion:
		var badge = badges["宝匣"]
		badge.pivot_offset = badge.size*0.5
		var pulse = badge.create_tween()
		pulse.tween_property(badge,"scale",Vector2.ONE*1.22,0.14)
		pulse.tween_property(badge,"scale",Vector2.ONE,0.29)
	if page!="交锋": return
	var names = []
	var grade = 0
	for key in keys:
		var d = DataDB.get_entry("chests",key)
		names.append(d.name)
		grade = maxi(grade,int(d.get("grade",0)))
	var tint = grade_colors[grade]
	var title = "  ·  ".join(names)
	var width = clampi(145+title.length()*25,298,502)
	var toast = panel(800-width*0.5,543,width,69)
	toast.mouse_filter = MOUSE_FILTER_IGNORE
	toast.add_theme_stylebox_override("panel",skin(Style.WHITE,tint))
	chest_icon(DataDB.get_entry("chests",keys[0]),14,6,57,tint,toast)
	center("获得  "+title,73,15,width-92,23,tint,toast)
	var tween = toast.create_tween()
	if SettingsManager.interface_motion:
		tween.tween_property(toast,"position:y",524,0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_interval(2.2)
		tween.tween_property(toast,"modulate:a",0.0,0.35)
	else:
		tween.tween_interval(2.77)
	tween.tween_callback(toast.queue_free)

func enter(id,special):
	if not sim.select(id,special):
		tell("今日挑战次数已用完" if special and sim.r.spent>=3 else "境界不足")
		return
	g.autosave()
	show_page("静修" if id=="" else "交锋")

func pop(text,origin,color,delay=0.0):
	if not SettingsManager.battle_text: return
	var label = txt(text,origin.x-240,origin.y,480,30,color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_constant_override("outline_size",8)
	label.add_theme_color_override("font_outline_color",DARK)
	var tween = label.create_tween()
	if delay>0.0:
		label.hide()
		tween.tween_interval(delay)
		tween.tween_callback(label.show)
	if not SettingsManager.interface_motion:
		tween.tween_interval(.65)
		tween.tween_callback(label.queue_free)
		return
	tween.tween_property(label,"position:y",origin.y-73,0.76)
	tween.parallel().tween_property(label,"modulate:a",0.0,0.38).set_delay(0.38)
	tween.tween_callback(label.queue_free)

func locate_source(id,target,shade):
	var area=preload("res://core/systems/tiannan.gd").REALMS.find(id)
	if area<0 or not sim.river.knows(area) or sim.r.trial!="": return
	var offset=scroll.scroll_vertical if is_instance_valid(scroll) else 0
	source_trace={"from":page,"origin":origin_page,"slot":slot_focus,"offset":offset,"id":id,"target":target,
		"hero":hero_return.duplicate(true),"selected":selected,"tab":box_tab}
	shade.queue_free()
	show_page("世界")
	atlas.show_site(area*4+3)

func return_source():
	if source_trace.is_empty(): return
	var data=source_trace.duplicate()
	slot_focus=data.slot
	hero_return=data.hero
	selected=data.selected
	show_page(data.from,true,data)
	if data.from=="宝匣" and data.tab!=0:
		box_tab=data.tab
		show_page("宝匣",true)
	if data.from=="秘境": gallery.choose(data.id)
	origin_page=data.origin
	if is_instance_valid(scroll): scroll.set_deferred("scroll_vertical",data.offset)
	preview(data.id,data.target)

func wish_tip(id):
	var wish=sim.Wish.info(sim)
	if wish.is_empty(): return "每卷可追踪一个目标。只作提示，修行照常进行。"
	if wish.id==id: return "取消追踪"+wish.title
	return "替换当前追踪的「"+wish.title+"」"

func set_wish(id) -> bool:
	if sim.r.trial!="" or not sim.Wish.valid(id): return false
	var prior=sim.Wish.info(sim)
	var cancel=not prior.is_empty() and prior.id==id
	if not sim.Wish.choose(sim,"" if cancel else id):
		tell("未能保存，仍保留原有目标")
		return false
	if cancel: tell("已取消追踪  ·  "+prior.title)
	else:
		var next=sim.Wish.info(sim)
		tell("已追踪「"+next.title+"」    "+next.hint)
	return true

func wish_chests(id=""):
	var goal=sim.Wish.info(sim,id)
	if goal.is_empty() or goal.chests.is_empty(): return
	box_selection[0]=goal.chests[0]
	show_page("宝匣",true)

func open_pair(id):
	if not DataDB.has_entry("combos",id) or sim.r.trial!="": return
	if hero_return.get("target")==page: hero_return.target="组合"
	outfit_state["组合"]={"tab":"全部","id":id,"choices":{}}
	show_page("组合",true)

func open_wish():
	if sim.r.trial!="": return
	var goal=sim.Wish.info(sim)
	if goal.is_empty(): return
	if goal.pair:
		open_pair(goal.id)
	elif goal.complete:
		browsed["行囊"]=Outfit.inventory(g).get(goal.id,-1)
		filter_items("全部")
	else: preview(DataDB.get_entry("gear",goal.id).source,goal.id)

func preview(id,target=""):
	if id in sim.Lineage.BOOKS:
		sect_index=sim.Lineage.BOOKS.find(id)
		sect_tab=3
		sect_product=id
		show_page("宗门")
		return
	if not DataDB.has_entry("secret_realms",id) or sim.r.trial!="": return
	var pane=put(preload("res://ui/loot_preview.gd").new(),104,68,1392,764,modal())
	pane.open(self,id,target)


var trial_prize: Label
var trial_crystal_min: int

func trial_rewards():
	var bonus="" if g.at_limit() else "  ·  修为 +"+num(g.trial_cultivation())
	return "胜出  ·  秘藏 ×2  ·  晶石至少 %d"%trial_crystal_min+bonus

func trial_preview(id):
	var shade = modal()
	var wrap = paper(282,148,1036,604,true,shade)
	var d = DataDB.get_entry("secret_realms",id)
	var foe = sim.challenge_preview(id)
	var level = sim.challenge_level(id)
	icon("令",49,39,54,SEAL,wrap)
	txt(d.name+"  ·  限次挑战",123,42,560,36,INK,wrap)
	txt("今日剩余  %d / 3"%[3-sim.r.spent],751,53,240,24,SEAL,wrap)
	ribbon(49,118,938,wrap)
	var pict = put(TextureRect.new(),53,148,283,224,wrap)
	paper_button("搭配试阵",77,383,237,func():
		shade.tree_exited.connect(open_journal.bind(3,id,true),CONNECT_DEFERRED)
		shade.queue_free(),false,wrap)
	pict.texture = preload("res://ui/spirit_art.gd").foe(int(d.tile)+6)
	pict.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pict.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pict.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	txt(foe.name+"   ·   "+d.boss_skill,367,153,620,27,INK,wrap)
	txt("气血 %d   攻击 %.1f   防御 %.1f"%[foe.max,foe.atk,foe.def],367,210,630,23,TEA,wrap)
	txt(d.boss_guide,367,251,647,20,BRONZE,wrap)
	trial_crystal_min=300*d.min_realm
	trial_prize=txt(trial_rewards(),367,299,623,21,PINE,wrap)
	trial_prize.tooltip_text="按获胜时本层需求的 25% 计算，最多折合本层参考静修 30 分钟。九层圆满后用于蓄势和封存。"
	trial_prize.mouse_filter=Control.MOUSE_FILTER_PASS
	var boxes = []
	for j in 5:
		boxes.append(DataDB.get_entry("chests","trial_"+d.prefix+str(j)).name.trim_prefix("秘藏·"))
	var loot_text = txt("、".join(boxes),367,342,625,20,TEA,wrap)
	loot_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt("首领可连击、反击。回气丹 %d 枚，低于四成气血自动服用。"%g.item_counts.get("pill_heal_small",0),367,411,643,19,TEA,wrap)
	ribbon(49,462,938,wrap)
	txt("入场扣 1 次，落败或撤离不退。
结束后继续原挂机。",51,489,476,21,TEA,wrap)
	paper_button("暂不挑战",516,507,197,shade.queue_free,false,wrap).grab_focus()
	paper_button("消耗 1 次挑战",736,507,245,func():
		shade.queue_free()
		if level!=sim.challenge_level(id):
			call_deferred("trial_preview",id)
			return
		enter(id,true),true,wrap).disabled=sim.r.spent>=3

func battle_ui():
	var challenge = sim.r.trial!=""
	retreat_until = 0
	for x in [40,1135]: glaze(x,131,425,117,false)
	hero_hp = txt("",63,138,382,23,Style.WHITE)
	hpbar = bar(66,179,372,100,Color("43d6b2"))
	stance = txt("",64,201,382,20,Style.MIST)
	enemy_hp = txt("",1157,138,383,23,Style.WHITE)
	foebar = bar(1160,179,373,100,Color("fd8767"))
	intent = txt("",1157,201,382,20,Style.MIST)
	glaze(501,16,598,99 if challenge else 135,false)
	if not challenge:
		ruler=put(preload("res://ui/floor_ruler.gd").new(),525,106,550,35)
		ruler.build(self)
	heading = center("",509,22,582,31,Style.GOLD)
	subtitle = center("",506,68,588,21,Style.MIST)
	ornament(0,594,1600,195,preload("res://ui/floor_ruler.gd").lower_wash)
	log_label = outline(txt("",44,644,1350,23,Style.WHITE),4)
	income = outline(txt("",45,681,1165,20,Style.JADE),4)
	activity = action_button("战斗记录",42,721,163,Folio.logbook.bind(self))
	temper_status=outline(txt("",409,730,735,21,Style.GOLD),3)
	temper_status.clip_text=true
	temper_status.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	if not challenge:
		storm_button=gilt("渡劫",906,717,235,open_storm)
		seal_btn = action_button("",602,159,396,inspect_mark.bind(sim.current()))
		seal_btn.add_theme_font_size_override("font_size",20)
		action_button("关卡复盘",1160,721,166,open_journal.bind(2,sim.current()))
		action_button("掉落预览",217,721,163,preview.bind(sim.current()))
		gilt("回府打坐",1354,717,196,enter.bind("",false))
	else:
		dusk("退出挑战",1354,717,196,withdraw)
		ornament(0,789,1600,111,Ink.riverbank)
		center("限次挑战中    ·    结束后恢复原挂机计划",350,820,900,23,Style.GOLD)
	refresh()

func withdraw():
	if sim.r.trial=="": return
	if Time.get_ticks_msec()>=retreat_until:
		retreat_until = Time.get_ticks_msec()+3200
		tell("撤离不退次数，3 秒内再次点击可退出挑战")
		return
	sim.journal.abandon()
	sim.r.last_trial = {"map":sim.r.trial,"rounds":sim.battle().turn,"won":false,"record":"已撤离"}
	sim.r.trial = ""
	sim.r.erase("fight")
	g.autosave()
	show_page("静修" if sim.current()=="" else "交锋")

# Show the next automatic response. This is a read-only view of the current turn.
func enemy_intent(m):
	if m.foe.type in ["首领","挑战"]:
		var guard = int(m.turn)%3==2
		match sim.current():
			"realm_forest":
				if guard: return "重击将至  ·  守势解毒"
				if int(m.turn)%4==1: return "蛇毒将至  ·  持续两次受击"
				if m.get("poison",0)>0: return "蛇毒未散  ·  守势可解"
			"realm_ravine":
				if m.life<g.hp_max*.4:
					return "残血追击  ·  自动服丹" if sim.needs_heal(m) else "气血不足四成  ·  警惕追击"
			"realm_mountain":
				if m.focus>0 and not guard: return "已经蓄势  ·  命中可破甲"
				if not guard: return "石甲护体  ·  减伤四成"
			"realm_volcano":
				if guard: return "烈焰将至  ·  守势散焰"
				return "聚焰 %d 层  ·  下次叠加一层"%m.get("heat",0)
			"realm_abyss":
				if guard: return "涨潮将至  ·  自动守势"
				if int(m.turn)%3==0: return "海潮退去  ·  出招增伤四成"
	if int(m.turn)%3==2: return "重击将至  ·  自动守势"
	return "敌攻 %.2f    敌防 %.2f"%[m.foe.atk,m.foe.def]

func update_battle():
	var m = sim.battle()
	var d = DataDB.get_entry("secret_realms",sim.current())
	if sim.r.trial=="":
		ruler.sync(m)
		var rank = sim.imprint_rank(sim.current())
		var mark = sim.imprints[sim.current()]
		seal_btn.text = mark.name+"  ·  "+("圆满" if rank==4 else "通关 %d 层可%s"%[mark.thresholds[rank],sim.RANKS[rank+1]])+"   ›"
	art.boss = m.foe.type in ["首领","挑战"]
	art.elite = m.foe.type=="精英"
	art.tile = int(DataDB.get_entry("monsters",d.waves[-1 if art.boss else 0]).tile)
	art.danger = int(m.turn)%3==2
	# Reduced-motion mode only redraws once the battle state actually changes.
	if not SettingsManager.interface_motion: art.queue_redraw()
	intent.add_theme_color_override("font_color",Style.PEACH if art.danger else Style.MIST)
	hero_hp.text = "我方   %d / %d"%[maxi(1,int(m.life)),g.hp_max]
	enemy_hp.text = "%s   %d / %d"%[m.foe.name,maxi(1,int(m.hp)),m.foe.max]
	hpbar.value = 100*m.life/g.hp_max
	foebar.value = 100*m.hp/m.foe.max
	stance.text = "蓄势 %d / 2    攻 %d    防 %d"%[m.focus,g.attack,g.defense]
	intent.text = enemy_intent(m)
	intent.tooltip_text = d.boss_guide if art.boss else ""
	intent.mouse_filter = MOUSE_FILTER_PASS if art.boss else MOUSE_FILTER_IGNORE
	heading.text = "%s    %s    %s"%[d.name,"第 %d 层"%m.level if sim.r.trial=="" else "限次试炼",m.foe.type]
	subtitle.text = "回合 %d   ·   自动战斗   ·   最高通关 %d 层"%[m.turn+1,m.best]
	if art.boss:
		subtitle.text = "回合 %d   ·   %s"%[m.turn+1,d.boss_skill]
	if m.target>0 and sim.r.trial=="" and m.target!=m.level:
		subtitle.text = "回刷中  ·  第 %d 回合  ·  "%[m.turn+1]+sim.retry_text(m.target,m.retry)
	elif m.target==m.level and sim.r.trial=="":
		subtitle.text = "重试第 %d 层   ·   回合 %d   ·   最高 %d 层"%[m.level,m.turn+1,m.best]
	if sim.shield and m.get("shield",0)>0:
		stance.text = "回澜已蓄势  ·  下次命中 +%d"%m.shield
	elif sim.shield and m.turn==2:
		stance.text = "回澜  ·  第三回合可抵挡 %d"%sim.tide_charge(g.hp_max)
	stance.add_theme_color_override("font_color",Style.GOLD if "回澜" in stance.text else Style.MIST)
	show_temper(m)
	log_label.text = sim.logline if sim.logline!="" else "已接续上次回合，战斗中"
	log_label.add_theme_color_override("font_color",Style.GOLD if sim.tide_notice!="" else Style.WHITE)
	log_label.add_theme_font_size_override("font_size",20 if log_label.text.length()>48 else 23)
	income.text = "本次得胜 %d 场     晶石 +%d     宝匣 ×%d     修为 +%s"%[sim.session_wins,sim.session_coins,sim.session_boxes,num(sim.earned)]

func show_temper(m):
	var key=m.get("temper","")
	temper_status.text=""
	if key=="":
		if sim.forge.state.active!="":
			temper_status.text="器性   ·   下场起启用"+sim.Temper.title(sim.forge.state.active)
		return
	var equipped=false
	for slot in ["artifact_1","artifact_2"]:
		if sim.ability.get(slot,{}).get("template","")==key: equipped=true
	var status="等待法宝首次发动" if equipped else "已卸下"
	if m.spent_power:
		status=m.temper_notes[-1] if not m.temper_notes.is_empty() else "本场已发动"
		if m.pending!="": status+="   ·   待生效"
	var title=DataDB.get_entry("gear",key).name
	if not m.spent_power: title+="   /   "+sim.Temper.title(key)
	temper_status.text=title+"     "+status

func inspect_mark(id):
	show_page("山海志")
	if chronicle.selected!=id: chronicle.select(id)

func catalog():
	if page in ["五境录","宗门"]:
		Folio.open(self)
		return
	if page=="山海志":
		chronicle = put(preload("res://ui/chronicle.gd").new(),0,0,1600,900)
		chronicle.open(self)
		return
	if page=="秘境":
		challenge_count = txt("",393,181,790,21,PINE)
	if page=="洞天":
		txt("点击画卷比较修行速度    ·    购入后立即入住",393,181,559,21,PINE)
		btn("洞府陈设",1000,168,177,Stalls.collection.bind(self,-1))
	if page=="坊市":
		village=Stalls.open(self)
		if village!=null: return
	scroll = put(ScrollContainer.new(),232,251,1144,494)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	if page in ["洞天","秘境"]:
		scroll.position = Vector2(200,251)
		scroll.size = Vector2(1200,494)
		gallery=preload("res://ui/landscape_gallery.gd").new()
		scroll.add_child(gallery)
		gallery.open(self)
		return
	var list = VBoxContainer.new()
	list.add_theme_constant_override("separation",12)
	scroll.add_child(list)
	if page=="坊市":
		scroll.size.y=405
		for id in DataDB.get_all("items"):
			store_card(line(list,""),id,DataDB.get_entry("items",id))
	else:
		settings(list)

func settings(list):
	txt("F11 切换全屏    ·    自动保存设置    ·    v"+str(ProjectSettings.get_setting("application/config/version")),393,181,746,21,PINE)
	var detail = btn("场景精绘  "+("开" if SettingsManager.scene_detail else "关"),946,168,222,set_detail,SettingsManager.scene_detail)
	detail.tooltip_text = "全屏时增强远山、松针与石纹的细节"
	var display = line(list,"显示方式")
	var modes = SettingsManager.get_resolutions()
	for i in modes.size():
		var res = modes[i]
		var current = not SettingsManager.fullscreen and i==SettingsManager.resolution_index
		btn("%d × %d"%[res.x,res.y],226+214*i,17,196,set_display.bind(i),current,display)
	btn("全屏",868,17,202,set_display.bind(-1),SettingsManager.fullscreen,display).tooltip_text = "F11 切换全屏"
	var row = line(list,"")
	var keys = ["master","music","sfx"]
	for i in keys.size():
		var key = keys[i]
		var x = i*366
		if i>0: block(x,18,1,51,BORDER,row)
		var caption = ["总音量","音乐","音效"][i]
		txt(caption,x+20,22,91,24,INK,row)
		var slider = put(HSlider.new(),x+108,25,170,38,row)
		slider.tooltip_text = caption+"音量" if i>0 else caption
		slider.accessibility_name = caption
		var track=skin(Color("d3e4d9"),Color("8b9e8c"))
		track.set_content_margin_all(4)
		slider.add_theme_stylebox_override("slider",track)
		for state in ["grabber","grabber_highlight"]:
			slider.add_theme_icon_override(state,Style.knob(state=="grabber_highlight"))
		for state in ["grabber_area","grabber_area_highlight"]:
			var filled=skin(PINE,PINE)
			filled.set_content_margin_all(4)
			slider.add_theme_stylebox_override(state,filled)
		slider.value = SettingsManager.get_volume(key)*100
		var value = center("%d%%"%slider.value,x+280,24,82,22,PINE,row)
		slider.value_changed.connect(func(v):
			value.text = "%d%%"%v
			SettingsManager.set_volume(key,v/100))
	var fx = line(list,"")
	block(550,18,1,51,BORDER,fx)
	txt("战斗飘字",23,7,270,25,INK,fx)
	txt("关闭后保留战报和掉落提示",23,46,272,19,TEA,fx)
	btn("开启",300,17,108,display_damage.bind(true),SettingsManager.battle_text,fx)
	btn("关闭",420,17,108,display_damage.bind(false),not SettingsManager.battle_text,fx)
	txt("后台节能",573,7,271,25,INK,fx)
	txt("后台降至 15 帧并静音",573,46,271,19,TEA,fx)
	btn("开启",850,17,108,set_quiet.bind(true),SettingsManager.quiet_background,fx)
	btn("关闭",970,17,108,set_quiet.bind(false),not SettingsManager.quiet_background,fx)
	var motion = line(list,"")
	block(550,18,1,51,BORDER,motion)
	txt("界面动效",23,7,270,25,INK,motion)
	txt("切页、悬停和开匣",23,46,272,19,TEA,motion)
	btn("轻柔",300,17,108,set_motion.bind(true),SettingsManager.interface_motion,motion)
	btn("即显",420,17,108,set_motion.bind(false),not SettingsManager.interface_motion,motion)
	txt("战斗音效",573,7,271,25,INK,motion)
	txt("关闭后仍保留宝匣和突破声",573,46,271,19,TEA,motion)
	btn("开启",850,17,108,set_combat_sounds.bind(true),SettingsManager.combat_sounds,motion)
	btn("关闭",970,17,108,set_combat_sounds.bind(false),not SettingsManager.combat_sounds,motion)
	var save = line(list,"")
	if g.current_slot==0:
		txt("天南试游    ·    本次进度不保存",23,8,684,24,INK,save)
		txt("结束后回到山门，正式三卷不受影响",23,46,676,20,TEA,save)
		btn("结束试游",784,17,286,leave,true,save)
		return
	txt("本机存档    ·    第 %d 卷"%g.current_slot,23,8,500,25,INK,save)
	txt("每 30 秒自动保存，离线最多结算 8 小时",23,46,510,20,TEA,save)
	btn("打开存档目录",554,17,218,func(): OS.shell_open(ProjectSettings.globalize_path("user://saves/")),false,save)
	btn("保存并返回山门",784,17,286,leave,true,save)

func set_detail():
	SettingsManager.scene_detail = not SettingsManager.scene_detail
	SettingsManager.save_settings()
	show_page("设置")

func set_combat_sounds(on):
	SettingsManager.combat_sounds = on
	if not on: AudioManager.silence_combat()
	SettingsManager.save_settings()
	show_page("设置")

func set_motion(on):
	SettingsManager.interface_motion = on
	SettingsManager.save_settings()
	show_page("设置")

func set_quiet(on):
	SettingsManager.quiet_background=on
	AudioManager.set_focused(get_window().has_focus())
	SettingsManager.save_settings()
	show_page("设置")

func display_damage(enabled):
	SettingsManager.battle_text = enabled
	SettingsManager.save_settings()
	show_page("设置")

func set_display(index):
	if index<0:
		if not SettingsManager.set_fullscreen(true):
			tell("从独立窗口启动后可切换全屏")
			return
	else:
		SettingsManager.set_resolution_index(index)
	show_page("设置")

func store_card(row,id,d):
	var permanent = d.type=="permanent"
	var price = g.get_upgrade_price(id) if permanent else d.price
	var count = g.upgrades.get(id,0) if permanent else g.item_counts.get(id,0)
	var full = permanent and count>=d.max_level
	treasure({"rune_attack":"feather","rune_defense":"artifact","rune_vitality":"mind"}.get(id,id),16,13,61,BRONZE if permanent else PINE,row)
	txt(d.name,91,22,184,24,INK,row)
	txt(d.desc.split("。")[0],275,11,501,21,PINE,row)
	txt(("等级 %d / %d"%[count,d.max_level]) if permanent else ("已持有 %d 枚"%count),275,46,470,19,TEA,row)
	var purchase = btn("已满级" if full else ("购买   %s 晶石"%MathUtils.format_number(price)),785,17,287,buy.bind(id),false,row)
	purchase.disabled = full
	purchase.tooltip_text = "单价 %d 晶石"%price

func line(list,s):
	var row := Panel.new()
	row.custom_minimum_size = Vector2(1100,88)
	var fill = Color("fffffbaf") if list.get_child_count()%2==0 else Color("bee1d866")
	var edge = skin(fill,Color("60968c65"))
	edge.set_border_width_all(0)
	edge.border_width_bottom=1
	row.add_theme_stylebox_override("panel",edge)
	list.add_child(row)
	txt(s,23,22,1050,25,INK,row)
	return row

func leave():
	if not g.autosave(): return
	g.has_save = false
	show_page("启程")

func move_in(id):
	var d = DataDB.get_entry("caves",id)
	if id not in g.owned_caves:
		if not g.spend_crystal(int(d.price)):
			tell("晶石不足")
			return
		g.owned_caves.append(id)
	AudioManager.play_sfx("tap")
	g.cave_id = id
	sim.select("")
	sim.refresh()
	g.autosave()
	show_page("静修")

func buy(id):
	var bought = g.buy_item(id)
	AudioManager.play_sfx("coin" if bought else "error")
	tell("已购入" if bought else "晶石不足或已满级")
	sim.refresh()
	g.autosave()
	show_page(page)

func open_inventory():
	var batch = {}
	for id in g.chests:
		if g.chests[id]>0: batch[id] = g.chests[id]
	if batch.is_empty():
		tell("暂无可开的宝匣")
		return
	open_batch(batch)

func unpack(id,count):
	open_batch({id:count})

var loot_note={}

func open_batch(batch):
	if sim.r.trial!="" or not g.has_save: return
	var result=LootSystem.collect(sim,batch)
	if result.is_empty() or result.has("error"):
		AudioManager.play_sfx("error")
		show_page("宝匣")
		tell(result.get("error","暂无可开的宝匣"))
		return
	var records=result.records
	result.erase("records")
	loot_note=result
	var opened=result.count
	for uid in records:
		var entry = records[uid]
		var item = g.find_gear(uid)
		var kind = DataDB.get_entry("gear",item.template).type
		var chest = DataDB.get_entry("chests",entry.chest)
		entry.source = chest.name
		if chest.has("source") and entry.chest!="starter":
			entry.source = DataDB.get_entry("secret_realms",chest.source).name+" · "+chest.name
		entry.label = "再得"
		if entry.old[0]<0: entry.label = "初获"
		elif entry.best>entry.old[0]: entry.label = "品质提升"
		elif item.refine>entry.old[1]: entry.label = "修炼提升"
		entry.growth = "修炼 %d 级"%(item.refine+1) if kind in ["spell","mind","manual"] else "%d 星"%item.refine
		if item.refine>entry.old[1]: entry.growth += "（+%d）"%(item.refine-entry.old[1])
		entry.growth += "    ·    副本 %d 件"%item.get("copies",0)
	drops = records
	box_count = opened
	if box_tab==4 and sim.Wish.info(sim).get("count",0)==0: box_tab=0
	if box_tab in [1,2,3] and is_instance_valid(treasury):
		var remaining=false
		for id in g.chests:
			if g.chests[id]>0 and treasury.category(id)==box_tab:
				remaining=true
				break
		if not remaining: box_tab=0
	AudioManager.play_sfx("chest")
	bag_filter = "全部"
	fresh_open = true
	show_page("开箱收获")

func filter_items(value,focus_slot=""):
	shelf_state.erase("行囊")
	slot_focus = focus_slot
	bag_filter = value
	show_page("行囊",true)

func matches(item,kind,slot):
	if slot_focus!="": return g.slot_base(slot_focus)==kind and slot==""
	match bag_filter:
		"丹药": return false
		"穿戴中": return slot!=""
		"可升星": return kind not in ["spell","manual","mind"] and item.refine<5 and item.get("copies",0)>=(1<<int(item.refine))
		"武器": return kind=="weapon"
		"防具": return kind in ["armor","ring","boots","hat","neck"]
		"术法": return kind in ["manual","mind","spell"]
		"法宝": return kind=="artifact"
	return true

const Outfit=preload("res://core/systems/outfit.gd")
const Change=preload("res://ui/loadout_change.gd")

func build(title,save) -> bool:
	if sim.r.trial!="" or title not in Outfit.NAMES: return false
	if save:
		if not Outfit.store(sim,title):
			tell("保存失败，保留原有搭配")
			return false
		AudioManager.play_sfx("tap")
		show_page("搭配")
		tell("已保存当前搭配  ·  "+title)
		return true
	var plan=Outfit.read_preset(sim,title)
	if not plan.saved: return false
	if plan.error!="":
		tell(plan.error)
		return false
	var delta=compare_loadout(plan.eq,plan.seal,plan.method)
	if not Outfit.apply(sim,plan):
		tell("未能切换，穿戴和道印均已还原")
		return false
	AudioManager.play_sfx("equip")
	show_page("搭配")
	tell("已切换  ·  "+title+"    战力 %+.1f    静修 %+.1f%%"%[delta.power,delta.speed])
	return true

func equipped_slot(id):
	for k in g.equipped_gear:
		if int(g.equipped_gear[k])==int(id): return k
	return ""

func inspect_slot(key,uid=-1):
	if key not in g.SLOT_KEYS: return
	if not is_instance_valid(hero_window): toggle_hero()
	if is_instance_valid(hero_window): hero_window.preview_item(key,uid)

func equip(id,slot):
	if slot!="":
		if g.equipped_gear.get(slot)==id and Change.commit(self,slot,-1): show_page(page)
		return
	var key=gear_destination(id)
	if key!="": inspect_slot(key,id)

func gear_destination(id):
	var worn=equipped_slot(id)
	if worn!="": return worn
	var item=g.find_gear(id)
	if item.is_empty(): return ""
	var kind=DataDB.get_entry("gear",item.template).get("type","")
	var first=""
	for key in g.SLOT_KEYS:
		if g.slot_base(key)!=kind or not g.slot_unlocked(key): continue
		if slot_focus==key: return key
		if first=="" or (g.equipped_gear.has(first) and not g.equipped_gear.has(key)): first=key
	return first

func pair_names(eq):
	var names = []
	for id in g.active_combos(eq):
		names.append(DataDB.get_entry("combos",id).name)
	return names

func compare_loadout(eq,imprint=null,method=null):
	var after = g.stats_with(eq)
	var old = pair_names(g.equipped_gear)
	var active = pair_names(eq)
	var changes = []
	for k in old:
		if k not in active: changes.append("失去 "+k)
	for k in active:
		if k not in old: changes.append("激活 "+k)
	var next_combos=g.active_combos(eq)
	var speed = g.cultivation_multiplier(after.cult_pct, "rain" in next_combos)
	var current = g.cultivation_multiplier(g.gear_totals().cult_pct, "rain" in sim.combos)
	if "moon" in next_combos: speed*=1.2
	if "moon" in sim.combos: current*=1.2
	if method!=null:
		speed*=sim.Lineage.cave_factor(method)
		current*=sim.Lineage.cave_factor(sim.lineage.state.method)
	if imprint!=null:
		speed *= sim.sitting_multiplier(imprint)
		current *= sim.sitting_multiplier(sim.r.imprint)
	return {"speed":100*(speed/current-1),"combos":"  ".join(changes),"power":g.power_of(after)-g.get_power(),"hp":after.hp_max-g.hp_max}

func wear(key):
	if selected==-1 or g.equipped_gear.has(key) or equipped_slot(selected)!="": return
	if not Change.commit(self,key,selected): return
	slot_focus=""
	selected=-1
	show_page("行囊")

func star(id):
	if sim.r.trial!="" or get_child(-1)!=note: return
	var item=g.find_gear(id)
	if item.is_empty(): return
	if item.refine>=5:
		tell("已达五星")
		return
	var stars=preload("res://core/systems/star_refinement.gd")
	if not stars.eligible(item): return
	if stars.highest(item)==item.refine:
		AudioManager.play_sfx("error")
		tell("需要 %d 件同名副本"%(1<<int(item.refine)))
		return
	var pane=put(preload("res://ui/star_refinement.gd").new(),292,164,1016,572,modal())
	pane.open(self,item)
