extends Control
## 行囊汇总持有物品，保留浏览状态。换装时暂时隐藏，由角色窗统一处理。
const Ink=preload("res://ui/inkwork.gd")
const Style=preload("res://ui/ink_theme.gd")
const Option=preload("res://ui/collection_button.gd")
const F=Option.Face
const Detail=preload("res://ui/collection_detail.gd")
const TITLES={"formation":"阵法","weapon":"武器","armor":"衣袍","hat":"头饰","boots":"靴子","neck":"项链","ring":"戒指","manual":"功法","spell":"法术","mind":"心法","artifact":"法宝"}
const STATS={"hp":"气血","attack":"攻击","defense":"防御","atk_pct":"攻击","cult_pct":"修炼"}
const LEARNED=["spell","manual","mind"]
const BAG=["全部","武器","防具","术法","法宝","丹药","穿戴中","可升星"]
const PILL=-2
const MEDICINE="pill_heal_small"
const SORT=["入手顺序","品质优先","穿戴优先","成长优先"]
const INK=Style.INK
const TEA=Style.TEA
const PINE=Style.PINE
const GOLD=Style.GOLD
const MIST=Style.MIST
var v
var page
var state
var tiles={}
var current=-1
var card
var filters={}
var count_label
var query
var search_frame
var sort_button
var panel
var grid
var empty_hint
var landscapes={}
var models=[]
var combos={}
var unlock_realm=-1

func open(game):
	v=game
	page=v.page
	if v.shelf_state.get(page,{}).is_empty(): v.shelf_state[page]={"query":"","sort":0}
	state=v.shelf_state[page]
	mouse_filter=MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var frame=v.glaze(0,0,size.x,size.y,true,self)
	frame.scenery=false
	_header()
	v.paper(14,77,770,551,false,self).scenery=false
	panel=v.put(Control.new(),29,92,740,521,self)
	panel.mouse_filter=MOUSE_FILTER_IGNORE
	_bag()
	for rule in DataDB.get_all("combos").values():
		for id in rule.needs: combos[id]=combos.get(id,"")+" "+rule.name
	_index()
	_rebuild(v.browsed.get(page,-1))
	refresh()

func option(parent,caption,face,x,y,w,h,job,sz=21):
	var b=v.put(Option.new(),x,y,w,h,parent)
	b.setup(caption,face,job)
	b.add_theme_font_size_override("font_size",sz)
	return b

func fit(text,x,y,w,sz,tint,parent):
	var label=v.txt(text,x,y,w,sz,tint,parent)
	label.clip_text=true
	label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	return label

func backdrop(path):
	if not landscapes.has(path): landscapes[path]=load(path)
	return landscapes[path]

func _header():
	v.icon(page,26,16,46,GOLD,self)
	v.txt(page,84,12,99,36,Style.WHITE,self)
	count_label=v.txt("",187,22,172,20,Style.JADE,self)
	if v.g.gears.is_empty() and v.g.chests.get("starter",0)>0:
		option(self,"开启赠礼",F.HEADER,375,16,178,45,v.first_chest,20)
	elif v.slot_focus!="":
		option(self,"清除筛选",F.HEADER,375,16,178,45,_reset,20)
	search_frame=v.ornament(603,16,400,45,_search_frame,self)
	query=v.put(LineEdit.new(),644,16,348,45,self)
	query.add_theme_font_size_override("font_size",20)
	for key in ["normal","focus"]: query.add_theme_stylebox_override(key,StyleBoxEmpty.new())
	query.add_theme_color_override("font_color",Style.WHITE)
	query.add_theme_color_override("font_placeholder_color",Color("bed1c8"))
	query.add_theme_color_override("caret_color",GOLD)
	query.add_theme_color_override("selection_color",Color("34786c"))
	query.add_theme_color_override("clear_button_color",MIST)
	query.clear_button_enabled=true
	query.placeholder_text="搜索名称、属性、秘境或组合"
	query.tooltip_text="搜索名称、部位、属性、秘境或组合  Ctrl+F"
	query.max_length=40
	query.text=state.query
	query.text_changed.connect(_search)
	query.text_submitted.connect(func(_text): query.release_focus())
	query.focus_entered.connect(_query_frame_changed)
	query.focus_exited.connect(_query_frame_changed)
	sort_button=option(self,"",F.HEADER,1019,16,180,45,_sort,20)
	_sort_label()
	var back=v.back_page()
	var close=option(self,"×",F.HEADER,1230,15,51,47,v.show_page.bind(back),32)
	close.accessibility_name="关闭"+page
	close.tooltip_text="返回"+("战斗" if back=="静修" and v.sim.current()!="" else back)+"  Esc"

