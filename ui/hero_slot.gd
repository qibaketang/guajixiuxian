extends Button
## 角色窗中的独立穿戴位。只传递装备编号，提交时重新验证归属与部位。
const Style=preload("res://ui/ink_theme.gd")
const Ink=preload("res://ui/inkwork.gd")
const Picker=preload("res://ui/hero_picker.gd")
var hero
var slot
var uid=-1
var filled=false
var locked=false
var active=false
var target=false
var trim=Style.BRONZE
var stars=0

func setup(window,key):
	hero=window
	slot=key
	for state in ["normal","hover","pressed","focus","disabled","hover_pressed"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	mouse_default_cursor_shape=CURSOR_POINTING_HAND
	pressed.connect(hero.pick.bind(slot))
	for sig in [mouse_entered,mouse_exited,focus_entered,focus_exited]:
		sig.connect(queue_redraw)
	sync()

func sync():
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var v=hero.v
	var g=v.g
	var seal=slot=="imprint"
	var kind="山海志" if seal else g.slot_base(slot)
	accessibility_name="道印" if seal else g.SLOT_NAMES[slot]
	uid=int(g.equipped_gear.get(slot,-1))
	var item=g.find_gear(uid)
	var imprint=v.sim.imprints.get(v.sim.r.imprint,{})
	filled=not imprint.is_empty() if seal else not item.is_empty()
	locked=not seal and not g.slot_unlocked(slot)
	var caption=accessibility_name
	var icon_size=54 if size.y>86 else 48
	var tone=Style.TEA
	stars=0
	if filled:
		if seal:
			caption=imprint.name
			tone=Style.BRONZE
			v.icon(kind,(size.x-icon_size)*.5,5,icon_size,tone,self)
		else:
			caption=DataDB.get_entry("gear",item.template).name
			tone=v.grade_colors[ItemQuality.tier_of(item.quality)]
			if kind not in ["manual","mind","spell"]: stars=clampi(int(item.refine),0,5)
			v.treasure(kind,(size.x-icon_size)*.5,3,icon_size,tone,self,item.template)
	else:
		var side=32 if locked else 39
		v.icon("lock" if locked else kind,(size.x-side)*.5,(size.y-26-side)*.5,side,Style.MIST,self).modulate.a=.56 if locked else .8
		tone=Color("9bbaba") if locked else Color("e3f6e9")
	trim=tone
	var nameplate=v.center(caption,3,size.y-32,size.x-6,18 if caption.length()<=4 else 16,tone,self)
	nameplate.clip_text=true
	nameplate.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	tooltip_text="道印 · "+imprint.get("name","未佩戴")+"\n前往山海志选择道印" if seal else Picker.slot_tip(v,slot)
	queue_redraw()

func _draw():
	var rect=Rect2(Vector2.ZERO,size)
	var hover=is_hovered() or has_focus()
	var rim=Style.GOLD if hover or active else (Color("d6b174") if filled else Color("8cb3a6"))
	var outline=Ink.cut(rect,9)
	Ink.wash(self,Ink.cut(rect.grow(2),10),Color("0418209b"),Color("021f26c9"))
	if filled:
		Ink.wash(self,outline,Color("fff7de") if hover or active else Color("fffcf1"),Color("e3eee0").lerp(trim,.15))
		Ink.rim(self,Ink.cut(rect.grow(-3),7),Color(trim,.52),1)
	else:
		Ink.wash(self,outline,Color("196265ed") if hover or active else Color("113c42dc"),Color("082831f2"))
		Ink.rim(self,Ink.cut(rect.grow(-3),7),Color("b0dfcf36"),1)
	Ink.rim(self,outline,rim,2 if hover or active else 1.2)
	if target:
		Ink.rim(self,Ink.cut(rect.grow(3),11),Style.JADE,3)
		Ink.finial(self,Vector2(0,size.y*.5),Style.GOLD)
		Ink.finial(self,Vector2(size.x,size.y*.5),Style.GOLD)
	elif active:
		Ink.rim(self,Ink.cut(rect.grow(3),11),Style.GOLD,1.4)
	if hover or active: Ink.finial(self,Vector2(size.x*.5,0),rim,.86)
	for i in stars:
		var p=Vector2(11,13+i*9)
		Ink.lozenge(self,p,Vector2(4,5),Color("945925"))
		Ink.lozenge(self,p,Vector2(2,3),Style.GOLD)

func _gui_input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT and uid!=-1:
		accept_event()
		Picker.apply_slot(hero,slot,-1)

func _get_drag_data(_pos):
	if uid==-1: return null
	var item=hero.v.g.find_gear(uid)
	if item.is_empty(): return null
	var ghost=Control.new()
	hero.v.treasure(hero.v.g.slot_base(slot),-32,-32,64,trim,ghost,item.template)
	set_drag_preview(ghost)
	return {"hero_uid":uid,"from_slot":slot}

func _can_drop_data(_pos,data):
	if slot=="imprint" or locked or not data is Dictionary or not data.has("hero_uid") or uid==data.hero_uid: return false
	var item=hero.v.g.find_gear(data.hero_uid)
	return not item.is_empty() and DataDB.get_entry("gear",item.template).get("type","")==hero.v.g.slot_base(slot)

func _drop_data(pos,data):
	if _can_drop_data(pos,data): Picker.apply_slot(hero,slot,data.hero_uid)
