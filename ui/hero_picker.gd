extends Control
## Equipment changes stay in the character window. A single click previews only.
const Style = preload("res://ui/ink_theme.gd")
const Bag = preload("res://ui/reliquary.gd")
const Change = preload("res://ui/loadout_change.gd")

var hero
var v
var slot := ""
var tiles := {}
var current := -1
var preferred_uid := -1
var comparison
var preview_step=-1

static func _plan(v,slot,uid):
	return Change.plan(v,slot,uid)

static func apply_slot(hero,slot,uid):
	if not Change.commit(hero.v,slot,uid): return false
	if is_instance_valid(hero.picker): hero.close_picker()
	hero.v.refresh()
	hero.refresh()
	if hero.fitting_from_bag: hero.dismiss()
	return true

static func _rank(item,d):
	if d.type in Bag.LEARNED: return "%d 级"%(int(item.refine)+1)
	return "%d 星"%int(item.refine)

static func _item_tip(v,item):
	var d = DataDB.get_entry("gear",item.template)
	var source = DataDB.get_entry("secret_realms",d.get("source","")).get("name","旧藏")
	if d.has("school"): source=v.sim.Lineage.NAMES[int(d.school)]+"内门"
	if "_trial_" in item.template: source+="秘藏"
	var lines = [d.name+"  ·  "+ItemQuality.name_of(item.quality)+"  ·  "+_rank(item,d)]
	var stats = v.g.gear_stats(item)
	for k in stats:
		if stats[k]<=0: continue
		var pct = k.ends_with("pct")
		lines.append(Bag.STATS[k]+" +%.1f"%(stats[k]*(100 if pct else 1))+("%" if pct else ""))
	var scale = v.g.modifier_scale(item)
	for k in d.get("mods",{}):
		lines.append(k+" +%.1f"%(d.mods[k]*scale)+("" if k in ["速度","真实伤害"] else "%"))
	if d.type=="artifact": lines.append("蕴养 %d 级"%v.g.nurture_level(item))
	for rule in DataDB.get_all("combos").values():
		if item.template in rule.needs: lines.append("组合 · "+rule.name)
	lines.append("出处 · "+source)
	return "\n".join(lines)

static func slot_tip(v,slot):
	var g = v.g
	if not g.slot_unlocked(slot): return g.SLOT_NAMES[slot]+" · "+g.slot_requirement_text(slot)+"境开放"
	var item = g.find_gear(int(g.equipped_gear.get(slot,-1)))
	if item.is_empty(): return g.SLOT_NAMES[slot]+" · 点击选择穿戴"
	return _item_tip(v,item)+"\n"+g.SLOT_NAMES[slot]+" · 点击更换，右键卸下"

func setup(owner_window,key,preferred=-1):
	hero=owner_window
	preferred_uid=preferred
	v=hero.v
	slot=key
	var g = v.g
	var kind = g.slot_base(slot)
	var worn = g.find_gear(int(g.equipped_gear.get(slot,-1)))
	v.txt(g.SLOT_NAMES[slot]+"  ·  穿戴",10,6,287,25,Style.INK,self)
	var back = v.btn("返回行囊" if hero.fitting_from_bag else "返回属性",314,4,128,hero.back,false,self)
	back.add_theme_font_size_override("font_size",19)
	back.size.y=42
	back.set_drag_forwarding(Callable(),_can_drop_data,_drop_data)
	v.ribbon(8,55,436,self)
	if not g.slot_unlocked(slot):
		_empty("此处尚未开放","修炼至"+g.slot_requirement_text(slot)+"境后可穿戴","lock")
		return
	if worn.is_empty():
		v.txt("当前未穿戴",12,70,330,20,Style.TEA,self)
	else:
		var d = DataDB.get_entry("gear",worn.template)
		v.treasure(kind,10,61,48,Style.BRONZE,self,worn.template)
		v.txt("已佩  "+d.name+"  ·  "+_rank(worn,d),65,70,274,19,Style.PINE,self)
		var remove = v.btn("卸下",348,64,94,_commit.bind(-1),false,self)
		remove.add_theme_font_size_override("font_size",19)
		remove.size.y=42
		remove.tooltip_text=slot_tip(v,slot)
		remove.set_drag_forwarding(Callable(),_can_drop_data,_drop_data)
	var scroll = v.put(ScrollContainer.new(),10,118,432,175,self)
	scroll.set_drag_forwarding(Callable(),_can_drop_data,_drop_data)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus=true
	var grid = GridContainer.new()
	grid.columns=4
	grid.add_theme_constant_override("h_separation",5)
	grid.add_theme_constant_override("v_separation",5)
	scroll.add_child(grid)
	for item in g.gears:
		if item.uid==worn.get("uid",-1): continue
		var d = DataDB.get_entry("gear",item.template)
		if d.get("type","")==kind: _tile(grid,item,d)
	if tiles.is_empty():
		scroll.queue_free()
		_empty("暂无可替换的"+Bag.TITLES[kind],"开启秘境宝匣，可获得更多藏品","宝匣")
		return
	v.ribbon(8,303,436,self)
	if tiles.has(preferred):
		_choose(preferred)
		scroll.ensure_control_visible.call_deferred(tiles[preferred])
	else:
		_choose(tiles.keys()[0])

func _empty(title,hint,icon):
	v.icon(icon,190,186,72,Style.BRONZE,self)
	v.center(title,6,278,440,23,Style.INK,self)
	v.center(hint,6,323,440,19,Style.TEA,self)

