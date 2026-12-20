extends Control
## 物品的来历、属性和成长。穿戴操作统一交由角色窗处理。
const Ink=preload("res://ui/inkwork.gd")
const Style=preload("res://ui/ink_theme.gd")
const Art=preload("res://ui/world_art.gd")
const Gold=Style.GOLD
const Ivory=Style.WHITE
const Pale=Style.MIST
const Jade=Style.JADE
var shelf
var v
var item
var data
var worn=""
var target=""
var source
var base
var mods
var progress
var meter
var heading
var effect
var last=[]
var action_star
var try_button

func _frame(owner):
	shelf=owner
	v=shelf.v
	mouse_filter=MOUSE_FILTER_IGNORE
	var backing=v.glaze(0,0,494,551,false,self)
	backing.scenery=false

func empty(owner):
	_frame(owner)
	Art.image(v,self,load("res://assets/art/scenes/gate_v03.png"),6,7,482,345)
	v.ornament(6,7,482,345,func(c): Ink.gradient(c,Rect2(Vector2.ZERO,c.size),Color("072a3140"),Color("082c33")),self)
	v.ornament(167,66,160,160,_halo,self)
	v.icon(v.page,187,86,120,Gold,self)
	v.center("随身物品",12,265,470,31,Gold,self)
	v.center("选择左侧物品，查看属性、来源与成长",15,330,464,20,Pale,self)

func setup(owner,uid):
	_frame(owner)
	item=v.g.find_gear(uid)
	data=DataDB.get_entry("gear",item.template)
	worn=v.equipped_slot(uid)
	source=DataDB.get_entry("secret_realms",data.get("source",""))
	_head()
	base=_line(23,162,448,23,Ivory)
	mods=_line(23,199,448,19,Pale)
	progress=_line(23,238,448,19,Jade)
	meter=v.put(preload("res://ui/spirit_meter.gd").new(),23,275,448,12,self)
	meter.pigment=Color("52d4b8")
	v.ribbon(21,305,452,self)
	heading=_line(23,319,448,21,Gold)
	target=v.gear_destination(uid)
	if worn!="":
		heading.text="已穿戴    ·    "+v.g.SLOT_NAMES[worn]
	elif target!="":
		heading.text="未穿戴    ·    "+shelf.TITLES[data.type]
	else:
		heading.text="旧藏    ·    暂无穿戴位"
		for key in v.g.SLOT_KEYS:
			if v.g.slot_base(key)==data.type:
				heading.text=v.g.SLOT_NAMES[key]+"    ·    "+v.g.slot_requirement_text(key)+"境开放"
				break
	effect=_line(23,365,448,19,Pale)
	effect.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	effect.size.y=100
	effect.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	_buttons()
	refresh()

func pill(owner):
	_frame(owner)
	var d=DataDB.get_entry("items",shelf.MEDICINE)
	var count=int(v.g.item_counts.get(shelf.MEDICINE,0))
	_banner("res://assets/art/scenes/gate_v03.png")
	v.treasure(shelf.MEDICINE,35,21,118,Gold,self)
	v.outline(v.txt(d.name,184,17,291,32,Gold,self),3)
	v.txt("丹药    ·    持有 %d 枚"%count,185,65,300,20,Ivory,self)
	v.txt("坊市购买    ·    宗门兑换",185,104,299,18,Pale,self)
	v.txt("恢复气血上限的 %d%%"%roundi(100*d.heal_ratio),23,182,448,24,Ivory,self)
	v.txt("限次挑战中，气血低于四成时自动服用。",23,231,448,20,Pale,self)
	v.ribbon(21,305,452,self)
	v.txt("使用说明",23,326,448,21,Gold,self)
	Art.wrap(v,self,"每次消耗一枚。洞府打坐和普通秘境挂机均不消耗回气丹。",23,376,448,88,20,Pale)

func _context():
	var lines=[]
	for key in DataDB.get_all("combos"):
		var pair=DataDB.get_entry("combos",key)
		if item.template not in pair.needs: continue
		var partner=pair.needs[1] if pair.needs[0]==item.template else pair.needs[0]
		var label=DataDB.get_entry("gear",partner).name
		var state="已激活" if key in v.sim.combos else "配"+label
		lines.append(pair.name+"  ·  "+state+"    "+pair.desc)
	if data.type=="artifact" and v.sim.Temper.EFFECTS.has(item.template):
		var power=v.sim.Temper.EFFECTS[item.template]
		var mark="已启用" if v.sim.forge.state.active==item.template else "器性"
		lines.append(mark+"  ·  "+power[0]+"    "+power[1])
	if lines.is_empty():
		if data.type=="artifact": lines.append("暂无器性。佩戴后持续蕴养，最高 50 级。")
		elif data.has("school"): lines.append("离开宗门后仍保留已兑换的典籍。")
		elif data.type in shelf.LEARNED: lines.append("再次获得同名典籍时，自动积累修炼进度。")
		elif target=="": lines.append("此物留作收藏。")
		elif int(item.refine)<5: lines.append("集齐同名副本后可以升星，已穿戴的物品会同步提升。")
		else: lines.append("星级已满，再次获得更高品质的同名道具时会保留已有星级。")
	effect.text="\n".join(lines)
	effect.tooltip_text=effect.text
	if effect.text.length()>43: effect.add_theme_font_size_override("font_size",17)

func _line(x,y,w,sz,tint):
	var l=shelf.fit("",x,y,w,sz,tint,self)
	l.mouse_filter=MOUSE_FILTER_PASS
	return l

func _banner(path):
	var bg=shelf.backdrop(path)
	Art.image(v,self,bg,6,7,482,146)
	v.ornament(6,7,482,146,_veil,self)
	v.ornament(14,0,160,160,_halo,self)

