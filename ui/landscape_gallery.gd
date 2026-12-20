extends Control
## Four retreats or five realms. Looking at a painting never selects an activity.
const Ink=preload("res://ui/inkwork.gd")
const Style=preload("res://ui/ink_theme.gd")
const Spells=preload("res://ui/spirit_art.gd")
const WHITE=Style.WHITE
const GOLD=Style.GOLD
const JADE=Style.JADE
const MIST=Style.MIST
var v
var cave
var places
var active=""
var band
var lead
var hint
var trial

func open(game):
	v=game
	cave=v.page=="洞天"
	places=DataDB.get_all("caves" if cave else "secret_realms")
	custom_minimum_size=Vector2(1200,490)
	mouse_filter=MOUSE_FILTER_IGNORE
	var here=v.g.cave_id if cave else v.sim.current()
	var i=0
	for id in places:
		make_card(id,places[id],i)
		i+=1
	var initial=here if here in places else v.sim.r.last_map
	choose(initial if initial in places else places.keys()[0])

func make_card(id,d,index):
	var step=1200.0/places.size()
	var w=step-14
	var panel=v.glaze(7+step*index,4,w,346,false,self)
	panel.scenery=false
	var pick=v.btn("",4,4,w-8,choose.bind(id),false,panel)
	pick.size.y=269
	pick.tab=true
	pick.accessibility_name="查看"+d.name
	pick.tooltip_text=d.desc
	var paint=v.put(TextureRect.new(),0,0,w-8,211,pick)
	paint.texture=load(d.background)
	paint.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	paint.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	paint.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	paint.mouse_filter=MOUSE_FILTER_IGNORE
	v.ornament(0,0,w-8,211,Ink.gallery_frame,pick)
	var tag=v.txt("",15,12,w-37,19,WHITE,pick)
	v.outline(tag,5)
	if not cave:
		var tones={"木":"176355","金":"885623","土":"70482c","火":"ab3a2b","水":"25577b"}
		var seal=v.put(Panel.new(),11,10,37,43,pick)
		seal.mouse_filter=MOUSE_FILTER_IGNORE
		seal.add_theme_stylebox_override("panel",v.skin(Color(tones[d.element]),GOLD))
		v.center(d.element,11,12,37,24,WHITE,pick)
		tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	v.outline(v.center(d.name,0,126,w-8,32 if cave else 29,WHITE,pick),3)
	var status=v.center("",0,170,w-8,20,GOLD,pick)
	v.outline(status,3)
	var best=v.center("",0,224,w-8,21,JADE,pick)
	var run=v.btn("",12,278,w-24,travel.bind(id),false,panel)
	run.size.y=55
	run.add_theme_font_size_override("font_size",20)
	var highlight=v.ornament(0,0,w,346,func(c):
		var on=active==id
		if not (on or pick.has_focus() or pick.is_hovered()): return
		var edge=Color("ffe4a1") if on else Color("a3ffed")
		Ink.rim(c,Ink.cut(Rect2(1,1,w-2,344),8),edge,2.6)
		if pick.has_focus() or pick.is_hovered():
			c.draw_rect(Rect2(7,7,w-14,205),Color("f9e69324"))
			c.draw_rect(Rect2(8,8,w-16,203),edge,false,2)
		if on:
			Ink.finial(c,Vector2(w*.5,4),GOLD,1.15)
			Ink.lozenge(c,Vector2(w*.5,350),Vector2(10,6),Style.BRONZE)
			Ink.lozenge(c,Vector2(w*.5,350),Vector2(7,4),GOLD)
	,panel)
	for event in [pick.mouse_entered,pick.mouse_exited,pick.focus_entered,pick.focus_exited]:
		event.connect(highlight.queue_redraw)
	v.map_cards[id]={"panel":panel,"tag":tag,"status":status,"best":best,"run":run,"pick":pick,"edge":highlight}

func travel(id):
	if cave: v.move_in(id)
	elif id==v.sim.current(): v.show_page("交锋")
	else: v.enter(id,false)

