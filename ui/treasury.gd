extends Control
## Chest inventory and receipts. Only main.open_batch mutates the inventory.
const Style=preload("res://ui/ink_theme.gd")
const Ink=preload("res://ui/inkwork.gd")
const Types=preload("res://ui/reliquary.gd")
const Pulse=preload("res://ui/seal_light.gd")
const GOLD=Style.GOLD
const WHITE=Style.WHITE
const JADE=Style.JADE
const MIST=Style.MIST
const PINE=Style.PINE
const BRONZE=Style.BRONZE
const INK=Style.INK
const TEA=Style.TEA
const CATEGORIES=["全部","普通","秘藏","赠礼与旧藏","追踪相关"]
const Face=preload("res://ui/collection_button.gd")
const SCREEN=Vector2(169,211)
const BOX_TYPES=["全部","初获","提升","可升星","组合"]
var goal={}
var category_buttons=[]
var result_filters={}
var result_groups={}
var result_board
var footer
var close_button
var discoveries=[]
var pair_map={}
var amount_labels={}
var group_action
var promote_action
var v
var stage
var details
var buttons={}
var focus_key
var grid
var beam
var prize
var cover
var replay=false
var sequence
var mode=0
var header
var open_all
var counts={}
var records=[]
var stamped=false
var step=-1
var shown_loadout={}

func open(game):
	v=game
	mouse_filter=MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	goal=v.sim.Wish.info(v.sim)
	var inventory_page=v.page=="宝匣"
	v.glaze(148,126,1304,642,true,self).scenery=false
	v.glaze(162,203,488,551,false,self).scenery=false
	v.paper(661,203,777,551,false,self).scenery=false
	v.icon("宝匣",174,141,48,GOLD,self)
	v.txt(v.page,233,138,201,35,WHITE,self)
	var back=v.back_page()
	close_button=option("×",1378,141,50,47,v.show_page.bind(back),true,32)
	close_button.accessibility_name="关闭"+v.page
	close_button.tooltip_text="返回"+("战斗" if v.sim.current()!="" and back=="静修" else back)+"  Esc"
	stage=v.put(Control.new(),SCREEN.x,SCREEN.y,474,474,self)
	stage.mouse_filter=MOUSE_FILTER_STOP
	stage.gui_input.connect(stage_input)
	var img=v.put(TextureRect.new(),0,0,474,474,stage)
	img.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	img.mouse_filter=MOUSE_FILTER_IGNORE
	img.texture=preload("res://assets/art/ui/treasury_v06.png")
	img.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	v.ornament(0,0,474,474,Ink.gallery_frame,stage)
	if inventory_page:
		mode=v.box_tab
		if mode==4 and goal.is_empty():
			mode=0
			v.box_tab=0
		inventory()
	else:
		replay=not v.fresh_open
		v.fresh_open=false
		receipt()

func option(text,x,y,w,h,action,dark=false,sz=20,parent=null):
	var b=v.put(Face.new(),x,y,w,h,self if parent==null else parent)
	b.setup(text,Face.Face.HEADER if dark else Face.Face.TAB,action)
	b.add_theme_font_size_override("font_size",sz)
	return b

func stage_input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		finish()

func scroll_at(y,h,columns,parent=null):
	v.scroll=v.put(ScrollContainer.new(),678,y,746,h,self if parent==null else parent)
	v.scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	v.scroll.follow_focus=true
	grid=GridContainer.new()
	grid.columns=columns
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	v.scroll.add_child(grid)

func category(id):
	var d=DataDB.get_entry("chests",id)
	if id=="starter" or not d.has("source"): return 3
	return 2 if d.get("trial",false) else 1

func belongs(id):
	if mode==4: return not goal.is_empty() and id in goal.chests
	return mode==0 or category(id)==mode

func filter_by(index):
	if mode==index: return
	v.box_tab=index
	v.show_page("宝匣",true)

func batch():
	if not is_inside_tree() or stamped: return
	stamped=true
	v.open_batch(counts.duplicate())

func split(id,all):
	if not is_inside_tree() or stamped or not counts.has(id): return
	stamped=true
	v.unpack(id,counts[id] if all else 1)

func _collect_counts():
	var result={}
	for id in DataDB.get_all("chests"):
		var n=int(v.g.chests.get(id,0))
		if n>0 and belongs(id): result[id]=n
	return result

