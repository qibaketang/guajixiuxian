extends "res://ui/outfit_desk.gd"
const Notes=preload("res://ui/attribute_notes.gd")
const CORE=["战力","攻击","防御","气血"]
const GROUPS=["战斗细项","五行攻守","挂机收益"]
const BATTLE=["速度","命中","暴击率","暴击伤害","连击","反击","破甲","伤害减免","吸血","闪避","控制命中","控制抵抗","真实伤害"]
const EARN=["静修每分","修为获取","胜局每分","败局每分","晶石获取","宝箱掉率","蕴养速度"]
const ELEMENTS=["金","木","水","火","土"]
const TONES=[Color("92622e"),Color("25705a"),Color("1f607d"),Color("994337"),Color("805636")]
var keys={}
var groups={}
var selected=""
var group=0
var detail_rows=[]
var candidates=[]
var item_hint

func display():
	keys.clear()
	groups.clear()
	group=state.get("group",0)
	selected=state.get("selected","战力")
	for i in 4:
		var k=CORE[i]
		var b=option(left,"",F.THING,3+i*185,3,178,91,inspect.bind(k))
		b.mark(selected==k)
		b.accessibility_name=k+"详情"
		keys[k]=b
		v.center(k,4,7,170,20,TEA,b)
		v.center(number(Notes.amount(sim,k)),1,38,176,28,BRONZE if k=="战力" else PINE,b)
	for i in 3:
		var b=option(left,GROUPS[i],F.TAB,4+i*246,105,238,46,filter_group.bind(i),21)
		b.mark(group==i)
		groups[i]=b
	match group:
		0: _combat()
		1: _elements()
		2: _earnings()
	v.ribbon(7,469,725,left)
	var names=v.pair_names(g.equipped_gear)
	var text="组合   "+("、".join(names) if not names.is_empty() else "暂无激活")
	var label=tag(left,text,11,483,479,19,PINE)
	label.mouse_filter=MOUSE_FILTER_PASS
	label.tooltip_text=text
	option(left,"组合图鉴",F.TAB,525,477,208,44,go.bind("组合"),19)
	_explain()

func _combat():
	for i in BATTLE.size():
		var k=BATTLE[i]
		var x=4+int(i%2)*370
		var y=161+int(i/2)*43
		_row(k,x,y,362,41,20)
	v.block(369,167,1,286,Style.RULE,left)
	tag(left,"点击属性查看来源与上限",388,421,332,18,TEA,HORIZONTAL_ALIGNMENT_RIGHT)

func _elements():
	for i in ELEMENTS.size():
		var e=ELEMENTS[i]
		var y=162+i*60
		var own=e==sim.r.root
		_row(e+"系增伤",4,y,320,54,21)
		_row(e+"抗",411,y,322,54,21)
		var badge=v.ornament(343,y,54,54,_element.bind(TONES[i],own),left)
		v.center(e,0,7,54,24,WHITE if own else TONES[i],badge)

static func _element(c,tint,own):
	var p=c.size*.5
	c.draw_circle(p,21,tint if own else Color(tint,.12),true,-1,true)
	c.draw_circle(p,24,Color(tint,.8),false,1.2,true)
	for j in 2:
		var dir=1 if j==0 else -1
		c.draw_line(p+Vector2(24*dir,0),p+Vector2(40*dir,0),Color(tint,.4),1.3,true)
		Ink.finial(c,p+Vector2(27*dir,0),tint,.56)

func _earnings():
	var start=160
	for i in EARN.size():
		_row(EARN[i],3+(i%2)*370,start+int(i/2)*60,361,55,21)
	v.block(369,168,1,222,Style.RULE,left)
	var on="当前打坐" if sim.current()=="" else "当前秘境挂机"
	tag(left,on,393,353,321,20,PINE,HORIZONTAL_ALIGNMENT_RIGHT)
	var hint="按当前数值折算一分钟。秘境胜负分别结算，限次挑战另算。"
	if g.at_limit(): hint="已达最高境界，当前不再积累修为。修炼数值仅供比较。"
	tag(left,hint,14,417,706,19,TEA)

func _row(k,x,y,w,h,sz):
	var b=option(left,"",F.TAB,x,y,w,h,inspect.bind(k))
	b.mark(selected==k)
	b.accessibility_name=k+"详情"
	keys[k]=b
	var label=Notes.LABELS.get(k,k)
	var n=Notes.amount(sim,k)
	var text=v.num(n) if k.ends_with("每分") else number(n)+Notes.suffix(k)
	var top=(h-sz-9)*.5
	tag(b,label,16,top,160,sz,INK)
	tag(b,text,154,top-1,w-170,sz+1,PINE if n!=0 else TEA,HORIZONTAL_ALIGNMENT_RIGHT)
	if not b.selected: v.block(10,h-1,w-20,1,Color("5e897727"),b)
	b.tooltip_text=Notes.explanation(k)

