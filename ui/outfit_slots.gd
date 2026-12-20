extends "res://ui/outfit_desk.gd"
## All positions remain visible while comparing, including locked and empty ones.
const Picker=preload("res://ui/hero_picker.gd")
var seats={}
var choices={}
var slot=""
var uid=-1
var current_uid=-1
var options=[]
var dragged=""
var choice_scroll
var primary
var plan={}
var pending
var tip
var preview_body

func display():
	seats.clear()
	choices.clear()
	preview_body=null
	options.clear()
	primary=null
	choice_scroll=null
	slot=state.get("slot","weapon")
	if slot not in SEATS: slot="weapon"
	uid=state.get("uid",-1)
	var target=g.find_gear(v.selected)
	if not target.is_empty() and v.equipped_slot(v.selected)=="":
		uid=v.selected
		var kind=DataDB.get_entry("gear",target.template).type
		var matching=[]
		for key in SEATS:
			if g.slot_base(key)==kind and g.slot_unlocked(key): matching.append(key)
		if not matching.is_empty():
			if v.slot_focus in matching: slot=v.slot_focus
			elif slot not in matching:
				slot=matching[0]
				for key in matching:
					if not g.equipped_gear.has(key):
						slot=key
						break
	current_uid=int(g.equipped_gear.get(slot,-1))
	state.slot=slot
	var unlocked=g.slot_unlocked(slot)
	if unlocked:
		for item in g.gears:
			if g.slot_base(slot)==DataDB.get_entry("gear",item.template).type: options.append(int(item.uid))
		options.sort_custom(_sort_choice)
	if uid not in options:
		uid=current_uid if current_uid!=-1 else (options[0] if not options.is_empty() else -1)
	state.uid=uid
	for i in 2:
		var x=3+i*372
		var count=0
		var available=0
		for j in 7:
			var key=SEATS[i*7+j]
			if g.slot_unlocked(key): available+=1
			if key in g.equipped_gear: count+=1
			_seat(key,x,45+j*60)
		v.txt(["随身装备","功法与法宝"][i],x+6,0,198,24,INK,left)
		tag(left,"%d / %d 已穿戴"%[count,available],x+181,4,170,18,PINE,HORIZONTAL_ALIGNMENT_RIGHT)
	v.ribbon(9,477,721,left)
	tip=tag(left,_hint(),12,486,717,18,TEA)
	if not unlocked:
		_no_equipment(true)
		return
	if options.is_empty():
		_no_equipment(false)
		return
	_choices()
	_preview()

func _hint():
	if v.selected!=-1: return "点击同类位置比较，再确认穿戴。金边为当前选中的位置。"
	if slot.begins_with("spell_"): return "每四次命中依次轮到一、二、三和普通攻击。拖动可换位，守势与落空不计。"
	return "点击位置查看同类道具，拖动可互换同类位置，右键可卸下。"

func _sort_choice(a,b):
	if a==b: return false
	if a==current_uid: return true
	if b==current_uid: return false
	var x=g.find_gear(a)
	var y=g.find_gear(b)
	if x.quality!=y.quality: return x.quality>y.quality
	if x.refine!=y.refine: return x.refine>y.refine
	return a<b

func _seat(key,x,y):
	var open=g.slot_unlocked(key)
	var worn=int(g.equipped_gear.get(key,-1))
	var item=g.find_gear(worn)
	var b=option(left,"",F.BOOK,x,y,362,56,pick.bind(key))
	seats[key]=b
	b.accessibility_name="穿戴位置 · "+g.SLOT_NAMES[key]
	b.mark(key==slot)
	b.missing=not open
	b.tooltip_text=Picker.slot_tip(v,key)
	b.set_drag_forwarding(_drag.bind(b,worn),_can_drop.bind(key),_drop.bind(key))
	b.gui_input.connect(_right_click.bind(key))
	if open:
		var tile=v.treasure(g.slot_base(key),8,3,50,PINE,b,item.get("template",""))
		if item.is_empty(): tile.modulate.a=.6
	else: v.icon("lock",14,10,37,TEA,b).modulate.a=.56
	v.txt(g.SLOT_NAMES[key],69,11,77,20,INK if open else TEA,b)
	v.block(147,12,1,32,Style.RULE,b)
	if item.is_empty():
		var info="待穿戴" if open else g.slot_requirement_text(key)+"境开放"
		tag(b,info,163,11,185,19,PINE if open else TEA)
	else:
		var d=DataDB.get_entry("gear",item.template)
		b.accent=Style.GRADES[ItemQuality.tier_of(item.quality)]
		tag(b,d.name,164,11,130,20,b.accent)
		tag(b,Picker._rank(item,d),283,13,66,17,TEA,HORIZONTAL_ALIGNMENT_RIGHT)
	if open and v.selected!=-1 and g.slot_base(key)==g.slot_base(slot) and key!=slot:
		v.ornament(2,2,358,52,_highlight,b)

