extends "res://ui/outfit_desk.gd"
## The catalogue never equips on selection. Both components are applied in a
## single transaction after the intended destination and consequences are visible.
const FILTERS=["全部","可激活","已激活","未集齐"]
var catalog={}
var cards={}
var filters={}
var slots={}
var targets={}
var plan={}
var selected=""
var rule={}
var wish_button
var pair_button
var pending

func display():
	cards.clear()
	catalog.clear()
	filters.clear()
	slots.clear()
	targets.clear()
	pair_button=null
	wish_button=null
	var owned=Rules.inventory(g)
	var groups={"全部":[],"可激活":[],"已激活":[],"未集齐":[]}
	for id in DataDB.get_all("combos"):
		var entry=Rules.pairing(sim,id,{},owned)
		catalog[id]=entry
		groups["全部"].append(id)
		if entry.active: groups["已激活"].append(id)
		elif entry.ready: groups["可激活"].append(id)
		elif not entry.missing.is_empty(): groups["未集齐"].append(id)
	var tab=state.get("tab","全部")
	if groups[tab].is_empty(): tab="全部"
	state.tab=tab
	for i in FILTERS.size():
		var label=FILTERS[i]
		var b=option(left,label+"  "+str(groups[label].size()),F.TAB,5+i*150,0,142,46,filter_group.bind(label))
		b.disabled=groups[label].is_empty()
		b.mark(label==tab)
		filters[label]=b
	if sim.r.wish in catalog:
		option(left,"追踪中  ›",F.TAB,605,0,127,46,v.open_wish,19)
	else: tag(left,"穿戴生效",602,6,127,19,TEA,HORIZONTAL_ALIGNMENT_RIGHT)
	var keys=groups[tab]
	selected=state.get("id","")
	if selected not in keys:
		selected=keys[0]
		for id in keys:
			if catalog[id].ready or catalog[id].missing.size()==1:
				selected=id
				if catalog[id].ready: break
		if sim.r.wish in keys: selected=sim.r.wish
		state.id=selected
		state.choices={}
	for i in keys.size(): _card(i,keys[i])
	if keys.size()<=8:
		v.ornament(26,367,684,128,func(c): Ink.ridge(c,Rect2(Vector2.ZERO,c.size),.20),left)
		var note={"可激活":"已集齐道具。选中一组，右侧可预览穿戴变化。",
			"已激活":"同时穿戴所需的两件道具，组合效果会持续生效。",
			"未集齐":"可追踪一组道具，开匣获得时会提示进度。"}
		v.center(note.get(tab,""),20,403,700,20,TEA,left)
	rule=DataDB.get_entry("combos",selected)
	plan=Rules.pairing(sim,selected,state.get("choices",{}),owned)
	_detail()

func _card(i,id):
	var entry=catalog[id]
	var data=DataDB.get_entry("combos",id)
	var x=1+(i%2)*371
	var y=53+int(i/2)*77
	var b=option(left,"",F.BOOK,x,y,366,72,select.bind(id))
	cards[id]=b
	b.mark(selected==id)
	b.accessibility_name="组合 · "+data.name
	b.tooltip_text=data.name+"  ·  "+data.desc
	var code="已激活" if entry.active else ("可激活" if entry.ready else ("待解锁" if entry.missing.is_empty() else "%d / 2"%(2-entry.missing.size())))
	var tone=PINE if entry.active else (BRONZE if entry.ready else TEA)
	for k in 2:
		var part=entry.parts[k]
		var kind=DataDB.get_entry("gear",part.id).type
		var picture=v.treasure(kind,7+48*k,9,53,BRONZE,b,part.id)
		if part.uid==-1: picture.modulate.a=.55
		elif part.worn!="":
			v.center("佩",4+48*k,4,19,14,WHITE,b).add_theme_stylebox_override("normal",Style.box(PINE,Style.GOLD,2))
	tag(b,data.name,117,2,153,22,INK)
	tag(b,code,257,5,94,18,tone,HORIZONTAL_ALIGNMENT_RIGHT)
	var hint={"rain":"修炼速度 +25%","shadow":"首回合追击","tide":"第三回合抵挡与反震","mount":"减伤与控制抵抗","burn":"火系增伤与暴击","mist":"晶石获取与蕴养","hunt":"连击与破甲","sea":"真实伤害与水系增伤","shell":"火抗与反击","bamboo":"首次蓄势增伤","moon":"静修与法宝蕴养"}
	var tracking=sim.r.wish==id
	var small=hint.get(id,data.desc)
	tag(b,small,117,34,230 if not tracking else 175,18,PINE if entry.active else TEA)
	if tracking: tag(b,"追踪",296,34,55,17,BRONZE,HORIZONTAL_ALIGNMENT_RIGHT)

