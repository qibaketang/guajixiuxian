extends Control
## 角色面板覆盖在当前场景之上，窗口的开关与移动均不改变修行方式。
const Style=preload("res://ui/ink_theme.gd")
const Ink=preload("res://ui/inkwork.gd")
const Slot=preload("res://ui/hero_slot.gd")
const Picker=preload("res://ui/hero_picker.gd")
const PORTRAIT=preload("res://assets/art/characters/adept_court_v14.png")
const WIDTH=1216
const HEIGHT=728
const LEFT=["hat","weapon","ring_1","imprint"]
const RIGHT=["neck","armor","ring_2","boots"]
const LOWER=["manual_1","mind","spell_1","spell_2","spell_3","artifact_1","artifact_2"]
const HINT="点击查看    ·    右键卸下    ·    拖动同类装备互换"

var v
var shade
var title
var close_button
var dragging=false
var anchor=Vector2.ZERO
var stats
var picker
var slots={}
var actions={}
var fields={}
var progress
var hint
var remaining=0.0
var last_layout=[]
var drag_tip=false
var initial_gear={}
var fitting_from_bag=false

func setup(view,overlay):
	v=view
	shade=overlay
	shade.color=Color("03161dac")
	shade.gui_input.connect(_outside)
	initial_gear=v.g.equipped_gear.duplicate()
	position=_center() if v.hero_pos==Vector2.ZERO else v.hero_pos
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	get_window().focus_exited.connect(_stop_drag)
	var surface=v.glaze(0,0,WIDTH,HEIGHT,true,self)
	surface.scenery=false
	_header()
	v.ornament(18,71,708,472,_scene,self)
	for i in 4:
		_slot(LEFT[i],36,91+113*i,92,93)
		_slot(RIGHT[i],616,91+113*i,92,93)
	for i in LOWER.size():
		_slot(LOWER[i],24+i*99+(6 if i>=2 else 0)+(6 if i>=5 else 0),555,90,83)
	var panel=v.paper(738,71,460,567,false,self)
	panel.scenery=false
	stats=v.put(Control.new(),742,76,452,556,self)
	stats.set_drag_forwarding(Callable(),_can_unequip,_unequip)
	_attributes()
	_footer()
	refresh()
	set_process(false)

func _scene(c):
	var rect=Rect2(Vector2.ZERO,c.size)
	c.draw_texture_rect(PORTRAIT,rect,false)
	Ink.gradient(c,Rect2(0,0,168,472),Color("04252ed2"),Color("092d3200"),true)
	Ink.gradient(c,Rect2(540,0,168,472),Color("092d3200"),Color("04252ed2"),true)
	Ink.gradient(c,Rect2(0,433,708,39),Color("08252b00"),Color("08252bdc"))
	c.draw_rect(rect,Color("d6b16d"),false,1.5)
	c.draw_rect(rect.grow(-4),Color("f9e3ab73"),false,1)
	for x in [4,704]:
		for y in [4,468]: Ink.finial(c,Vector2(x,y),Style.GOLD,.78)

func _header():
	title=v.put(Control.new(),8,5,WIDTH-84,64,self)
	title.mouse_default_cursor_shape=CURSOR_DRAG
	title.tooltip_text="拖动标题移动窗口，双击回到中央"
	title.gui_input.connect(_drag)
	v.icon("角色",20,10,43,Style.GOLD,title)
	v.txt("角色",74,9,100,32,Style.GOLD,title)
	v.txt("│",169,14,32,23,Color("a6c3a5"),title)
	v.txt(v.HERO_NAME,211,10,119,30,Style.WHITE,title)
	fields.realm=v.txt("",338,14,200,24,Style.JADE,title)
	var talent=DataDB.get_entry("talents",v.g.talent_id).get("name","")
	var root=v.txt(v.sim.r.root+"灵根    ·    "+talent,610,16,504,21,Style.MIST,title)
	root.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	close_button=v.dusk("×",1144,13,52,dismiss,self)
	close_button.size.y=47
	close_button.add_theme_font_size_override("font_size",32)
	close_button.accessibility_name="关闭角色"
	close_button.tooltip_text="关闭角色  Esc"

func _slot(key,x,y,w,h):
	var b=v.put(Slot.new(),x,y,w,h,self)
	b.setup(self,key)
	slots[key]=b

