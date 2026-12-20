extends "res://ui/outfit_desk.gd"
## Saved sets store identities. The preview always uses each item's latest growth.
const ART=["cave_02_bg","realm_forest","realm_mountain"]
var cards={}
var seats={}
var selected=""
var plan
var changes=[]
var accept_button
var save_button
var rows={}
var diff_panel
var pending

func display():
	cards.clear()
	seats.clear()
	rows.clear()
	accept_button=null
	if not state.has("title"): state.title="静修"
	selected=state.title
	for i in Rules.NAMES.size(): _card(i)
	plan=Rules.read_preset(sim,selected)
	changes=Rules.differences(sim,plan)
	var marked=plan.saved and plan.error==""
	var title=selected+"搭配" if marked else "当前穿戴"
	v.txt(title,10,124,167,25,INK,left)
	var filled=plan.eq.size()
	var text="%d 件    ·    "%filled
	if not marked: text+="尚未保存" if not plan.saved else "预设失效"
	elif changes.is_empty(): text+="与当前相同"
	else: text+="金边为变更位置"
	tag(left,text,168,129,346,20,TEA)
	option(left,"调整穿戴  ›",F.TAB,585,119,149,46,v.toggle_hero)
	v.ribbon(8,172,724,left)
	for i in SEATS.size(): _seat(i)
	for i in 3:
		var key=["seal","method","temper"][i]
		var x=10+i*244
		var change=key in changes
		v.txt(title_for(key),x,415,66,20,TEA,left)
		tag(left,describe(plan,key),x+62,410,175,23,BRONZE if change else PINE)
		if i>0: v.block(x-13,413,1,35,Style.RULE,left)
	var caption="切换搭配不会中断挂机，也不会消耗挑战次数。"
	if not plan.kept.is_empty(): caption="旧预设未记录或已不可用，沿用当前"+"、".join(plan.kept)+"。"
	elif marked and changes.is_empty(): caption="此套与当前穿戴相同。道具升星和蕴养后，预设会同步使用最新数值。"
	footer_hint(caption)
	if marked: _comparison()
	else: _empty()

func _card(i):
	var title=Rules.NAMES[i]
	var p=Rules.read_preset(sim,title)
	var is_saved=p.saved and p.error==""
	var diff=Rules.differences(sim,p)
	var b=option(left,"",F.SEAT,3+i*247,2,240,110,select.bind(title))
	cards[title]=b
	b.accessibility_name=title+"预设"
	b.mark(title==selected)
	var bg=Art.image(v,b,texture("res://assets/art/scenes/"+ART[i]+"_v03.png"),7,7,226,96)
	bg.modulate.a=.97 if b.selected else .66
	v.ornament(7,7,226,96,func(c):
		Ink.gradient(c,Rect2(Vector2.ZERO,c.size),Color("02253227"),Color("03232ff6"))
		Ink.gradient(c,Rect2(Vector2.ZERO,c.size),Color("0127378f"),Color("02253200"),true),b)
	v.outline(v.txt(title,21,14,96,30,GOLD if b.selected else WHITE,b),3)
	var count=("已保存  ·  %d 件"%p.eq.size()) if is_saved else "未保存"
	if is_saved and diff.is_empty(): count="当前穿戴"
	if p.error!="": count="需要更新"
	var active=is_saved and diff.is_empty()
	v.txt(count,22,63,197,20,JADE if active else WHITE,b)
	b.tooltip_text=title+"预设  ·  "+count
	if active:
		v.ornament(195,13,32,32,func(c):
			c.draw_circle(Vector2(16,16),13,Style.PINE,true,-1,true)
			c.draw_circle(Vector2(16,16),13,GOLD,false,1.6,true)
			c.draw_polyline([Vector2(9,15),Vector2(14,20),Vector2(23,11)],GOLD,2.5,true),b)

func _seat(i):
	var key=SEATS[i]
	var uid=plan.eq.get(key,-1)
	var item=g.find_gear(uid)
	var x=3+(i%7)*105
	var y=183+int(i/7)*110
	var b=option(left,"",F.THING,x,y,101,104,inspect.bind(key))
	seats[key]=b
	b.mark(key in changes)
	b.missing=item.is_empty()
	b.accessibility_name=title_for(key)+" · "+item_name(uid)
	b.tooltip_text=b.accessibility_name
	if key in changes: b.tooltip_text+="    当前为"+item_name(g.equipped_gear.get(key))
	var kind=g.slot_base(key)
	if not g.slot_unlocked(key):
		v.icon("lock",26,10,48,TEA,b).modulate.a=.6
		b.tooltip_text=g.slot_requirement_text(key)+"境开放"
	else:
		var pic=v.treasure(kind,19,3,64,PINE,b,item.get("template",""))
		if item.is_empty(): pic.modulate.a=.49
		else:
			b.accent=Style.GRADES[ItemQuality.tier_of(item.quality)]
			b.tooltip_text+="    "+ItemQuality.name_of(item.quality)
	var s=item_name(uid) if not item.is_empty() else title_for(key)
	v.center(s,1,66,99,18 if s.length()<=5 else 16,b.accent if not item.is_empty() else TEA,b)
	if key in changes:
		v.center("换" if uid!=-1 else "卸",6,5,23,15,WHITE,b).add_theme_stylebox_override("normal",Style.box(BRONZE,Style.GOLD,2))