func select(id):
	if id==selected: return
	state.id=id
	state.choices={}
	rebuild()
	focus_result(cards[id])

func filter_group(tab):
	if state.tab==tab: return
	state.tab=tab
	rebuild()
	focus_result(filters[tab])

func _detail():
	var line=rule.desc
	if selected=="tide" and (plan.ready or plan.active):
		var power=g.stats_with(plan.eq).hp_max
		line="第三回合最多抵挡 %d，下次命中反震"%sim.tide_charge(power)
	if selected=="moon": line="静修 +20%  ·  静修时法宝蕴养另加 8%"
	banner(rule.name,line,scene_for(rule.needs[1]),108)
	var tracked=sim.r.wish==selected
	wish_button=option(right,"取消追踪" if tracked else "追踪组合",F.HEADER,328,17,142,42,toggle_wish,19)
	wish_button.mark(tracked)
	wish_button.tooltip_text=v.wish_tip(selected)
	for i in plan.parts.size(): _part(i,plan.parts[i])
	v.ribbon(23,305,448,right)
	if plan.ready:
		metrics(316,plan)
		consequences(399,plan,"已激活的组合不变",true)
		pair_button=v.gilt("一键配齐",211,479,262,apply_pair,right)
		v.dusk("搭配预设",21,479,181,go.bind("搭配"),right)
	elif plan.active:
		metrics(316,plan,true)
		tag(right,"已激活   ·   同时穿戴这两件道具时生效",25,415,440,20,JADE)
		v.dusk("角色换装",21,479,195,v.toggle_hero,right)
		v.gilt("搭配预设",225,479,248,go.bind("搭配"),right)
	else:
		var complete=plan.missing.is_empty()
		var text="已集齐  ·  等待位置开放" if complete else "已收集  %d / 2"%(2-plan.missing.size())
		v.txt(text,24,317,440,23,GOLD,right)
		var detail=""
		var caption="角色换装"
		var action=v.toggle_hero
		if complete:
			var key=plan.locked[0]
			caption="查看锁定位"
			action=v.inspect_slot.bind(key)
			detail=g.SLOT_NAMES[key]+"将在"+g.slot_requirement_text(key)+"境开放。"
		else:
			var missing=plan.missing[0]
			var d=DataDB.get_entry("gear",missing)
			detail="寻觅"+d.name+"    "+sim.Wish.source(missing)
			caption="查看来源"
			action=v.preview.bind(d.source,missing)
			var info=sim.Wish.info(sim,selected)
			if info.count>0:
				detail+="\n有 %d 只相关宝匣可开启。"%info.count
				action=v.wish_chests.bind(selected)
				caption="前往宝匣"
			elif d.has("school"): detail+="\n加入相应宗门后可在内门兑换。"
			elif "_trial_" in missing: detail+="\n需要手动挑战，胜利可得两只秘藏。"
			else: detail+="\n在该秘境挂机即可积攒宝匣。"
		Art.wrap(v,right,detail,25,370,444,93,20,PALE)
		v.dusk("角色换装",21,479,194,v.toggle_hero,right)
		v.gilt(caption,224,479,249,action,right)