static func _highlight(c):
	Ink.rim(c,Ink.cut(Rect2(Vector2.ZERO,c.size),5),PINE,1.6)

func _no_equipment(locked):
	var nameplate=g.SLOT_NAMES[slot]
	banner(nameplate,("修炼至"+g.slot_requirement_text(slot)+"境开放") if locked else "已开放  ·  尚无同类道具")
	v.ornament(167,141,160,160,jewel,right)
	v.icon("lock" if locked else g.slot_base(slot),199,173,96,TEA,right)
	v.center("尚未开放" if locked else "待寻"+nameplate,20,320,454,28,GOLD,right)
	var text="继续挂机提升境界，开放后即可穿戴。" if locked else "普通秘境和限次挑战均能获得宝匣。"
	if g.slot_base(slot)=="weapon" and g.chests.get("starter",0)>0 and not locked:
		text="山门赠礼里有第一把青梢剑。"
	v.center(text,20,380,454,20,PALE,right)
	v.ribbon(22,460,449,right)
	if locked:
		v.dusk("返回穿戴",22,479,449,pick.bind("weapon"),right)
	else:
		var part={"weapon":"weapon_forest","manual":"g_qingxin"}.get(g.slot_base(slot),g.slot_base(slot)+"_forest")
		v.dusk("查看来源",21,479,219,v.preview.bind("realm_forest",part),right)
		v.gilt("前往宝匣",251,479,222,v.show_page.bind("宝匣"),right)

func _choices():
	var title=g.SLOT_NAMES[slot]+"   ·   "+("空位" if current_uid==-1 else item_name(current_uid))
	var old=g.find_gear(current_uid)
	var caption="选择下方道具预览穿戴效果"
	if not old.is_empty():
		caption="正在穿戴    "+ItemQuality.name_of(old.quality)+"    "+Picker._rank(old,DataDB.get_entry("gear",old.template))
	var scene=scene_for(old.template) if not old.is_empty() else scene_for(g.find_gear(uid).template)
	banner(title,caption,scene,97)
	var grid=scroll_panel(right,21,116,455,177,ceili(options.size()/5.)*87,true)
	choice_scroll=grid.get_parent()
	for i in options.size():
		var id=options[i]
		var item=g.find_gear(id)
		var d=DataDB.get_entry("gear",item.template)
		var b=option(grid,"",F.THING,(i%5)*87,int(i/5)*87,83,83,choose.bind(id))
		b.mark(id==uid)
		b.accent=Style.GRADES[ItemQuality.tier_of(item.quality)]
		b.accessibility_name="对比 · "+d.name
		b.tooltip_text=Picker._item_tip(v,item)
		v.treasure(d.type,16,1,51,PINE,b,item.template)
		tag(b,d.name,1,49,81,17 if d.name.length()<5 else 15,b.accent,HORIZONTAL_ALIGNMENT_CENTER)
		var worn=v.equipped_slot(id)
		if worn!="":
			var status="佩" if worn==slot else ("左" if worn=="ring_1" else ("右" if worn=="ring_2" else g.SLOT_NAMES[worn].right(1)))
			v.center(status,4,4,21,14,WHITE,b).add_theme_stylebox_override("normal",Style.box(PINE if worn==slot else BRONZE,GOLD,2))
		b.set_drag_forwarding(_drag.bind(b,id),Callable(),Callable())
		choices[id]=b
	if choices.has(uid): choice_scroll.ensure_control_visible.call_deferred(choices[uid])
	v.ribbon(25,299,443,right)

func choose(id):
	if id not in choices or id==uid: return
	if v.selected!=-1:
		v.selected=-1
		state.uid=id
		rebuild()
		return
	if choices.has(uid): choices[uid].mark(false)
	uid=id
	state.uid=uid
	choices[id].mark(true)
	tip.text=_hint()
	_preview()

func pick(key):
	var next_id=uid
	if g.slot_base(key)!=g.slot_base(slot) or uid==current_uid:
		next_id=-1
		v.selected=-1
	v.slot_focus=""
	state.slot=key
	state.uid=next_id
	rebuild()
	focus_result(seats[key])