func _attributes():
	var power=v.glaze(12,10,428,90,false,stats)
	power.scenery=false
	v.txt("战力",22,24,83,26,Style.MIST,power)
	fields.power=v.txt("",109,10,296,44,Style.GOLD,power)
	fields.power.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	for i in 4:
		var x=24+(i%2)*216
		var y=115+int(i/2)*47
		var key=["气血","攻击","防御","速度"][i]
		v.txt(key,x,y,64,21,Style.TEA,stats)
		var value=v.txt("",x+57,y-2,124,24,Style.INK,stats)
		value.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		fields[key]=value
	actions["属性"]=v.btn("详细属性",14,210,424,go.bind("属性"),false,stats)
	actions["属性"].size.y=46
	v.ribbon(15,274,422,stats)
	fields.meter_title=v.txt("修为",21,288,72,22,Style.BRONZE,stats)
	fields.cultivation=v.txt("",93,288,336,21,Style.PINE,stats)
	fields.cultivation.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	progress=v.put(preload("res://ui/spirit_meter.gd").new(),21,332,409,14,stats)
	progress.pigment=Color("4cddbd")
	v.ribbon(15,370,422,stats)
	for i in 4:
		var key=["宗门","身份","传承","组合"][i]
		v.txt(key,22,382+41*i,79,21,Style.BRONZE,stats)
		var value=v.txt("",108,382+41*i,323,21,Style.INK,stats)
		value.clip_text=true
		value.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		value.mouse_filter=MOUSE_FILTER_PASS
		value.set_drag_forwarding(Callable(),_can_unequip,_unequip)
		fields[key]=value

func _footer():
	v.ribbon(20,651,1176,self)
	hint=v.txt(HINT,27,672,570,19,Style.MIST,self)
	hint.clip_text=true
	hint.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	hint.mouse_filter=MOUSE_FILTER_PASS
	for i in 3:
		var key=["组合","搭配","器性"][i]
		var label=["组合图鉴","搭配预设","法宝器性"][i]
		actions[key]=v.dusk(label,609+197*i,661,187,go.bind(key),self)

func refresh():
	var g=v.g
	fields.realm.text=g.get_realm_text()+"层"
	var values={"power":int(g.get_power()),"气血":int(g.hp_max),"攻击":int(g.attack),"防御":int(g.defense),"速度":int(v.sim.attributes["速度"])}
	for key in values:
		var l=fields[key]
		l.text=str(values[key])
		var large=l.text.length()>8
		l.add_theme_font_size_override("font_size",(31 if large else 44) if key=="power" else (18 if large else 24))
	var need=g.get_cultivation_required()
	fields.cultivation.text=v.num(g.cultivation)+" / "+v.num(need) if not g.at_limit() else "渡劫圆满"
	progress.growth_marks=g.sub_level<9
	progress.value=g.cultivation*100.0/maxf(need,1.0) if not g.at_limit() else 100.0
	fields.cultivation.mouse_filter=MOUSE_FILTER_PASS
	fields.cultivation.tooltip_text="每积累一成修为，攻击、防御和气血同步提升。突破时补足最后一成。" if progress.growth_marks else "九层圆满后由你决定何时引雷。" if not g.at_limit() else ""
	var gate=g.Storm.status(g)
	fields.meter_title.text="修为" if gate.is_empty() else "渡劫"
	progress.pigment=Color("4cddbd") if gate.is_empty() else Style.GOLD
	if not gate.is_empty():
		progress.value=gate.odds/10.
		fields.cultivation.text=gate.name+"    "+gate.label
	var line=v.sim.lineage
	var home=line.state.home
	fields["宗门"].text=line.NAMES[home] if home!=line.FREE else "尚未入门"
	fields["身份"].text=line.rank_name(home) if home!=line.FREE else "散修"
	fields["传承"].text=line.method_name(line.state.method)
	var layout=[g.realm,g.equipped_gear.duplicate(),v.sim.r.imprint]
	if is_instance_valid(picker) and not last_layout.is_empty() and layout==last_layout:
		picker.refresh_preview()
	if layout!=last_layout:
		if not last_layout.is_empty():
			for b in slots.values(): b.sync()
			if is_instance_valid(picker): pick(picker.slot,true)
		last_layout=layout
		var names=v.pair_names(g.equipped_gear)
		fields["组合"].text="、".join(names) if not names.is_empty() else "暂未激活"
		fields["组合"].tooltip_text=fields["组合"].text

func feedback(message):
	hint.text=message
	hint.tooltip_text=message
	hint.add_theme_color_override("font_color",Style.GOLD)
	remaining=3.2
	set_process(true)

