extends Control
## Four related pages share the same frame, tab order, live refresh and return target.
const Rules=preload("res://core/systems/outfit.gd")
const Change=preload("res://ui/loadout_change.gd")
const Style=preload("res://ui/ink_theme.gd")
const Ink=preload("res://ui/inkwork.gd")
const Art=preload("res://ui/world_art.gd")
const Option=preload("res://ui/collection_button.gd")
const F=Option.Face
const TITLES={"组合":"组合图鉴","搭配":"搭配预设","属性":"详细属性"}
const SEATS=["weapon","armor","hat","boots","neck","ring_1","ring_2","manual_1","mind","spell_1","spell_2","spell_3","artifact_1","artifact_2"]
const LEARNED=["manual","mind","spell"]
const GATE="res://assets/art/scenes/gate_v03.png"
const GOLD=Style.GOLD
const WHITE=Style.WHITE
const PALE=Style.MIST
const JADE=Style.JADE
const PEACH=Style.PEACH
const INK=Style.INK
const PINE=Style.PINE
const TEA=Style.TEA
const BRONZE=Style.BRONZE
var v
var g
var sim
var state
var left
var right
var tabs={}
var level
var body
var cache={}
var last=[]
var close_button

func open(owner_view):
	v=owner_view
	g=v.g
	sim=v.sim
	if not v.outfit_state.has(v.page): v.outfit_state[v.page]={}
	state=v.outfit_state[v.page]
	mouse_filter=MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	v.glaze(0,0,1304,642,true,self).scenery=false
	v.icon("角色",28,16,46,GOLD,self)
	v.txt(v.HERO_NAME,89,14,132,33,WHITE,self)
	level=v.txt("",209,23,198,20,JADE,self)
	var i=0
	for dest in TITLES:
		var b=option(self,TITLES[dest],F.HEADER,450+202*i,15,184,47,go.bind(dest),22)
		b.mark(dest==v.page)
		b.tooltip_text=TITLES[dest]+"    Ctrl+Tab 切换"
		tabs[dest]=b
		i+=1
	var back=v.back_page()
	var caption="返回"+("战斗" if back=="静修" and sim.current()!="" else back)
	close_button=option(self,"×",F.HEADER,1229,15,51,47,v.show_page.bind(back),32)
	close_button.tooltip_text=caption+"    Esc"
	close_button.accessibility_name="关闭"+TITLES[v.page]
	var back_label=v.txt(caption,1091,23,128,19,PALE,self)
	back_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	back_label.mouse_filter=MOUSE_FILTER_STOP
	back_label.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	back_label.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
			back_label.accept_event()
			v.show_page(back))
	v.paper(14,77,770,551,false,self).scenery=false
	v.glaze(796,77,494,551,false,self).scenery=false
	rebuild()

func go(dest):
	if not is_inside_tree() or dest==v.page: return
	if v.hero_return.get("target")==v.page: v.hero_return.target=dest
	v.show_page(dest,true)

func handle_key(e):
	if e.keycode!=KEY_TAB or not e.ctrl_pressed: return false
	var pages=TITLES.keys()
	var index=pages.find(v.page)+(-1 if e.shift_pressed else 1)
	go(pages[posmod(index,pages.size())])
	return true

func signature():
	return [g.get_step(),g.equipped_gear.duplicate(),g.get_power(),sim.sitting_rate,sim.lineage.state.method,
		sim.forge.state.active,sim.r.imprint,sim.imprint_rank(sim.r.imprint),g.gears.size(),sim.r.get("wish","")]

func refresh():
	if not is_inside_tree() or v.get_child(-1)!=v.note: return
	if last!=signature(): rebuild()

func rebuild():
	last=signature()
	level.text=g.get_realm_text()+"层  ·  "+sim.r.root+"灵根"
	if is_instance_valid(body):
		remove_child(body)
		body.queue_free()
	body=v.put(Control.new(),0,0,1304,642,self)
	body.mouse_filter=MOUSE_FILTER_IGNORE
	left=v.put(Control.new(),29,92,740,521,body)
	right=v.put(Control.new(),796,77,494,551,body)
	left.mouse_filter=MOUSE_FILTER_IGNORE
	right.mouse_filter=MOUSE_FILTER_IGNORE
	display()

func display():
	pass

func option(parent,caption,face,x,y,w,h,job,sz=20):
	var b=v.put(Option.new(),x,y,w,h,parent)
	b.setup(caption,face,job)
	b.add_theme_font_size_override("font_size",sz)
	return b

func tag(parent,s,x,y,w,sz,tone,align=HORIZONTAL_ALIGNMENT_LEFT):
	var l=v.txt(s,x,y,w,sz,tone,parent)
	l.horizontal_alignment=align
	l.clip_text=true
	l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	return l

func scroll_panel(parent,x,y,w,h,total,handle=false):
	var scroll=v.put(ScrollContainer.new(),x,y,w,h,parent)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus=true
	if handle: v.scroll=scroll
	var page=Control.new()
	page.mouse_filter=MOUSE_FILTER_IGNORE
	page.custom_minimum_size=Vector2(w-19,maxi(total,h))
	scroll.add_child(page)
	return page

func focus_result(button):
	if is_instance_valid(button) and button.is_inside_tree() and not button.disabled:
		button.grab_focus()
		var holder=button.get_parent()
		if is_instance_valid(holder) and holder.get_parent() is ScrollContainer:
			holder.get_parent().ensure_control_visible.call_deferred(button)

func texture(path):
	if not cache.has(path): cache[path]=load(path)
	return cache[path]