func _comparison():
	var now=Rules.current(sim)
	var same=changes.is_empty()
	var info="与当前穿戴相同" if same else "切换后共改变 %d 处"%changes.size()
	banner(selected+"预设",info,"res://assets/art/scenes/"+ART[Rules.NAMES.find(selected)]+"_v03.png")
	metrics(121,plan)
	if same:
		v.txt("生效组合",23,223,444,24,GOLD,right)
		var live=v.pair_names(plan.eq)
		Art.wrap(v,right,"、".join(live) if live else "暂未激活组合",25,268,445,102,21,WHITE)
		v.dusk("查看组合",26,394,441,go.bind("组合"),right)
	else:
		v.txt("位置",25,206,90,18,GOLD,right)
		v.txt("当前",130,206,134,18,PALE,right)
		v.txt("切换后",308,206,130,18,JADE,right)
		diff_panel=scroll_panel(right,20,244,456,148,changes.size()*37)
		for i in changes.size():
			var key=changes[i]
			var y=i*37
			var row=v.put(Control.new(),0,y,436,36,diff_panel)
			row.mouse_filter=MOUSE_FILTER_IGNORE
			rows[key]=row
			if i%2==0: v.block(0,0,436,36,Color("addccb0e"),row)
			tag(row,title_for(key),5,1,89,19,PALE)
			tag(row,describe(now,key),109,1,135,19,WHITE)
			tag(row,"›",256,-4,25,24,GOLD)
			tag(row,describe(plan,key),287,1,147,19,JADE if key in plan.eq or key not in SEATS else PEACH)
		consequences(393,plan)
	v.ribbon(26,464,442,right)
	save_button=v.dusk("更新预设",21,479,193,save_current,right)
	save_button.disabled=same and plan.kept.is_empty()
	save_button.tooltip_text="将当前穿戴保存到这套预设"
	accept_button=v.gilt("切换为"+selected,223,479,250,apply_current,right)
	accept_button.disabled=same
	if same: accept_button.text="当前穿戴"

func _empty():
	banner(selected+"预设","保存前预览  ·  当前穿戴","res://assets/art/scenes/"+ART[Rules.NAMES.find(selected)]+"_v03.png")
	metrics(121,{},true)
	v.txt("保存这套搭配",25,225,435,26,GOLD,right)
	var line="记录当前装备、施法顺序、道印、宗门传承和法宝器性。可随时切换。"
	if plan.error!="": line=plan.error+"。原有穿戴未变动。"
	Art.wrap(v,right,line,27,277,438,117,22,PALE)
	tag(right,"升星或蕴养后，搭配会同步使用最新数值",26,405,444,19,JADE)
	v.ribbon(26,464,442,right)
	save_button=v.gilt("保存为"+selected+"预设",21,479,452,save_current,right)

func inspect(key):
	if rows.has(key):
		diff_panel.get_parent().ensure_control_visible(rows[key])
		v.tell(title_for(key)+"   "+item_name(g.equipped_gear.get(key))+"   ›   "+item_name(plan.eq.get(key)))
	else:
		v.inspect_slot(key)

func select(title):
	if title==selected: return
	state.title=title
	rebuild()
	focus_result(cards[title])

func save_current():
	if not is_inside_tree() or sim.r.trial!="": return
	if not plan.saved:
		v.build(selected,true)
		return
	var line="以当前穿戴的 %d 件道具、道印、传承和器性替换「%s」预设。原来记录的搭配将被覆盖。"%[g.equipped_gear.size(),selected]
	pending=warn("更新"+selected+"预设",line,"确认覆盖",v.build.bind(selected,true))

func apply_current():
	if not is_inside_tree() or sim.r.trial!="": return
	if last!=signature() or plan!=Rules.read_preset(sim,selected):
		rebuild()
		v.tell("穿戴或境界有变，请再次核对")
		return
	if plan.eq.is_empty() and not g.equipped_gear.is_empty():
		pending=warn("切换为空装","这一套没有穿戴任何道具。当前装备将全部卸入行囊，已有星级与蕴养进度会保留。","确认切换",v.build.bind(selected,false))
	else: v.build(selected,false)