func _preview():
	if is_instance_valid(preview_body):
		right.remove_child(preview_body)
		preview_body.queue_free()
	var p=v.put(Control.new(),0,0,494,551,right)
	p.mouse_filter=MOUSE_FILTER_IGNORE
	preview_body=p
	var item=g.find_gear(uid)
	var d=DataDB.get_entry("gear",item.template)
	var take_off=uid==current_uid
	var from=v.equipped_slot(uid)
	var swap=from!="" and not take_off and current_uid!=-1
	var label="卸下" if take_off else ("确认互换" if swap else ("确认替换" if current_uid!=-1 else "确认穿戴"))
	plan=Rules.with_gear(sim,Change.plan(v,slot,-1 if take_off else uid))
	var text=d.name+"    "+ItemQuality.name_of(item.quality)+"    "+Picker._rank(item,d)
	if from!="" and not take_off: text+="    来自"+g.SLOT_NAMES[from]
	tag(p,text,24,307,444,20,GOLD)
	var delta=metrics(348,plan,false,p)
	var hint="卸下后变化" if take_off else ("互换位置" if swap else "穿戴后变化")
	var tone=PALE
	if delta.combos!="":
		hint=delta.combos
		tone=PEACH if "失去" in hint else JADE
	elif swap: hint="互换位置  ·  "+g.SLOT_NAMES[from]+" 与 "+g.SLOT_NAMES[slot]
	elif take_off: hint+="    同名副本与成长进度保留"
	else:
		var after=g.stats_with(plan.eq)
		hint+="    攻击 %+.1f    防御 %+.1f"%[after.attack-g.attack,after.defense-g.defense]
	if plan.temper!=sim.forge.state.active:
		hint="停用器性 "+sim.Temper.title(sim.forge.state.active)+"    "+delta.combos
		tone=PEACH
	var line=tag(p,hint,25,432,444,19,tone)
	line.mouse_filter=MOUSE_FILTER_PASS
	line.tooltip_text=hint
	v.dusk("行囊详情",21,479,185,inspect.bind(uid),p)
	primary=v.dusk(label,216,479,257,request.bind(slot,-1),p) if take_off else v.gilt(label,216,479,257,request.bind(slot,uid),p)
	primary.tooltip_text=hint

func inspect(id):
	v.browsed["行囊"]=id
	v.filter_items("全部")

func _right_click(e,key):
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_RIGHT and key in g.equipped_gear:
		seats[key].accept_event()
		request(key,-1)

func request(key,id):
	if not is_inside_tree() or sim.r.trial!="" or not g.slot_unlocked(key): return
	if id==g.equipped_gear.get(key,-1): return
	if last!=signature():
		rebuild()
		v.tell("穿戴或境界有变，请再次核对")
		return
	var next=Rules.with_gear(sim,Change.plan(v,key,id))
	var delta=v.compare_loadout(next.eq)
	var before=Rules.current(sim)
	if id==-1 or "失去" in delta.combos or before.temper!=next.temper:
		var title="卸下"+item_name(g.equipped_gear.get(key)) if id==-1 else "替换"+g.SLOT_NAMES[key]
		var line="战力 %+.1f    气血 %+.1f    静修 %+.1f%%。"%[delta.power,delta.hp,delta.speed]
		if delta.combos!="": line+="  "+delta.combos
		if before.temper!=next.temper: line+="    停用器性 "+sim.Temper.title(before.temper)
		if "tide" in sim.combos and "tide" not in g.active_combos(next.eq): line+="。已蓄回澜反震将解除"
		if id==-1 and delta.combos=="": line+="道具仍保留在行囊。"
		pending=warn(title,line,"确认卸下" if id==-1 else "确认替换",_commit.bind(key,id,before))
	else: _commit(key,id,before)

func _commit(key,id,before):
	if not is_inside_tree() or sim.r.trial!="": return
	if before!=Rules.current(sim):
		rebuild()
		v.tell("穿戴已变化，请重新预览")
		return
	var moved=id!=-1 and v.equipped_slot(id)!=""
	if not Change.commit(v,key,id): return
	if moved and key.begins_with("spell_"): v.tell("已调整施法顺序  ·  按一、二、三依次施放")
	v.selected=-1
	v.slot_focus=""
	state.slot=key
	state.uid=id
	rebuild()
	focus_result(seats[key])

func _drag(_pos,b,id):
	if id==-1 or sim.r.trial!="": return null
	var item=g.find_gear(id)
	if item.is_empty(): return null
	dragged=DataDB.get_entry("gear",item.template).type
	var ghost=Control.new()
	v.treasure(dragged,-33,-33,66,GOLD,ghost,item.template)
	b.set_drag_preview(ghost)
	for key in seats:
		if g.slot_base(key)==dragged and g.slot_unlocked(key) and g.equipped_gear.get(key)!=id:
			seats[key].receiving=true
			seats[key].queue_redraw()
	tip.text="将"+item_name(id)+"拖到亮起的位置，松开到其他位置可取消。"
	return {"desk":get_instance_id(),"id":id}

func _can_drop(_point,data,key):
	if not data is Dictionary or data.get("desk")!=get_instance_id(): return false
	if sim.r.trial!="" or not g.slot_unlocked(key) or g.slot_base(key)!=dragged: return false
	var id=data.get("id",-1)
	if g.equipped_gear.get(key)==id: return false
	var item=g.find_gear(id)
	return not item.is_empty() and DataDB.get_entry("gear",item.template).type==dragged

func _drop(pos,data,key):
	if _can_drop(pos,data,key): request.call_deferred(key,data.id)

func _notification(what):
	if what==NOTIFICATION_DRAG_END and dragged!="":
		dragged=""
		for b in seats.values():
			b.receiving=false
			b.queue_redraw()
		tip.text=_hint()