func _head():
	_banner(source.get("background","res://assets/art/scenes/gate_v03.png"))
	v.treasure(data.type,35,21,118,Gold,self,item.template)
	var rank="%d 级"%(item.refine+1) if data.type in shelf.LEARNED else "%d 星"%item.refine
	var nameplate=v.txt(data.name,184,17,291,32,Gold,self)
	v.outline(nameplate,3)
	v.txt(shelf.TITLES[data.type]+"    "+ItemQuality.name_of(item.quality)+"    "+rank,185,65,300,20,Ivory,self)
	var loc=source.get("name","修士旧藏")
	if not source.is_empty(): loc+=" · 挑战秘藏" if "_trial_" in item.template else " · 普通匣"
	if data.has("school"): loc=v.sim.Lineage.NAMES[int(data.school)]+" · 内门兑换"
	v.txt(loc,185,104,299,18,Pale,self)

static func _veil(c):
	var bounds=Rect2(Vector2.ZERO,c.size)
	Ink.gradient(c,Rect2(0,0,239,146),Color("05263222"),Color("052734c4"),true)
	c.draw_rect(Rect2(239,0,c.size.x-239,146),Color("052734c4"))
	Ink.gradient(c,bounds,Color("08263100"),Color("0328329a"))
	c.draw_line(Vector2(0,146),Vector2(c.size.x,146),Color("cfb882"),1.3,true)

static func _halo(c):
	var p=c.size*.5
	c.draw_circle(p,68,Color("04282bd4"),true,-1,true)
	c.draw_circle(p,64,Color("f6f5dc"),true,-1,true)
	for i in 8: c.draw_circle(p,62-i*6,Color("a1c4a719"),true,-1,true)
	c.draw_circle(p,69,Color("d8bc79"),false,1.8,true)
	c.draw_circle(p,60,Color("9f795248"),false,1.1,true)
	for i in 4: Ink.finial(c,p+Vector2.from_angle(i*PI*.5)*69,Gold,.84)

func _buttons():
	var known=data.has("school") or not source.is_empty()
	var learned=data.type in shelf.LEARNED
	var x=21
	if known:
		var src=v.dusk("来源",x,479,121,v.preview.bind(data.source,item.template),self)
		src.tooltip_text="查看掉落与地图位置" if not data.has("school") else "前往宗门兑换"
		x+=131
	if not learned and data.type!="formation":
		var cost=1<<int(item.refine)
		var full=item.refine>=5
		var ready=not full and item.get("copies",0)>=cost
		var w=135 if known else 210
		action_star=v.gilt("升星",x,479,w,v.star.bind(item.uid),self) if ready else v.dusk("已满星" if full else "升星",x,479,w,v.star.bind(item.uid),self)
		action_star.disabled=not ready
		action_star.tooltip_text="已达五星" if full else "升星需要 %d 件同名副本，现有 %d 件"%[cost,item.get("copies",0)]
		x+=w+10
	if target!="":
		var job=v.inspect_slot.bind(target,item.uid)
		if worn!="" or (action_star!=null and not action_star.disabled):
			try_button=v.dusk("去换装" if worn!="" else "去试穿",x,479,473-x,job,self)
		else:
			try_button=v.gilt("去试穿",x,479,473-x,job,self)
		try_button.tooltip_text="在角色窗调整"+v.g.SLOT_NAMES[target] if worn!="" else "在角色窗预览属性变化，确认后穿戴"

func refresh():
	if item==null: return
	var g=v.g
	var level=g.nurture_level(item)
	var rank=int(item.refine)
	var copies=int(item.get("copies",0))
	if data.type=="formation":
		progress.text="旧藏阵法"
		meter.hide()
	elif data.type=="artifact":
		var n=int(fmod(item.get("nurture",0),1800))
		progress.text="蕴养 %d 级    "%level+("圆满" if level>=50 else "%d / 1800"%n)
		if rank<5: progress.text+="     升星材料  %d / %d"%[copies,1<<rank]
		progress.tooltip_text="佩戴后持续蕴养，每 1800 点成长一级，最高 50 级。"
		meter.value=100.0 if level>=50 else n/18.0
	elif data.type in shelf.LEARNED:
		progress.text="修炼圆满" if rank>=9 else "自动修炼     同名副本  %d / %d"%[copies,rank+1]
		meter.value=100.0 if rank>=9 else copies*100.0/(rank+1)
		if data.has("school"):
			progress.text="师门典籍    ·    每卷限兑一次"
			meter.hide()
	else:
		progress.text="升星圆满" if rank>=5 else "升星材料     同名副本  %d / %d"%[copies,1<<rank]
		meter.value=100.0 if rank>=5 else copies*100.0/(1<<rank)
	var signature=[g.get_step(),g.get_power(),g.hp_max,level,v.sim.forge.state.active,v.sim.combos.duplicate()]
	if signature==last: return
	last=signature
	_attributes()
	_context()

func _attributes():
	var values=[]
	var stats=v.g.gear_stats(item)
	for key in stats:
		if stats[key]<=0: continue
		var pct=key.ends_with("pct")
		values.append(shelf.STATS[key]+" +%.1f"%(stats[key]*(100 if pct else 1))+("%" if pct else ""))
	var extra=[]
	var scale=v.g.modifier_scale(item)
	for key in data.get("mods",{}):
		extra.append(key+" +%.1f"%(data.mods[key]*scale)+("" if key in ["速度","真实伤害"] else "%"))
	base.text="     ".join(values)
	mods.text="    ".join(extra) if not extra.is_empty() else data.get("desc","")
	for l in [base,mods]:
		l.tooltip_text=l.text
		if l.text.length()>24: l.add_theme_font_size_override("font_size",18)