func _search_frame(c):
	var outline=Ink.cut(Rect2(Vector2.ZERO,c.size),7)
	c.draw_colored_polygon(outline,Color("041f28be"))
	Ink.rim(c,outline,GOLD if query.has_focus() else Color("8fb9a8a1"),1.2)
	c.draw_circle(Vector2(18,20),8,MIST,false,1.8,true)
	c.draw_line(Vector2(24,26),Vector2(31,33),MIST,2,true)

func _query_frame_changed():
	if is_instance_valid(search_frame): search_frame.queue_redraw()

func handle_key(event):
	if event.keycode==KEY_F and event.is_command_or_control_pressed():
		query.grab_focus()
		query.select_all()
		return true
	if event.keycode==KEY_ESCAPE and query.has_focus():
		if query.text!="":
			query.clear()
			if state.query!="": _search("")
		else: query.release_focus()
		return true
	return false

func _search(text):
	state.query=text
	_rebuild(-1,false)

func _sort_label():
	sort_button.text=SORT[state.sort]+"   ▾"
	sort_button.tooltip_text="选择排序方式"

func _sort():
	var shade=v.modal()
	shade.color=Color("031c2526")
	var loc=sort_button.global_position
	var menu=v.paper(loc.x,loc.y+48,178,209,false,shade)
	menu.scenery=false
	for i in SORT.size():
		var button=option(menu,SORT[i],F.TAB,8,8+48*i,162,47,_order.bind(i,shade))
		button.mark(i==state.sort)
		if i==state.sort: button.grab_focus()
	shade.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed: shade.queue_free())

func _order(index,shade):
	shade.queue_free()
	state.sort=index
	_sort_label()
	_rebuild(-1,false)

func _scroll(x,y,w,h,cols,dx,dy):
	v.scroll=v.put(ScrollContainer.new(),x,y,w,h,panel)
	v.scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	v.scroll.follow_focus=true
	grid=GridContainer.new()
	grid.columns=cols
	grid.add_theme_constant_override("h_separation",dx)
	grid.add_theme_constant_override("v_separation",dy)
	v.scroll.add_child(grid)

func _bag():
	for i in BAG.size():
		var name=BAG[i]
		var y=5+i*62+(18 if i>=6 else 0)
		var b=option(panel,name,F.NAV,0,y,124,53,_bag_filter.bind(name),22)
		filters[name]=b
		if name in ["穿戴中","可升星"]:
			for style in ["normal","hover","pressed","focus","disabled","hover_pressed"]:
				b.get_theme_stylebox(style).content_margin_left=27
			var worn=name=="穿戴中"
			_seal(b,"佩" if worn else "升",9,14,24,PINE if worn else Style.SEAL)
	v.ribbon(6,380,112,panel)
	v.ornament(133,2,4,516,func(c): c.draw_line(Vector2(2,0),Vector2(2,516),Color("8a946a70"),1.3),panel)
	_scroll(150,2,590,516,6,5,6)

func _bag_filter(name):
	v.slot_focus=""
	v.bag_filter=name
	_rebuild(-1,false)

func select_equipped(uid):
	if not tiles.has(uid):
		v.slot_focus=""
		state.query=""
		query.text=""
		v.bag_filter="全部"
		_rebuild(uid)
	else:
		choose(uid)
		reveal_selection()

