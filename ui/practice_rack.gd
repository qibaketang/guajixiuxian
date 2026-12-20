extends Control
## 功法、心法与三道自动施法位。穿戴和排序均由藏品页统一提交。
const Ink=preload("res://ui/inkwork.gd")
const Style=preload("res://ui/ink_theme.gd")
const KEYS=["manual_1","mind","spell_1","spell_2","spell_3"]
const POS=[8,152,308,452,596]

var shelf
var v
var buttons={}
var worn={}
var selected=-1
var realm=-1
var drag_source=""

func setup(owner_view):
	shelf=owner_view
	v=shelf.v
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter=MOUSE_FILTER_IGNORE
	for i in KEYS.size():
		var key=KEYS[i]
		var b=v.put(Button.new(),POS[i],6,136,100,self)
		buttons[key]=b
		for state in ["normal","hover","pressed","disabled","focus"]:
			b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		b.draw.connect(_paint.bind(key))
		b.pressed.connect(_activate.bind(key))
		b.set_drag_forwarding(_drag.bind(key) if i>=2 else Callable(),_can_drop.bind(key),_drop.bind(key))
	refresh()

func _draw():
	var outline=Ink.cut(Rect2(Vector2.ZERO,size),10)
	Ink.wash(self,outline,Color("16484a"),Color("092b35"))
	Ink.ridge(self,Rect2(5,19,425,88),.12)
	Ink.ridge(self,Rect2(364,23,371,84),.12,true)
	Ink.rim(self,outline,Color("c2a369"),1.3)
	for side in [-1,1]:
		draw_line(Vector2(298,56+side*9),Vector2(298,56+side*40),Color("c4b2879a"),1,true)
	Ink.finial(self,Vector2(298,56),Style.GOLD,.9)
	for x in [148,448,592]:
		draw_line(Vector2(x,23),Vector2(x,89),Color("bddbc333"),1,true)
		if x!=148:
			draw_polyline([Vector2(x-4,50),Vector2(x+2,56),Vector2(x-4,62)],Color("edcd91ca"),1.8,true)

func refresh():
	var changed=realm!=v.g.realm
	realm=v.g.realm
	for key in KEYS:
		var uid=int(v.g.equipped_gear.get(key,-1))
		if changed or worn.get(key,-2)!=uid:
			worn[key]=uid
			_populate(key)
		if changed or selected!=shelf.current: buttons[key].queue_redraw()
	selected=shelf.current

func _populate(key):
	var b=buttons[key]
	for child in b.get_children():
		b.remove_child(child)
		child.queue_free()
	var item=v.g.find_gear(worn[key])
	var kind=v.g.slot_base(key)
	var caption=v.g.SLOT_NAMES[key]
	var label="待装入"
	b.disabled=not v.g.slot_unlocked(key)
	b.mouse_default_cursor_shape=CURSOR_ARROW if b.disabled else CURSOR_POINTING_HAND
	if b.disabled:
		label=v.g.slot_requirement_text(key)+"境开放"
		v.icon("lock",17,17,35,Style.MIST,b).modulate.a=.7
		b.tooltip_text=caption+" · "+label
	elif not item.is_empty():
		label=DataDB.get_entry("gear",item.template).name
		v.treasure(kind,7,7,55,Style.GOLD,b,item.template)
		b.tooltip_text=caption+" · "+label+"\n点击查看详情"
		if kind=="spell": b.tooltip_text+="，拖到其他法术位调整施法顺序"
	else:
		b.tooltip_text="点击挑选"+("法术" if kind=="spell" else caption)
	b.accessibility_name=caption+" · "+label
	v.center(caption,62,20,69,19,Style.MIST if b.disabled else Style.GOLD,b)
	v.center(label,4,60,128,18 if b.disabled else 21,Style.MIST if item.is_empty() else Style.WHITE,b)
	b.queue_redraw()

func _paint(key):
	var b=buttons[key]
	var active=worn[key]!=-1 and selected==worn[key]
	var hot=not b.disabled and (b.is_hovered() or b.has_focus())
	var target=(shelf.dragged_kind==v.g.slot_base(key) or (drag_source!="" and drag_source!=key and key.begins_with("spell_"))) and not b.disabled
	var outline=Ink.cut(Rect2(1,1,134,98),7)
	if hot or active or target:
		var top=Color("318470b3") if hot else Color("377b715c")
		Ink.wash(b,outline,Color("041c28a1") if b.button_pressed else top,Color("0f4a537e"))
		Ink.rim(b,outline,Style.JADE if target else Style.GOLD,2.5 if target else (1.8 if hot else 1.1))
		if target: Ink.finial(b,Vector2(68,1),Style.GOLD,.9)
	if active: Ink.finial(b,Vector2(68,98),Style.GOLD)
	var p=Vector2(34,34)
	if worn[key]!=-1:
		b.draw_circle(p,26,Color("e0e6c4d9"),true,-1,true)
		b.draw_circle(p,27,Color("f2d8a7b0"),false,1,true)
	elif not b.disabled:
		b.draw_circle(p,20,Color("99cfc378"),false,1.3,true)
		b.draw_line(p-Vector2(9,0),p+Vector2(9,0),Style.JADE,2,true)
		b.draw_line(p-Vector2(0,9),p+Vector2(0,9),Style.JADE,2,true)

func _activate(key):
	AudioManager.play_sfx("click")
	if worn[key]!=-1:
		shelf.select_equipped(worn[key])
	else:
		shelf.filter_book("法术" if key.begins_with("spell_") else v.g.SLOT_NAMES[key],key)

func _drag(_point,key):
	if buttons[key].disabled or v.sim.r.trial!="": return null
	var item=v.g.find_gear(worn[key])
	if item.is_empty(): return null
	var ghost=Control.new()
	v.treasure("spell",-32,-32,64,Style.GOLD,ghost,item.template)
	buttons[key].set_drag_preview(ghost)
	drag_source=key
	for b in buttons.values(): b.queue_redraw()
	return {"rack":get_instance_id(),"uid":worn[key]}

func _can_drop(_point,data,key):
	if shelf.dragged_kind!="": return shelf.can_place(_point,data,key)
	if drag_source=="" or key==drag_source or v.sim.r.trial!="": return false
	if not data is Dictionary or data.get("rack")!=get_instance_id(): return false
	return v.g.slot_unlocked(key) and v.g.slot_unlocked(drag_source) and v.g.equipped_gear.get(drag_source,-1)==data.uid

func _drop(point,data,key):
	if shelf.dragged_kind!="":
		shelf.drop_item(point,data,key)
		return
	if _can_drop(point,data,key): shelf.swap_order(drag_source,key)

func _notification(what):
	if what==NOTIFICATION_DRAG_END and drag_source!="":
		drag_source=""
		for b in buttons.values(): b.queue_redraw()