func _part(i,part):
	var y=122+i*89
	var d=DataDB.get_entry("gear",part.id)
	relic(right,part.id,18,y,84)
	tag(right,d.name,113,y+4,164,23,WHITE)
	var text=sim.Wish.source(part.id)
	var on=part.worn!=""
	if on: text="已穿戴  ·  "+g.SLOT_NAMES[part.worn]
	elif part.uid!=-1:
		if part.slot=="":
			text=g.slot_requirement_text(part.first)+"境开放"
		elif not plan.ready: text="已收入行囊"
		else:
			var old=plan.eq.get(part.slot)
			var current=g.equipped_gear.get(part.slot)
			if old!=current: text=("替换 "+item_name(current)) if current!=null else "装入空位"
	tag(right,text,113,y+43,232,18,JADE if on else PALE)
	if not on and part.uid!=-1 and not part.options.is_empty() and plan.ready:
		var n=part.options.size()
		if n==1:
			tag(right,g.SLOT_NAMES[part.slot],326,y+20,137,20,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
			return
		var w=57 if n==3 else 76
		for j in n:
			var key=part.options[j]
			var caption=["一","二","三"][j] if n==3 else g.SLOT_NAMES[key]
			var b=option(right,caption,F.HEADER,471-(w+4)*(n-j),y+15,w,47,choose_slot.bind(part.id,key),19)
			b.mark(key==part.slot)
			b.tooltip_text=g.SLOT_NAMES[key]+"  ·  "+item_name(g.equipped_gear.get(key))
			b.accessibility_name="装入"+g.SLOT_NAMES[key]
			slots[key]=b
	else:
		var owned=part.uid!=-1
		var b=option(right,"查看" if owned else "来源",F.HEADER,358,y+18,110,45,show_item.bind(part),19)
		targets[part.id]=b
		b.tooltip_text=("查看 "+d.name) if owned else sim.Wish.source(part.id)

func show_item(part):
	if part.uid==-1:
		v.preview(DataDB.get_entry("gear",part.id).source,part.id)
		return
	v.inspect_slot(part.worn if part.worn!="" else part.first,part.uid)

func choose_slot(id,key):
	if not state.has("choices"): state.choices={}
	state.choices[id]=key
	rebuild()
	focus_result(slots.get(key))

func toggle_wish():
	if v.set_wish(selected): rebuild()

func apply_pair():
	if not is_inside_tree() or not plan.ready or sim.r.trial!="": return
	var expected=Rules.pairing(sim,selected,state.get("choices",{}))
	if last!=signature() or expected!=plan:
		rebuild()
		v.tell("穿戴或境界有变，请再次核对")
		return
	var delta=v.compare_loadout(plan.eq)
	if "失去" in delta.combos or plan.temper!=sim.forge.state.active:
		var text=delta.combos
		if plan.temper!=sim.forge.state.active: text+="    停用器性 "+sim.Temper.title(sim.forge.state.active)
		if "tide" in sim.combos and "tide" not in g.active_combos(plan.eq): text+="。已蓄回澜反震将一并解除"
		pending=warn("更换为"+rule.name,text+"。原有道具会保留在行囊。","确认配齐",commit_pair.bind(expected))
	else: commit_pair(expected)

func commit_pair(expected):
	if not is_inside_tree() or sim.r.trial!="": return
	var live=Rules.pairing(sim,selected,state.get("choices",{}))
	if not live.ready or expected!=live:
		rebuild()
		v.tell("搭配已变化，请重新预览")
		return
	var delta=v.compare_loadout(live.eq)
	if not Rules.apply(sim,live):
		v.tell("未能保存，穿戴已还原")
		return
	AudioManager.play_sfx("equip")
	state.tab="全部"
	state.choices={}
	rebuild()
	v.tell("已激活「"+rule.name+"」    战力 %+.1f    静修 %+.1f%%"%[delta.power,delta.speed])
