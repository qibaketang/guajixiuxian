extends RefCounted
## 碧霄 · 行止。只绘制导航与场景边缘，实际修行和战局由 Journey 驱动。
const Ink = preload("res://ui/inkwork.gd")
const Style = preload("res://ui/ink_theme.gd")
const BASE = ["角色","洞府","秘境","行囊","宝匣","坊市"]
const SIDE = ["世界","宗门"]
const TIPS = {
	"角色":"查看属性、穿戴与道印", "洞府":"选择洞府或回府打坐", "秘境":"挂机推层与限次挑战",
	"行囊":"管理装备、法宝、功法与法术",
	"世界":"游览各地，翻阅山海志", "宗门":"查看门派、师承与贡献", "坊市":"购买灵纹、回气丹等物品",
	"宝匣":"查看与开启宝匣", "设置":"声音、显示与存档"
}

# Soft falloff at corners, with no opaque bar across the illustration.
static func shade(c, origin: Vector2, extent: Vector2, opacity: float):
	var center = Color("031d29")
	var to = Color(center,0)
	var prev = origin + Vector2(extent.x,0)
	for i in range(1,25):
		var at = origin+Vector2.from_angle(PI*.5*i/24.0)*extent
		c.draw_polygon([origin,prev,at],[Color(center,opacity),to,to])
		prev = at

static func frame(c):
	for i in 2:
		shade(c,Vector2.ZERO,Vector2(763,273),.98)
		shade(c,Vector2(1600,0),Vector2(-644,212),.90)
	Ink.gradient(c,Rect2(0,708,1600,192),Color("021c2700"),Color("031e29f7"))
	Ink.gradient(c,Rect2(0,811,1600,89),Color("05293700"),Color("03212b99"))
	Ink.ridge(c,Rect2(0,798,713,102),.15)
	Ink.ridge(c,Rect2(887,798,713,102),.15,true)

static func left_wash(c):
	for i in 2:
		shade(c,Vector2(0,900),Vector2(745,-425),1.)
		shade(c,Vector2(1600,900),Vector2(-450,-303),.98)
	# 云山墨底在导航上沿收束，中部留给蒲团与香炉。
	Ink.gradient(c,Rect2(0,712,1600,70),Color("06273200"),Color("062732a0"))
	Ink.gradient(c,Rect2(0,782,1600,118),Color("062732a0"),Color("031d2944"))
	for side in 2:
		c.draw_set_transform(Vector2(800,782),0,Vector2(1-2*side,1))
		Ink.gradient(c,Rect2(14,0,768,1.25),Color("ecc487bc"),Color("e7c28100"),true)
		Ink.lozenge(c,Vector2(10,0),Vector2(2,2),Style.GOLD)
	c.draw_set_transform(Vector2.ZERO)
	Ink.finial(c,Vector2(800,782),Style.GOLD,.86)

static func letter(c):
	var paper = Ink.cut(Rect2(3,6,32,22),2)
	Ink.wash(c,paper,Color("fff5ce"),Color("cb9c58"))
	Ink.rim(c,paper,Color("805835"),1.2)
	c.draw_polyline([Vector2(4,8),Vector2(19,19),Vector2(34,8)],Color("825932"),1.5,true)
	c.draw_circle(Vector2(19,18),4.5,Style.SEAL,true,-1,true)
	Ink.lozenge(c,Vector2(19,18),Vector2(2,2),Style.GOLD)

static func glint(c):
	var mid=c.size*.5
	c.draw_circle(mid,8,Color("91f4d554"),false,1.1,true)
	Ink.lozenge(c,mid,Vector2(3,11),Style.JADE)
	Ink.lozenge(c,mid,Vector2(10,2),Style.JADE)
	Ink.lozenge(c,mid,Vector2(3,4),Style.WHITE)

static func promotion_wash(c):
	var mid=c.size*.5
	for side in 2:
		c.draw_set_transform(Vector2(mid.x,0),0,Vector2(1-2*side,1))
		Ink.gradient(c,Rect2(0,0,mid.x,c.size.y),Color("042232eb"),Color("06263300"),true)
		for y in [0,c.size.y]:
			Ink.gradient(c,Rect2(0,y,mid.x,1.3),Style.GOLD,Color("ffdfa100"),true)
	c.draw_set_transform(Vector2.ZERO)
	Ink.finial(c,Vector2(mid.x,0),Style.GOLD)

static func battle_wash(c):
	Ink.gradient(c,Rect2(0,570,1600,133),Color("001c2900"),Color("001c29d8"))
	Ink.gradient(c,Rect2(0,703,1600,108),Color("001c29d8"),Color("001c2900"))

static func menu(v):
	var active = v.section()
	for i in BASE.size():
		var dest = BASE[i]
		var x = 300+i*200
		item(v,dest,x,779,156,116,active,false)
		if i>0: v.ornament(x-102,821,4,45,divider)
	for i in SIDE.size():
		item(v,SIDE[i],1525,348+i*111,114,108,active,true)

static func divider(c):
	var p = Vector2(2,c.size.y*.5)
	Ink.lozenge(c,p,Vector2(.9,p.y),Color("ffd894a0"))
	Ink.lozenge(c,p,Vector2(2.6,4),Style.GOLD)