func inspect(k):
	if selected==k: return
	state.selected=k
	rebuild()
	focus_result(keys[k])

func filter_group(i):
	if i==group: return
	state.group=i
	state.selected=[BATTLE[0],sim.r.root+"系增伤",EARN[0]][i]
	rebuild()
	focus_result(groups[i])

func _explain():
	var k=selected
	var n=Notes.amount(sim,k)
	var value=v.num(n) if k.ends_with("每分") else number(n)+Notes.suffix(k)
	var path=["realm_mountain","realm_abyss","cave_02_bg"][group]
	Art.image(v,right,texture("res://assets/art/scenes/"+path+"_v03.png"),6,7,482,119)
	v.ornament(6,7,482,119,veil,right)
	v.ornament(369,14,103,103,Ink.portrait,right)
	var label=Notes.LABELS.get(k,k)+"   "+value
	v.outline(tag(right,label,25,22,338,30 if label.length()<13 else 25,GOLD),3)
	tag(right,Notes.effective(sim,k),26,76,344,18,WHITE)
	Art.wrap(v,right,Notes.explanation(k),25,142,443,103,21,WHITE)
	v.ribbon(24,248,446,right)
	tag(right,"数值来源",25,259,240,22,GOLD)
	detail_rows=Notes.rows(sim,k)
	if detail_rows.size()>4: tag(right,"共 %d 项    滚动查看"%detail_rows.size(),219,262,244,17,PALE,HORIZONTAL_ALIGNMENT_RIGHT)
	if detail_rows.is_empty():
		tag(right,"当前没有这项常驻加成",26,325,428,21,PALE)
		tag(right,"可以从道具或组合中寻找加成",26,375,438,18,JADE)
	else:
		var page=scroll_panel(right,22,302,452,162,detail_rows.size()*40,true)
		for i in detail_rows.size():
			var row=detail_rows[i]
			var y=40*i
			if i%2==0: v.block(0,y,432,39,Color("aadbd414"),page)
			if row[3]!="":
				var d=DataDB.get_entry("gear",row[3])
				v.treasure(d.type,5,y+1,37,GOLD,page,row[3])
			tag(page,row[0],49 if row[3]!="" else 10,y+4,238,19,PALE)
			var result=number(row[1])+row[2] if row[1]<10000 else v.num(row[1])+row[2]
			if row[2]=="×": result="× %.3f"%row[1]
			tag(page,result,240,y+4,183,20,JADE,HORIZONTAL_ALIGNMENT_RIGHT)
	_links(k)

func _links(k):
	candidates.clear()
	item_hint=null
	var own=Rules.inventory(g)
	var first=""
	for id in DataDB.get_all("gear"):
		var d=DataDB.get_entry("gear",id)
		if not _has_stat(d,k) or not sim.Wish.valid(id): continue
		if id in own: candidates.append(id)
		elif first=="": first=id
	v.dusk("搭配预设",22,479,193,go.bind("搭配"),right)
	if not candidates.is_empty():
		item_hint=v.gilt("相关道具  ·  %d"%candidates.size(),224,479,247,related.bind(k),right)
		item_hint.tooltip_text="在行囊中查找带有该项加成的道具"
	elif first!="":
		var d=DataDB.get_entry("gear",first)
		item_hint=v.gilt("寻访"+d.name,224,479,247,v.preview.bind(d.source,first),right)
		item_hint.tooltip_text=sim.Wish.source(first)
	else: item_hint=v.gilt("角色换装",224,479,247,v.toggle_hero,right)

func _has_stat(d,k):
	if k in Notes.MAIN: return d.get(Notes.MAIN[k],0)>0 or (k=="攻击" and d.get("atk_pct",0)>0)
	if k in Notes.RATES: return d.get("cult_pct",0)>0
	return k in d.get("mods",{})

func related(k):
	v.bag_filter="全部"
	v.slot_focus=""
	v.shelf_state["行囊"]={"query":"修炼" if k in Notes.RATES else k,"sort":1,"own":false}
	v.browsed["行囊"]=Rules.inventory(g)[candidates[0]]
	v.show_page("行囊",true)