func _tile(grid,item,d):
	var uid = int(item.uid)
	var b = v.btn("",0,0,99,_choose.bind(uid),false,grid)
	b.custom_minimum_size=Vector2(99,85)
	b.cabinet=true
	b.accent=Style.GRADES[ItemQuality.tier_of(item.quality)]
	b.accessibility_name="候选"+d.name
	b.tooltip_text=_item_tip(v,item)+"\n点击对比，双击穿戴"
	tiles[uid]=b
	v.treasure(d.type,24,3,51,b.accent,b,item.template)
	var title = v.center(d.name,1,53,97,18 if d.name.length()<=5 else 15,b.accent,b)
	title.clip_text=true
	if v.equipped_slot(uid)!="":
		var sign_label = v.center("佩",5,5,22,15,Style.WHITE,b)
		sign_label.add_theme_stylebox_override("normal",Style.box(Style.PINE,Style.GOLD))
	b.gui_input.connect(_tile_input.bind(uid))
	b.set_drag_forwarding(_drag.bind(uid),_can_drop_data,_drop_data)

func _tile_input(event,uid):
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and event.double_click:
		_commit(uid)

func _drag(_pos,uid):
	var item = v.g.find_gear(uid)
	if item.is_empty(): return null
	var ghost = Control.new()
	v.treasure(v.g.slot_base(slot),-32,-32,64,Style.BRONZE,ghost,item.template)
	tiles[uid].set_drag_preview(ghost)
	return {"hero_uid":uid,"from_slot":""}

func _can_drop_data(_pos,data):
	if not data is Dictionary or data.get("from_slot","") not in v.g.SLOT_KEYS: return false
	var uid = int(v.g.equipped_gear.get(data.from_slot,-1))
	return uid!=-1 and uid==data.get("hero_uid",-1)

func _drop_data(pos,data):
	if _can_drop_data(pos,data): apply_slot(hero,data.from_slot,-1)

func _commit(uid):
	if not is_inside_tree() or hero.picker!=self: return
	apply_slot(hero,slot,uid)

func refresh_preview():
	if current!=-1 and preview_step!=v.g.get_step():
		var selected=current
		current=-1
		_choose(selected)

func _choose(uid):
	if current==uid: return
	if tiles.has(current):
		tiles[current].selected=false
		tiles[current].face.queue_redraw()
	current=uid
	preferred_uid=uid
	preview_step=v.g.get_step()
	tiles[uid].selected=true
	tiles[uid].face.queue_redraw()
	if is_instance_valid(comparison):
		remove_child(comparison)
		comparison.queue_free()
	comparison=v.put(Control.new(),0,310,452,246,self)
	comparison.mouse_filter=MOUSE_FILTER_IGNORE
	var g = v.g
	var item = g.find_gear(uid)
	var d = DataDB.get_entry("gear",item.template)
	var eq = _plan(v,slot,uid)
	var delta = v.compare_loadout(eq)
	var after = g.stats_with(eq)
	var source = v.equipped_slot(uid)
	var swap = source!="" and g.equipped_gear.has(slot)
	var title = d.name+"  ·  "+ItemQuality.name_of(item.quality)+"  ·  "+_rank(item,d)
	v.txt(title,12,0,426,21,tiles[uid].accent,comparison)
	_change("战力",delta.power,12,42)
	_change("气血",delta.hp,230,42)
	_change("攻击",after.attack-g.attack,12,76)
	_change("防御",after.defense-g.defense,230,76)
	_change("静修",delta.speed,12,110,"%")
	if source!="":
		v.txt(("互换" if swap else "来自")+" · "+g.SLOT_NAMES[source],230,110,206,18,Style.BRONZE,comparison)
	var lost=[]
	var gained=[]
	for change in delta.combos.split("  ",false):
		if change.begins_with("失去"): lost.append(change)
		else: gained.append(change)
	var old = g.find_gear(int(g.equipped_gear.get(slot,-1)))
	if not swap and old.get("template",null)==v.sim.forge.state.active: lost.append("器性将停用")
	var effect="  ·  ".join(lost+gained)
	if effect=="": effect="组合无变化"
	if not lost.is_empty() and not gained.is_empty():
		_notice("  ·  ".join(lost),138,Style.SEAL,effect)
		_notice("  ·  ".join(gained),161,Style.PINE,effect)
	else:
		_notice(effect,146,Style.SEAL if not lost.is_empty() else (Style.TEA if gained.is_empty() else Style.PINE),effect)
	v.txt("双击或拖至对应位置",12,202,218,18,Style.TEA,comparison)
	var confirm = v.btn("确认互换" if swap else "确认穿戴",245,188,197,_commit.bind(uid),true,comparison)
	confirm.tooltip_text=effect
	confirm.set_drag_forwarding(Callable(),_can_drop_data,_drop_data)

func _notice(line,y,tone,tooltip):
	var note=v.txt(line,12,y,428,18,tone,comparison)
	note.clip_text=true
	note.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	note.tooltip_text=tooltip
	note.mouse_filter=MOUSE_FILTER_PASS

func _change(title,value,x,y,suffix=""):
	v.txt(title,x,y,65,19,Style.TEA,comparison)
	var same = absf(value)<0.05
	var tone = Style.TEA if same else (Style.PINE if value>0 else Style.SEAL)
	v.txt("持平" if same else "%+.1f"%value+suffix,x+65,y,146,20,tone,comparison)