func _total():
	var total=0
	for n in counts.values(): total+=n
	header.text=("待开启" if mode==0 else "本类")+"   %d 只    ·    %d 组"%[total,counts.size()]
	open_all.disabled=total==0
	if is_instance_valid(group_action) and focus_key in counts:
		group_action.text="全开本组  ×%d"%counts[focus_key]

func inventory():
	v.chest_counts=v.g.chests.duplicate()
	counts=_collect_counts()
	header=v.txt("",389,151,481,21,JADE,self)
	if not v.drops.is_empty(): option("上次收获",965,141,168,47,v.show_page.bind("开箱收获"),true)
	var label="只开相关" if mode==4 else ("一键全开" if mode==0 else "全开本类")
	open_all=v.gilt(label,1152,139,203,batch,self)
	open_all.size.y=51
	open_all.tooltip_text="开启全部来源的宝匣" if mode==0 else "只开启当前筛选的宝匣"
	_total()
	var tracked=not goal.is_empty() and not goal.complete
	for i in (5 if tracked else 4):
		var x=[679,802,939,1075,1260][i] if tracked else [679,855,1031,1207][i]
		var w=[114,128,128,176,156][i] if tracked else [169,169,169,207][i]
		var b=option(CATEGORIES[i],x,218,w,47,filter_by.bind(i))
		b.mark(mode==i)
		category_buttons.append(b)
	scroll_at(277,281,5)
	if not goal.is_empty():
		var note="追踪  ·  "+goal.title+"    "+goal.label+"    ›"
		footer=option(note,181,696,451,43,v.open_wish,true)
		footer.tooltip_text=goal.hint
	else:
		footer=option("组合图鉴    ›",184,697,444,42,v.show_page.bind("组合"),true)
	var ids=counts.keys()
	ids.sort_custom(func(a,b):
		var lhs=DataDB.get_entry("chests",a)
		var rhs=DataDB.get_entry("chests",b)
		return int(lhs.get("grade",0))>int(rhs.get("grade",0)))
	for id in ids: chest_tile(id)
	v.ribbon(688,571,720,self)
	if ids.is_empty():
		var hint="普通秘境挂机有机会掉落，挑战获胜可得两只秘藏。"
		if mode==3: hint="山门赠礼随新卷发放，旧藏来自早期存档。"
		if mode==4: hint=goal.hint
		v.center("暂无宝匣" if mode==0 else "这一类暂无宝匣",682,364,728,31,INK,self)
		v.center(hint,684,433,726,21,TEA,self)
		v.center("待君归来",4,399,466,34,GOLD,stage)
		if mode==3: v.btn("查看全部",923,628,263,filter_by.bind(0),true,self)
		elif mode==4: v.btn("查看目标",923,628,263,v.open_wish,true,self)
		else: v.btn("前往秘境",923,628,263,v.show_page.bind("秘境"),true,self)
		return
	var saved=v.box_selection.get(mode,"")
	select(saved if saved in counts else ids[0])
	if focus_key!=ids[0]: ensure_visible.call_deferred()

func ensure_visible():
	if is_inside_tree() and focus_key in buttons and is_instance_valid(v.scroll): v.scroll.ensure_control_visible(buttons[focus_key])

func tile(id,w,h,name,tint):
	var b=v.btn("",0,0,w,select.bind(id),false,grid)
	b.custom_minimum_size=Vector2(w,h)
	b.cabinet=true
	b.accent=tint
	b.accessibility_name=name
	buttons[id]=b
	return b

func chest_tile(id):
	var d=DataDB.get_entry("chests",id)
	var grade=int(d.get("grade",0))
	var tint=v.grade_colors[grade]
	var b=tile(id,139,133,d.name,tint)
	var category_id=category(id)
	var zone=DataDB.get_entry("secret_realms",d.get("source","")).get("name","旧藏")
	b.tooltip_text=d.name+"\n"+(zone+" · "+CATEGORIES[category_id] if category_id!=3 else ("新卷赠礼" if id=="starter" else "旧藏"))
	v.chest_icon(d,30,7,80,tint,b)
	v.center(d.name.trim_prefix("秘藏·"),2,79,135,19,tint,b)
	if category_id!=3:
		for n in 5:
			var gem=v.block(38+17*n,112,7,7,tint if grade>=n else Color("bac8c0"),b)
			gem.rotation=PI/4
	else: v.center("赠礼" if id=="starter" else "旧藏",4,103,131,15,TEA,b)
	if category_id==2: badge("秘",b,6,7,Style.SEAL)
	if not goal.is_empty() and id in goal.chests: badge("寻",b,6,37 if category_id==2 else 7,Style.PINE)
	var label=v.txt("×"+str(counts[id]),30,4,100,17,WHITE,b)
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	v.outline(label,3)
	amount_labels[id]=label