func _process(delta):
	remaining-=delta
	if remaining>0 or drag_tip: return
	hint.text=_guide()
	hint.tooltip_text=""
	hint.add_theme_color_override("font_color",Style.MIST)
	set_process(false)

func preview_item(key,uid=-1):
	fitting_from_bag=v.page=="行囊"
	pick(key,true,uid)

func pick(key,rebuild=false,uid=-1):
	if key=="imprint":
		go("山海志")
		return
	if not rebuild: AudioManager.play_sfx("click")
	if is_instance_valid(picker):
		var same=picker.slot==key
		if same and not rebuild:
			back()
			return
		if v.g.slot_base(picker.slot)==v.g.slot_base(key):
			if uid==-1: uid=picker.preferred_uid
		else: fitting_from_bag=false
		close_picker()
	stats.hide()
	slots[key].active=true
	slots[key].queue_redraw()
	picker=v.put(Picker.new(),742,76,452,556,self)
	picker.setup(self,key,uid)
	if remaining<=0: hint.text=_guide()

func _guide():
	if not fitting_from_bag or not is_instance_valid(picker): return HINT
	if picker.tiles.is_empty(): return "Esc 返回行囊"
	if v.g.slot_base(picker.slot) in ["spell","artifact","ring"]:
		return "点同类格切换试穿位置    ·    Esc 返回行囊"
	return "确认后返回行囊    ·    Esc 取消"

func close_picker():
	if not is_instance_valid(picker): return
	var b=slots[picker.slot]
	b.active=false
	b.queue_redraw()
	remove_child(picker)
	picker.queue_free()
	picker=null
	stats.show()

func _notification(what):
	if what==NOTIFICATION_DRAG_BEGIN and is_inside_tree():
		var data=get_viewport().gui_get_drag_data()
		if not data is Dictionary or not data.has("hero_uid"): return
		drag_tip=true
		for b in slots.values():
			b.target=b._can_drop_data(Vector2.ZERO,data)
			b.queue_redraw()
		hint.text="拖至同类位置互换，拖到右侧面板卸下" if data.from_slot!="" else "拖到亮起的位置穿戴，松开到其他位置取消"
		hint.add_theme_color_override("font_color",Style.GOLD)
	elif what==NOTIFICATION_DRAG_END and drag_tip:
		drag_tip=false
		for b in slots.values():
			b.target=false
			b.queue_redraw()
		hint.text=hint.tooltip_text if remaining>0 else _guide()
		hint.add_theme_color_override("font_color",Style.GOLD if remaining>0 else Style.MIST)

func _can_unequip(_point,data):
	if not data is Dictionary or data.get("from_slot","") not in v.g.SLOT_KEYS: return false
	return v.g.equipped_gear.get(data.from_slot,-1)==data.get("hero_uid",-2)

func _unequip(point,data):
	if _can_unequip(point,data): Picker.apply_slot(self,data.from_slot,-1)

func _center():
	return (shade.size-size)*.5

func _stop_drag():
	dragging=false

func _drag(event):
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		dragging=event.pressed and not event.double_click
		anchor=event.position
		if event.pressed and event.double_click: position=_center()
	elif dragging and event is InputEventMouseMotion:
		position=(position+event.position-anchor).round().clamp(Vector2(8,8),shade.size-size-Vector2(8,8))
	v.hero_pos=position

func _outside(event):
	if not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT: return
	for b in v.ui.find_children("*","Button",true,false):
		if b.accessibility_name in ["角色","查看修士"] and b.is_visible_in_tree() and b.get_global_rect().has_point(event.global_position):
			dismiss()
			return

func back():
	if fitting_from_bag: dismiss()
	elif is_instance_valid(picker): close_picker()
	else: dismiss()

func go(dest):
	shade.tree_exited.connect(v.hero_destination.bind(dest),CONNECT_DEFERRED)
	dismiss()

func dismiss():
	if v.hero_window!=self: return
	v.hero_window=null
	shade.queue_free()
	if is_instance_valid(v.reliquary):
		var bag=v.reliquary
		bag.show()
		if initial_gear!=v.g.equipped_gear: bag.after_change(bag.current)
		else: bag.refresh()
	elif v.page=="开箱收获" and is_instance_valid(v.treasury):
		if initial_gear!=v.g.equipped_gear: v.treasury.refresh_prize()
	elif initial_gear!=v.g.equipped_gear and v.page in ["属性","搭配","组合"]:
		v.show_page(v.page)