func choose(id):
	if active==id: return
	if is_instance_valid(band):
		remove_child(band)
		band.queue_free()
	active=id
	for key in v.map_cards:
		var card=v.map_cards[key]
		card.edge.queue_redraw()
		card.panel.light=key==id
		card.panel.queue_redraw()
		card.run.amber=key==id
		card.run.queue_redraw()
		card.erase("trial")
	band=v.put(Control.new(),7,364,1186,125,self)
	band.mouse_filter=MOUSE_FILTER_IGNORE
	var d=places[id]
	if cave:
		v.icon("洞府",10,15,88,Style.PINE,band)
		v.txt(d.name+"    ·    "+d.desc,116,7,977,24,Style.INK,band)
		lead=v.txt("",117,53,846,22,Style.PINE,band)
		hint=v.txt("",117,88,868,19,Style.TEA,band)
		v.btn("松风印",989,35,182,v.inspect_mark.bind("still"),true,band)
	else:
		var figure=v.put(TextureRect.new(),4,1,128,119,band)
		figure.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		figure.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		figure.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		figure.texture=Spells.foe(int(d.tile)+6)
		var boss=DataDB.get_entry("monsters",d.waves[-1])
		v.txt(d.name+"  ·  "+boss.name+"    "+d.boss_skill,146,4,689,24,Style.INK,band)
		v.txt(d.boss_guide,147,48,673,20,Style.TEA,band)
		lead=v.txt("",147,86,694,19,Style.PINE,band)
		v.btn("掉落预览",805,34,171,v.preview.bind(id),false,band)
		trial=v.btn("限次挑战",991,34,182,v.trial_preview.bind(id),true,band)
		v.map_cards[id].trial=trial
	refresh()

func refresh():
	if cave:
		refresh_caves()
		return
	var remaining=3-v.sim.r.spent
	v.challenge_count.text="点击画卷查看首领    ·    今日挑战剩余 %d / 3 次，五地共享"%remaining
	for id in places:
		var card=v.map_cards[id]
		var d=places[id]
		var state=v.sim.r.maps.get(id,{})
		var locked=v.g.realm<d.min_realm
		var here=id==v.sim.current()
		var level=int(state.get("level",1))
		var best=int(state.get("best",0))
		card.tag.text="挂机中" if here else ("待解锁" if locked else "")
		card.status.text=Enums.realm_name(int(d.min_realm))+"境开放"
		card.best.text="最高通关 %d 层"%best if best>0 else ("可预览掉落" if locked else "尚未通关")
		if here and state.get("target",0)>level: card.best.text="回刷中 · 待战 %d 层"%state.target
		card.run.text="境界未达" if locked else (("挂机中" if here else "挂机")+" · 第 %d 层"%level)
		card.run.disabled=locked
		if id==active:
			trial.disabled=locked or remaining<=0
			trial.text="次数已用完" if remaining<=0 else "限次挑战"
			var pool=DataDB.get_entry("chests","trial_"+d.prefix+"0").pool
			var count=0
			for item in v.g.gears:
				if item.template in pool: count+=1
			lead.text="挑战胜利获两只专属秘藏    ·    已收集 %d / %d 件"%[count,pool.size()]

func refresh_caves():
	var g=v.g
	var finished=g.at_limit()
	var gate=g.Storm.status(g)
	var bonus=g.gear_totals().cult_pct
	var rain="rain" in v.sim.combos
	var current_mult=g.cultivation_multiplier(bonus,rain)
	for id in places:
		var card=v.map_cards[id]
		var d=places[id]
		var owned=id in g.owned_caves
		var here=id==g.cave_id
		var ratio=g.cultivation_multiplier(bonus,rain,d.cultivation_mult)/current_mult
		var rate=v.sim.sitting_rate*ratio
		card.tag.text="当前洞府" if here else ("已购入" if owned else "")
		card.status.text="洞府 ×%.1f"%d.cultivation_mult
		card.best.text="渡劫圆满" if finished else "修为 +%s / 分钟"%v.num(rate*60.0)
		if not gate.is_empty() and gate.odds==1000: card.best.text="封存 +%s / 分钟"%v.num(rate*60*gate.factor)
		card.run.text="入住" if owned else "购入   %d 晶石"%d.price
		if here: card.run.text="回府打坐" if v.sim.current()!="" else "正在静修"
		card.run.disabled=(not owned and not here and g.crystal<d.price) or (here and v.sim.current()=="")
		card.run.tooltip_text="购入后立即入住，原秘境进度保留" if not owned else "入住后继续静修"
		if id!=active: continue
		var duration=v.sim.estimated_rest(g.get_cultivation_required()-g.cultivation,ratio)
		lead.text="已达最高境界" if finished else "距本层圆满约 "+v.time_left(duration)
		if not gate.is_empty():
			lead.text="十成把握   ·   额外修为按五成封存" if gate.odds==1000 else "距十成把握约 "+v.time_left(v.sim.estimated_rest(gate.remaining,ratio))
		if not here and not finished: lead.text+="     ·     相比当前洞府 %+.1f%%"%((ratio-1.0)*100.0)
		hint.text="入住后开始静修，既有秘境进度保留。"
		if not owned and not here:
			hint.text="还差 %d 晶石可购入"%(d.price-g.crystal) if d.price>g.crystal else "购入即入住，永久持有。"
		elif here: hint.text="洞府倍率也作用于普通秘境。静修专属加成只在打坐时生效。"