func badge(s,parent,x,y,tone):
	v.center(s,x,y,23,16,WHITE,parent).add_theme_stylebox_override("normal",Style.box(tone,GOLD,2))

func select(key,animate_first=true):
	if key==focus_key: return
	if focus_key in buttons:
		buttons[focus_key].selected=false
		buttons[focus_key].face.queue_redraw()
	if key in buttons:
		buttons[key].selected=true
		buttons[key].face.queue_redraw()
	finish()
	if is_instance_valid(details):
		remove_child(details)
		details.queue_free()
	var first=focus_key==null
	focus_key=key
	details=v.put(Control.new(),0,0,1600,900,self)
	details.mouse_filter=MOUSE_FILTER_IGNORE
	if v.page=="宝匣":
		v.box_selection[mode]=key
		describe_chest(key)
	else:
		v.loot_note.focus=key
		describe_prize(key,first and not replay and animate_first)

func stage_text(title,sub):
	var a=v.center(title,174,577,464,32,GOLD,details)
	var b=v.center(sub,172,628,468,21,WHITE,details)
	v.outline(a,4)
	v.outline(b,4)

func describe_chest(id):
	var d=DataDB.get_entry("chests",id)
	var n=counts[id]
	var kind=category(id)
	var tone=v.grade_colors[int(d.get("grade",0))]
	v.ornament(270,505,272,62,shadow,details)
	var icon=v.chest_icon(d,285,324,242,tone,details)
	v.reveal(icon,.65,.16)
	var zone=DataDB.get_entry("secret_realms",d.get("source","")).get("name","旧藏")
	var label=zone+"    ·    "+("限次挑战" if kind==2 else "普通挂机")
	if kind==3: label="山门赠礼" if id=="starter" else "旧藏"
	stage_text(d.name,"持有 %d 只"%n if kind==3 else label)
	var pool=d.get("pool",[])
	if kind!=3:
		var owned=0
		for item in v.g.gears:
			if item.template in pool: owned+=1
		v.txt(label,687,582,421,23,BRONZE,details)
		v.txt("已收集 %d / %d 件"%[owned,pool.size()],1131,587,276,20,PINE,details).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		var target=""
		if not goal.is_empty():
			for key in goal.missing:
				if key in pool: target=key
		var hint="同类五档宝匣共用道具池，高档宝匣更容易开出高品质道具。"
		if target!="": hint="追踪中    ·    每只均有 %.0f%% 机会开出「%s」。"%[100./pool.size(),DataDB.get_entry("gear",target).name]
		v.txt(hint,688,627,719,19,PINE if target!="" else TEA,details)
		v.btn("掉落预览",684,677,198,v.preview.bind(d.source,target),false,details)
	else:
		v.txt(label,687,584,624,23,BRONZE,details)
		v.txt("内含青梢剑，开匣后可自行选择穿戴。" if id=="starter" else d.get("desc","旧藏宝匣"),688,629,719,19,TEA,details)
	group_action=null
	if n==1:
		v.btn("开启",903,677,506,split.bind(id,false),true,details)
	else:
		v.btn("开一个",897,677,210,split.bind(id,false),false,details)
		group_action=v.btn("全开本组  ×%d"%n,1120,677,290,split.bind(id,true),true,details)

static func shadow(c):
	for i in range(9):
		c.draw_set_transform(Vector2(136,31),0,Vector2(1,.18))
		c.draw_circle(Vector2.ZERO,123-i*8,Color("011b1e28"),true,-1,true)
	c.draw_set_transform(Vector2.ZERO)