func scene_for(id):
	var d=DataDB.get_entry("gear",id)
	return DataDB.get_entry("secret_realms",d.get("source","")).get("background",GATE)

static func veil(c):
	Ink.gradient(c,Rect2(Vector2.ZERO,c.size),Color("04222c76"),Color("062d32f9"))
	Ink.gradient(c,Rect2(Vector2.ZERO,c.size),Color("06242fb8"),Color("05273600"),true)
	c.draw_line(Vector2(0,c.size.y),c.size,Color("dabc80"),1.3,true)

func banner(title,caption,path=GATE,h=107):
	Art.image(v,right,texture(path),6,7,482,h)
	v.ornament(6,7,482,h,veil,right)
	v.outline(v.txt(title,25,18,451,31,GOLD,right),3)
	tag(right,caption,26,65,448,20,WHITE)

static func jewel(c):
	var p=c.size*.5
	var r=p.x-5
	c.draw_circle(p,r+2,Color("06272c"),true,-1,true)
	c.draw_circle(p,r,Color("f5f4dd"),true,-1,true)
	for i in 6: c.draw_circle(p,r-2-i*r*.13,Color("92cba623"),true,-1,true)
	c.draw_circle(p,r+1,Color("e5bd72"),false,1.55,true)
	c.draw_circle(p,r-3,Color("87644377"),false,1.,true)
	for i in 4: Ink.finial(c,p+Vector2.from_angle(i*PI*.5)*(r+1),Style.GOLD,.59)

func relic(parent,id,x,y,side):
	v.ornament(x,y,side,side,jewel,parent)
	var d=DataDB.get_entry("gear",id)
	v.treasure(d.type,x+10,y+10,side-20,GOLD,parent,id)

func item_name(uid):
	if uid==null or int(uid)<1: return "空位"
	var item=g.find_gear(int(uid))
	return DataDB.get_entry("gear",item.get("template","")).get("name","已遗失")

func describe(plan,key):
	match key:
		"seal": return sim.imprints.get(plan.seal,{}).get("name","未佩印")
		"method": return sim.Lineage.method_name(plan.method)
		"temper": return sim.Temper.title(plan.temper)
	return item_name(plan.eq.get(key))

func title_for(key):
	return {"seal":"道印","method":"传承","temper":"器性"}.get(key,g.SLOT_NAMES.get(key,""))

static func number(n):
	return "%.0f"%n if is_equal_approx(float(n),roundf(n)) else "%.1f"%n

static func triptych(c):
	var poly=Ink.cut(Rect2(Vector2.ZERO,c.size),7)
	Ink.wash(c,poly,Color("00192273"),Color("00192229"))
	for x in [152,304]: c.draw_line(Vector2(x,14),Vector2(x,c.size.y-14),Color("cddab64a"),1,true)

func metrics(y,plan={},live=false,parent=null):
	if not parent: parent=right
	var values=[g.get_power(),g.hp_max,60*sim.sitting_rate]
	var delta={}
	if not live:
		delta=v.compare_loadout(plan.eq,plan.get("seal"),plan.get("method"))
		values=[delta.power,delta.hp,delta.speed]
	v.ornament(19,y,456,78,triptych,parent)
	for i in 3:
		v.center(["战力","气血","修为 / 分" if live else "静修速度"][i],20+i*152,y+3,150,18,PALE,parent)
		var n=values[i]
		var same=absf(n)<.05
		var tone=WHITE if live else (PALE if same else (JADE if n>0 else PEACH))
		var label=v.num(n) if live else ("持平" if same else ("+" if n>0 else "")+number(n)+("%" if i==2 else ""))
		v.center(label,20+i*152,y+32,150,23 if label.length()<10 else 18,tone,parent)
	return delta

func consequences(y,plan,default_text="已激活的组合不变",temper=false):
	var before=v.pair_names(g.equipped_gear)
	var after=v.pair_names(plan.eq)
	var gain=[]
	var loss=[]
	for key in before:
		if key not in after: loss.append(key)
	for key in after:
		if key not in before: gain.append(key)
	if temper and plan.temper!=sim.forge.state.active and plan.temper=="": loss.append("器性·"+sim.Temper.title(sim.forge.state.active))
	var lines=[]
	if not gain.is_empty(): lines.append(["激活    "+"、".join(gain),JADE])
	if not loss.is_empty(): lines.append(["失去    "+"、".join(loss),PEACH])
	if lines.is_empty(): lines.append([default_text,PALE])
	for i in lines.size():
		var text=lines[i][0]
		var label=tag(right,text,25,y+30*i+(13 if lines.size()==1 else 0),444,19 if text.length()<23 else 17,lines[i][1])
		label.tooltip_text=text
		label.mouse_filter=MOUSE_FILTER_PASS

func footer_hint(label):
	v.ribbon(9,469,720,left)
	tag(left,label,14,484,708,19,TEA)

func warn(title,body_text,accept,action):
	var shade=v.modal()
	var p=v.paper(411,290,778,320,true,shade)
	p.scenery=false
	v.icon("角色",37,30,46,BRONZE,p)
	v.txt(title,96,29,642,31,INK,p)
	v.ribbon(40,96,696,p)
	Art.wrap(v,p,body_text,43,115,690,97,22,TEA)
	var cancel=v.btn("取消",40,228,255,shade.queue_free,false,p)
	cancel.grab_focus()
	v.btn(accept,323,228,413,func():
		if shade.is_queued_for_deletion(): return
		shade.tree_exited.connect(_after_confirmation.bind(action),CONNECT_DEFERRED)
		shade.queue_free(),true,p)
	return shade

func _after_confirmation(action):
	if is_inside_tree() and action.is_valid(): action.call()