static func item(v,dest,x,y,w,h,active,side):
	var b = v.btn("",x-w*.5,y,w,v.navigate.bind(dest))
	b.size.y = h
	b.tab = true
	b.selected = dest==active
	b.accessibility_name = dest
	b.tooltip_text = TIPS[dest]
	var size = 64 if side else 74
	v.icon(dest,(w-size)*.5,3,size,Style.GOLD,b)
	var nameplate = v.center(dest[0]+" "+dest[1],0,size+1,w,24,Style.GOLD if b.selected else Style.WHITE,b)
	v.outline(nameplate,5)
	if dest=="宝匣":
		var badge = v.center("",101,1,41,17,Style.WHITE,b)
		badge.add_theme_stylebox_override("normal",Style.box(Color("a93520"),Color("ffcf89"),13))
		v.badges[dest]=badge

static func header(v,primary):
	v.ornament(0,0,1600,900,frame)
	if v.page=="静修": v.ornament(0,0,1600,900,left_wash)
	if v.page=="交锋": v.ornament(0,0,1600,900,battle_wash)
	var portrait = v.btn("",21,9,573,v.navigate.bind("角色"))
	portrait.size.y = 108
	portrait.tab = true
	portrait.accessibility_name = "查看修士"
	if v.sim.r.trial!="": portrait.disabled = true
	v.ornament(27,15,101,101,Ink.portrait)
	v.outline(v.txt("试游卷" if v.g.current_slot==0 else v.HERO_NAME,146,13,131,31,Style.WHITE),4)
	v.ornament(270,26,4,28,divider)
	v.headers.append(v.outline(v.txt("",295,20,218,24,Style.GOLD),4))
	v.meter = v.bar(151,64,420,0,Color("3ec7a3"))
	v.headers.append(v.outline(v.txt("",146,83,142,20,Style.WHITE),4))
	v.status = v.outline(v.txt("",288,83,289,20,Color("b4ffec")),4)
	v.status.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	v.headers.append(portrait)
	var currency_x=1010 if v.page=="静修" else 1256
	v.icon("晶石",currency_x,22,43,Style.JADE)
	v.headers.append(v.outline(v.txt("",currency_x+48,27,162,23,Style.WHITE),4))
	if v.sim.r.trial=="":
		var options = v.btn("",1470,16,113,v.show_page.bind("设置"))
		options.tab = true
		options.size.y = 61
		options.selected = v.page=="设置"
		options.accessibility_name = "设置"
		options.tooltip_text = TIPS["设置"]
		v.icon("设置",5,11,39,Style.GOLD,options)
		v.outline(v.txt("设置",52,12,61,22,Style.WHITE,options),4)
	if not primary:
		v.activity = v.dusk("",633,28,334,v.return_to_run)
		v.activity.tooltip_text = "返回当前修行 · Esc"
	elif v.page=="静修":
		v.mail_btn = v.btn("",1224,16,63,v.read_mail)
		v.mail_btn.tab = true
		v.mail_btn.size.y = 60
		v.mail_btn.accessibility_name = "案上来信"
		v.mail_btn.tooltip_text = "案上来信  ·  天南尺牍"
		v.ornament(12,12,38,36,letter,v.mail_btn)
		var hide_hud = v.btn("",1297,16,154,v.enjoy_view)
		hide_hud.tab = true
		hide_hud.size.y = 60
		hide_hud.accessibility_name = "赏景"
		v.outline(v.center("赏景  ·  H",0,12,154,22,Style.WHITE,hide_hud),4)
		hide_hud.tooltip_text = "收起界面，继续修行。点击画面或按 H、Esc 返回"

static func update(v):
	var g = v.g
	var sim = v.sim
	var finished = g.at_limit()
	var need = g.get_cultivation_required()
	v.headers[0].text = g.get_realm_text()+"层"
	v.headers[1].text = "战力  "+v.num(int(g.get_power())).trim_suffix(".00")
	v.headers[2].tooltip_text = "%s灵根  ·  %s\n气血上限 %d    总修为 %s"%[sim.r.root,DataDB.get_entry("talents",g.talent_id).get("name",""),g.hp_max,MathUtils.grouped_total(g.total_cultivation())]
	v.headers[3].text = "晶石  "+v.num(g.crystal).trim_suffix(".00")
	v.headers[3].add_theme_font_size_override("font_size",19 if v.headers[3].text.length()>10 else 23)
	v.status.text = "修为  "+MathUtils.grouped_total(g.total_cultivation())
	var total_size=19 if v.status.text.length()>24 else 20
	if v.status.get_theme_font_size("font_size")!=total_size:
		v.status.add_theme_font_size_override("font_size",total_size)
	v.meter.value = 100.0 if finished else 100.0*g.cultivation/need
	v.meter.pigment = Style.GOLD if g.gate_ready() or finished else Color("3ec7a3")
	if g.gate_ready(): v.headers[2].tooltip_text+="\n九层圆满  ·  待渡劫"
	if v.page not in ["静修","交锋"]:
		var msg = DataDB.get_entry("caves",g.cave_id).name+" · 静修中"
		if sim.current()!="":
			msg = DataDB.get_entry("secret_realms",sim.current()).name+" · 第%d层"%sim.battle().level
		v.activity.text = "返回 "+msg+"  ›"
	if v.badges.has("宝匣"):
		var count = 0
		for n in g.chests.values(): count += n
		var badge = v.badges["宝匣"]
		badge.visible = count>0
		badge.text = str(count) if count<100 else "99+"