func receipt():
	var acquired=0
	var better=0
	discoveries=v.loot_note.get("pairs",[])
	for id in discoveries:
		for key in DataDB.get_entry("combos",id).needs:
			if key not in pair_map: pair_map[key]=id
	for key in BOX_TYPES: result_groups[key]=[]
	records=v.drops.keys()
	records.sort_custom(func(a,b):
		var lhs=v.drops[a]
		var rhs=v.drops[b]
		if lhs.best!=rhs.best: return lhs.best>rhs.best
		return lhs.old[0]<0 and rhs.old[0]>=0)
	var related=v.loot_note.get("wish",{})
	var picked=-1
	for id in records:
		var record=v.drops[id]
		var item=v.g.find_gear(id)
		var d=DataDB.get_entry("gear",item.template)
		result_groups["全部"].append(id)
		if record.old[0]<0:
			acquired+=1
			result_groups["初获"].append(id)
			if not related.is_empty() and item.template in related.needs and picked==-1: picked=id
		elif record.best>record.old[0] or (d.type in Types.LEARNED and item.refine>record.old[1]):
			better+=1
			result_groups["提升"].append(id)
		if d.type not in Types.LEARNED and item.refine<5 and int(item.get("copies",0))>=(1<<int(item.refine)):
			result_groups["可升星"].append(id)
		if item.template in pair_map: result_groups["组合"].append(id)
	var msg=("上次" if replay else "本次")+"开匣 %d 只     ·     初获 %d 种     ·     提升 %d 种"%[v.box_count,acquired,better]
	v.txt(msg,428,151,595,20,JADE,self)
	option("宝匣",1040,141,145,47,v.show_page.bind("宝匣"),true)
	option("前往行囊",1200,141,154,47,v.navigate.bind("行囊"),true)
	if not related.is_empty():
		var s=related.title+"    ·    "+related.label+"    ›"
		if related.pair: footer=option(s,181,696,451,43,v.open_pair.bind(related.id),true)
		else: footer=option(s,181,696,451,43,inspect.bind(picked),true)
		footer.mark(true)
		footer.tooltip_text="查看追踪进度"
	elif not discoveries.is_empty():
		var first=DataDB.get_entry("combos",discoveries[0]).name
		var tail="等 %d 组"%discoveries.size() if discoveries.size()>1 else ""
		footer=option("集齐  "+first+tail+"   ›",181,696,451,43,v.open_pair.bind(discoveries[0]),true)
		footer.mark(true)
		var names=[]
		for id in discoveries: names.append(DataDB.get_entry("combos",id).name)
		footer.tooltip_text="本次集齐   "+"、".join(names)
	else:
		var delta=v.loot_note.get("power",0.)
		var rate=v.loot_note.get("rate",0.)
		var text="战力 %+.1f    静修 %+.1f%%    ›"%[delta,rate] if absf(delta)>=.05 or absf(rate)>=.05 else "角色换装    ›"
		footer=option(text,181,696,451,43,v.show_page.bind("角色"),true)
		footer.tooltip_text="查看穿戴    ·    重复道具可提高品质或修炼等级"
	if records.is_empty(): return
	if records.size()>1:
		for i in BOX_TYPES.size():
			var key=BOX_TYPES[i]
			var n=result_groups[key].size()
			var b=option(("成套" if key=="组合" else key)+" "+str(n)+(" 件" if key=="组合" else ""),678+i*149,467,143,44,filter_results.bind(key),false,19)
			if key=="提升": b.tooltip_text="已持有道具的品质或修炼等级提升"
			if key=="组合": b.tooltip_text="本次集齐组合的相关道具"
			b.disabled=n==0
			result_filters[key]=b
		var tab=v.loot_note.get("tab","全部")
		if result_groups[tab].is_empty(): tab="全部"
		var last_uid=v.loot_note.get("focus",-1)
		filter_results(tab,last_uid if last_uid!=-1 else picked,true)
	else: select(records[0])

func filter_results(key,preferred=-1,initial=false):
	if not initial and v.loot_note.get("tab","全部")==key: return
	v.loot_note.tab=key
	for k in result_filters: result_filters[k].mark(key==k)
	if is_instance_valid(result_board):
		remove_child(result_board)
		result_board.queue_free()
	result_board=v.put(Control.new(),0,0,1600,900,self)
	result_board.mouse_filter=MOUSE_FILTER_IGNORE
	buttons.clear()
	scroll_at(521,213,3,result_board)
	for id in result_groups[key]: result_tile(id)
	var pick=preferred if preferred in buttons else result_groups[key][0]
	if pick==focus_key:
		buttons[pick].selected=true
		buttons[pick].face.queue_redraw()
	else: select(pick,initial)
	if pick!=result_groups[key][0]: ensure_visible.call_deferred()