func _clear(parent):
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _index():
	for item in v.g.gears:
		var id=item.template
		_index_one(item,id,DataDB.get_entry("gear",id),models.size())

func _index_one(item,id,d,order):
	var origin=DataDB.get_entry("secret_realms",d.get("source","")).get("name","旧藏")
	if d.has("school"): origin=v.sim.Lineage.NAMES[int(d.school)]
	var loc=origin+(" · 内门" if d.has("school") else (" · 秘藏" if "_trial_" in id else " · 普通匣"))
	if origin=="旧藏": loc=origin
	var terms=[d.name,TITLES[d.type],loc,d.get("element",""),combos.get(id,"")]
	if d.type in LEARNED: terms.append("术法")
	if d.type in ["armor","ring","neck","boots","hat"]: terms.append("防具")
	for k in STATS:
		if d.get(k,0)>0: terms.append(STATS[k])
	terms.append_array(d.get("mods",{}).keys())
	terms.append(ItemQuality.name_of(item.quality))
	models.append({"item":item,"id":id,"d":d,"order":order,"uid":item.uid,"source":loc,"terms":" ".join(terms)})

func _before(a,b):
	if state.sort==1 and a.item.quality!=b.item.quality: return a.item.quality>b.item.quality
	if state.sort==2 and (a.slot=="")!=(b.slot==""): return a.slot!=""
	if state.sort==3 and a.item.refine!=b.item.refine: return a.item.refine>b.item.refine
	return a.order<b.order

func _rebuild(preferred=-1,follow=true,fallback_index=0):
	current=-1
	_clear(grid)
	tiles.clear()
	if is_instance_valid(empty_hint):
		panel.remove_child(empty_hint)
		empty_hint.queue_free()
		empty_hint=null
	if is_instance_valid(card):
		remove_child(card)
		card.queue_free()
		card=null
	var rows=[]
	var search=state.query.strip_edges()
	for m in models:
		m.slot=v.equipped_slot(m.uid)
		if not v.matches(m.item,m.d.type,m.slot): continue
		if search!="" and m.terms.findn(search)<0: continue
		rows.append(m)
	for name in filters: filters[name].mark(name==v.bag_filter and v.slot_focus=="")
	rows.sort_custom(_before)
	for row in rows: _tile(row)
	var pills=int(v.g.item_counts.get(MEDICINE,0))
	if pills>0 and v.slot_focus=="" and v.bag_filter in ["全部","丹药"] and (search=="" or "回气丹 丹药 恢复 气血 坊市 宗门".findn(search)>=0):
		_pills(pills)
	count_label.text=("共 %d 种" if search=="" else "匹配 %d 种")%tiles.size()
	if v.slot_focus!="": count_label.text=v.g.SLOT_NAMES[v.slot_focus]+"  ·  %d 件"%tiles.size()
	v.scroll.scroll_vertical=0
	if tiles.is_empty(): _empty()
	else:
		choose(preferred if tiles.has(preferred) else tiles.keys()[clampi(fallback_index,0,tiles.size()-1)])
		if follow and current!=tiles.keys()[0]: reveal_selection.call_deferred()

func reveal_selection():
	if is_inside_tree() and tiles.has(current): v.scroll.ensure_control_visible(tiles[current])

func _cell(uid,label,kind,accent,id=""):
	var b=option(grid,"",F.THING,0,0,92,98,choose.bind(uid))
	b.custom_minimum_size=Vector2(92,98)
	b.accessibility_name=label
	b.accent=accent
	tiles[uid]=b
	v.treasure(kind,15,4,62,accent,b,id)
	var caption=v.center(label,3,64,86,19 if label.length()<=4 else 16,accent,b)
	caption.clip_text=true
	caption.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	return b

func _pills(count):
	var b=_cell(PILL,"回气丹",MEDICINE,PINE)
	b.tooltip_text="回气丹 · %d 枚\n限次挑战中自动服用"%count
	var tag=v.txt("×"+str(count),5,1,82,16,Style.BRONZE,b)
	tag.add_theme_stylebox_override("normal",Style.box(Color("faf5dfed"),Color("a2895333"),4))
	tag.size=Vector2(mini(82,16+11*str(count).length()),24)
	tag.position=Vector2(87-tag.size.x,4)
	tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER

func _tile(row):
	var d=row.d
	var item=row.item
	var learn=d.type in LEARNED
	var b=_cell(row.uid,d.name,d.type,v.grade_colors[ItemQuality.tier_of(item.quality)],row.id)
	var rank="%d 级"%(item.refine+1) if learn else "%d 星"%item.refine
	b.tooltip_text=d.name+" · "+ItemQuality.name_of(item.quality)+" · "+rank+"\n"+(row.source if row.slot=="" else "已穿戴 · "+v.g.SLOT_NAMES[row.slot])
	if row.slot!="": _seal(b,"佩",4,4,24,PINE)
	if learn or item.refine>0:
		var rank_badge=v.txt(str(int(item.refine)+1) if learn else "+"+str(int(item.refine)),60,1,27,17,Style.BRONZE,b)
		rank_badge.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		rank_badge.add_theme_stylebox_override("normal",Style.box(Color("faf5dfed"),Color("a2895333"),4))
		rank_badge.position.y=4
		rank_badge.size.y=24
	if not learn and item.refine<5 and item.get("copies",0)>=(1<<int(item.refine)):
		_seal(b,"升",64,36,24,Style.SEAL)

func _seal(b,s,x,y,w,color):
	var l=v.center(s,x,y,w,16,Style.WHITE,b)
	l.add_theme_stylebox_override("normal",Style.box(color,Color("eed69a"),3))
	l.size.y=26


func _empty():
	var rect=v.scroll.get_rect()
	empty_hint=v.put(Control.new(),rect.position.x,rect.position.y,rect.size.x,rect.size.y,panel)
	var mid=rect.size.y*.5
	var message="没有匹配的物品" if state.query!="" else "这一栏暂无物品"
	if v.slot_focus!="": message="没有可装入"+v.g.SLOT_NAMES[v.slot_focus]+"的闲置物品"
	v.icon(page,rect.size.x*.5-37,mid-100,74,Style.BRONZE,empty_hint).modulate.a=.79
	v.center(message,4,mid-16,rect.size.x-8,23,INK,empty_hint)
	if v.slot_focus=="" and (v.bag_filter!="全部" or state.query!=""):
		v.btn("清除筛选",rect.size.x*.5-89,mid+40,178,_reset,true,empty_hint)
	card=v.put(Detail.new(),796,77,494,551,self)
	card.empty(self)

func _reset():
	state.query=""
	query.text=""
	_bag_filter("全部")

func choose(uid):
	if current==uid or not tiles.has(uid): return
	if tiles.has(current): tiles[current].mark(false)
	current=uid
	v.browsed[page]=uid
	tiles[uid].mark(true)
	if is_instance_valid(card):
		remove_child(card)
		card.queue_free()
	card=v.put(Detail.new(),796,77,494,551,self)
	if uid==PILL: card.pill(self)
	else: card.setup(self,uid)

func after_change(uid):
	if v.slot_focus!="" and v.equipped_slot(uid)!="":
		v.slot_focus=""
		v.browsed[page]=uid
		v.show_page(page,true)
		return
	var offset=v.scroll.scroll_vertical
	var index=tiles.keys().find(uid)
	_rebuild(uid,false,index)
	v.scroll.set_deferred("scroll_vertical",offset)
	if current!=uid or state.sort in [2,3]: reveal_selection.call_deferred()
	v.refresh()

func refresh():
	if not visible: return
	if unlock_realm!=v.g.realm and v.get_child(-1)==v.note and not get_viewport().gui_is_dragging():
		var was=unlock_realm
		unlock_realm=v.g.realm
		if was!=-1 and current>=0:
			var uid=current
			current=-1
			choose(uid)
	if current>=0 and is_instance_valid(card): card.refresh()