func result_tile(id):
	var item=v.g.find_gear(id)
	var d=DataDB.get_entry("gear",item.template)
	var entry=v.drops[id]
	var tint=v.grade_colors[ItemQuality.tier_of(entry.best)]
	var b=tile(id,237,101,d.name,tint)
	v.treasure(d.type,6,13,71,tint,b,item.template)
	v.txt(d.name,82,12,138,21,tint,b)
	v.txt(entry.label+"  ×%d"%entry.count,82,52,151,18,PINE,b)
	b.tooltip_text=d.name+"   ·   "+ItemQuality.name_of(entry.best)+"\n"+entry.source
	if not goal.is_empty() and item.template in goal.needs: badge("寻",b,5,5,PINE)
	elif item.template in pair_map: badge("合",b,5,5,BRONZE)
	elif id in result_groups["可升星"]: badge("升",b,5,5,Style.SEAL)
	if entry.best>=9:
		v.ornament(0,0,237,101,func(c):
			Ink.finial(c,Vector2(218,13),Color("d18d2f"),1.12),b)

func refresh():
	if v.get_child(-1)!=v.note: return
	if v.page=="宝匣":
		if v.chest_counts==v.g.chests and goal.get("id","")==v.sim.r.wish: return
		var prev=goal.get("id","")
		goal=v.sim.Wish.info(v.sim)
		var fresh=_collect_counts()
		if fresh.keys()!=counts.keys() or prev!=goal.get("id",""):
			v.show_page("宝匣")
			return
		counts=fresh
		v.chest_counts=v.g.chests.duplicate()
		for id in counts: amount_labels[id].text="×"+str(counts[id])
		if focus_key in counts and (counts[focus_key]>1)!=is_instance_valid(group_action):
			var pick=focus_key
			focus_key=null
			select(pick,false)
		_total()
		return
	if v.page!="开箱收获" or focus_key==null: return
	if step==v.g.get_step() and shown_loadout==v.g.equipped_gear: return
	refresh_prize()

func refresh_prize():
	if not is_inside_tree() or v.page!="开箱收获" or focus_key==null: return
	var uid=focus_key
	focus_key=null
	select(uid,false)

func describe_prize(uid,play):
	step=v.g.get_step()
	shown_loadout=v.g.equipped_gear.duplicate()
	var item=v.g.find_gear(uid)
	var d=DataDB.get_entry("gear",item.template)
	var entry=v.drops[uid]
	var grade=ItemQuality.tier_of(entry.best)
	var quality=ItemQuality.name_of(entry.best)
	var rare=grade>=3
	var single=records.size()==1
	var tone=v.grade_colors[grade]
	var w=213 if d.type in ["weapon","spell","artifact"] else 190
	v.ornament(270,505,272,62,shadow,details)
	beam=Pulse.new()
	beam.rare=rare
	v.put(beam,169,211,474,474,details)
	prize=v.treasure(d.type,406-w*.5,436-w*.5,w,tone,details,item.template)
	prize.pivot_offset=prize.size*.5
	stage_text(d.name,entry.label+"    ·    "+quality)
	if play and SettingsManager.interface_motion:
		cover=v.chest_icon(DataDB.get_entry("chests",entry.chest),285,324,242,tone,details)
		stage.tooltip_text="点击收起光效"
		sequence=details.create_tween()
		animate(0.0)
		sequence.tween_method(animate,0.0,1.0,.84 if rare else .58)
		sequence.tween_callback(settled)
	else:
		animate(1.0)
	var p=v.glaze(677,219,745,242,false,details)
	p.scenery=false
	v.txt(d.name+"   ×%d"%entry.count,24,11,353,30,GOLD,p)
	var status=entry.label+"　"+quality
	v.txt(status,421,20,297,21,GOLD if rare else JADE,p).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	v.txt(Types.TITLES.get(d.type,"道具")+"    ·    "+entry.source,26,58,693,19,MIST,p)
	var line=entry.growth
	if d.type not in Types.LEARNED: line="%d 星    ·    副本 %d 件"%[item.refine,item.get("copies",0)]
	if entry.old[0]>entry.best: line+="    ·    保留"+ItemQuality.name_of(entry.old[0])
	var worn=v.equipped_slot(uid)
	var target=v.gear_destination(uid)
	var action="去试穿"
	var job=v.inspect_slot.bind(target,uid)
	var note=""
	var changes=""
	if worn!="":
		action="查看角色"
		job=v.inspect_slot.bind(worn,uid)
		note="已穿戴    ·    "+v.g.SLOT_NAMES[worn]
	elif target!="":
		var eq=v.g.equipped_gear.duplicate()
		eq[target]=uid
		var delta=v.compare_loadout(eq)
		var guide="战力 %+.1f    气血 %+d"%[delta.power,delta.hp]
		if absf(delta.speed)>=.05: guide+="    静修 %+.1f%%"%delta.speed
		note="装入"+v.g.SLOT_NAMES[target]+"    "+guide
		changes=delta.combos
		if not v.g.equipped_gear.has(target):
			action="装入 "+d.name
			job=quick_wear.bind(uid,target)
	else:
		action="查看角色"
		job=v.toggle_hero
		for slot in v.g.SLOT_KEYS:
			if v.g.slot_base(slot)==d.type:
				note=v.g.slot_requirement_text(slot)+"境开放"+v.g.SLOT_NAMES[slot]+"位"
				job=v.inspect_slot.bind(slot,uid)
				break
	v.txt(line,26,93,691,19,WHITE,p)
	if item.template in pair_map:
		var pair=pair_map[item.template]
		var nameplate=DataDB.get_entry("combos",pair).name
		option("新组合  "+nameplate+"  ›",500,121,218,40,v.open_pair.bind(pair),true,18,p)
		var brief=v.txt(note,26,129,459,18,JADE,p)
		brief.clip_text=true
		brief.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		brief.mouse_filter=MOUSE_FILTER_PASS
		brief.tooltip_text=note
	else: v.txt(note,26,129,691,19,JADE,p)
	var b=v.gilt(action,389,169,332,job,p)
	b.add_theme_font_size_override("font_size",22)
	promote_action=null
	if uid in result_groups["可升星"]:
		v.dusk("行囊详情",24,169,174,inspect.bind(uid),p)
		promote_action=v.dusk("升星",208,169,168,v.star.bind(uid),p)
		promote_action.tooltip_text="现有 %d 件副本，下一星消耗 %d 件"%[item.copies,1<<int(item.refine)]
	else: v.dusk("行囊详情",24,169,349,inspect.bind(uid),p)
	if single:
		v.txt("穿戴效果",692,490,267,24,BRONZE,details)
		v.ribbon(692,537,711,details)
		var mods=[]
		var values=v.g.gear_stats(item)
		for stat in values:
			if values[stat]<=0: continue
			var pct=stat.ends_with("pct")
			mods.append(Types.STATS[stat]+" +%.1f"%(values[stat]*(100 if pct else 1))+("%" if pct else ""))
		v.txt("    ".join(mods),693,556,704,23,INK,details)
		var affixes=[]
		for key in d.get("mods",{}):
			affixes.append(key+" +%.1f"%(d.mods[key]*v.g.modifier_scale(item))+("" if key in ["速度","真实伤害"] else "%"))
		v.txt("   ".join(affixes) if not affixes.is_empty() else d.get("desc",""),693,602,704,20,PINE,details)
		v.txt("来源    "+entry.source,693,656,704,20,BRONZE,details)
		if changes!="": v.txt(changes,693,698,704,18,PINE,details)

func quick_wear(uid,slot):
	if not is_inside_tree() or v.g.equipped_gear.has(slot): return
	v.shelf_state.erase("行囊")
	v.bag_filter="全部"
	v.slot_focus=""
	v.browsed["行囊"]=uid
	v.selected=uid
	v.wear(slot)

func inspect(uid):
	v.browsed["行囊"]=uid
	v.navigate("行囊")

func animate(progress):
	var reveal=smoothstep(.16,.52,progress)
	beam.phase=progress
	beam.queue_redraw()
	prize.scale=Vector2.ONE*(.78+.22*reveal)
	prize.modulate.a=reveal
	if is_instance_valid(cover): cover.modulate.a=1.0-smoothstep(.09,.32,progress)

func settled():
	stage.tooltip_text=""
	if is_instance_valid(cover): cover.hide()

func finish():
	if sequence!=null and sequence.is_valid():
		sequence.kill()
		animate(1.0)
		settled()
	sequence=null
	cover=null
