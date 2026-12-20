extends Control
## The six seals are a view over Journey's own records, never a second idle timer.
const Style = preload("res://ui/ink_theme.gd")
const Ink = preload("res://ui/inkwork.gd")
const PINE = Style.PINE
const TEA = Style.TEA
const GOLD = Style.GOLD
const WHITE = Style.WHITE
const BRONZE = Style.BRONZE
const INK = Style.INK
const COLORS = ["2b6558","487244","816039","794d2c","a63f28","315c73"]
var view
var sim
var selected := ""
var chapter := 0
var progress
var old_ranks := []
var order = []

func open(game,id="",entry=0):
	view = game
	sim = game.sim
	mouse_filter = MOUSE_FILTER_IGNORE
	order = ["still"] + preload("res://ui/scene_painting.gd").REALMS
	selected = id if id in order else (sim.r.imprint if sim.r.imprint!="" else (sim.current() if sim.current()!="" else "still"))
	chapter = entry
	render()

func select(id,entry=0):
	selected = id
	chapter = entry
	render()

func equip():
	if sim.activate_imprint("" if selected==sim.r.imprint else selected):
		AudioManager.play_sfx("tap")
		view.g.autosave()
		render()
		view.tell("已卸下道印" if sim.r.imprint=="" else "已佩上"+sim.imprints[selected].name)

func render():
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var active = sim.r.imprint
	var count = 0
	var entries = 0
	old_ranks.clear()
	for i in order.size():
		var id = order[i]
		var d = sim.imprints[id]
		var rank = sim.imprint_rank(id)
		old_ranks.append(rank)
		entries += rank
		if rank>0: count += 1
		var here = selected==id
		var b = view.btn("",206,255+i*81,280,select.bind(id),here,self)
		b.size.y = 73
		b.accessibility_name = d.name+" · "+sim.RANKS[rank]
		var tint = WHITE if here else INK
		var sigil = view.put(Panel.new(),17,14,45,45,b)
		sigil.mouse_filter = MOUSE_FILTER_IGNORE
		sigil.add_theme_stylebox_override("panel",Style.box(Color(COLORS[i]) if rank>0 else Color("796e58"),GOLD,5))
		view.center(d.seal,17,15,45,27,WHITE,b)
		view.txt(d.name,77,16,106,25,tint,b)
		view.center("佩戴中" if active==id else sim.RANKS[rank],180,20,86,19,GOLD if here else (Style.SEAL if active==id else TEA),b)
	var cap = "道印  %d / 6     见闻  %d / 24      ·      "%[count,entries]
	cap += "每次可佩一印，随时更换" if active=="" else "当前佩印    "+sim.imprints[active].name+"  ·  "+sim.RANKS[sim.imprint_rank(active)]
	view.txt(cap,414,179,773,22,PINE,self)
	var d = sim.imprints[selected]
	var rank = sim.imprint_rank(selected)
	var cave = selected=="still"
	var place = DataDB.get_entry("caves",view.g.cave_id) if cave else DataDB.get_entry("secret_realms",selected)
	var board = view.put(TextureRect.new(),512,255,873,224,self)
	board.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	board.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	board.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	board.texture = load(place.background)
	board.mouse_filter = MOUSE_FILTER_IGNORE
	view.ornament(512,255,873,224,_shade,self)
	view.txt("四方洞天" if cave else place.name+("  ·  道印" if selected=="realm_mountain" else ""),549,280,304,23,GOLD,self)
	view.txt(d.name,546,324,212,48,WHITE,self)
	view.stamp(744,322,sim.RANKS[rank],self)
	var current = maxi(1,rank) if chapter==0 else chapter
	var line = d.lines[current-1] if rank>0 else ("在任意洞府静修，听松风入定。" if cave else "通关普通秘境第十层，记下此地的第一则见闻。")
	view.txt("卷"+["一","二","三","四"][current-1]+"    "+line,550,418,809,21,WHITE,self)
	view.txt(d.stat+"  +%d%%"%d.values[maxi(0,rank-1)]+("   ·   首阶" if rank==0 else ""),531,501,397,27,PINE,self)
	progress = view.txt("",868,506,490,21,TEA,self)
	progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	view.ornament(537,556,825,92,_path.bind(rank),self)
	for i in 4:
		var x = 537+i*206
		var amount = d.thresholds[i]
		var label = ("%d 分钟"%(amount/60) if amount<3600 else "%d 小时"%(amount/3600)) if cave else "第 %d 层"%amount
		if i<rank:
			var b = view.btn(sim.RANKS[i+1]+"  +%d%%"%d.values[i],x+19,579,168,select.bind(selected,i+1),i+1==current,self)
			b.size.y = 42
			b.tooltip_text = "回看"+sim.RANKS[i+1]+"见闻，佩印始终按最高阶生效"
			b.add_theme_font_size_override("font_size",19)
		else:
			view.center(sim.RANKS[i+1]+"  +%d%%"%d.values[i],x,583,206,20,TEA,self)
		view.center(label,x,624,206,18,BRONZE if rank>i else TEA,self)
	view.ribbon(527,666,845,self)
	var label = "任意洞府累计静修" if cave else "普通秘境最高通关"
	view.txt(label+"，离线也可升阶",530,693,397,20,TEA,self)
	var locked = not cave and view.g.realm<place.min_realm
	var go = "前往静修" if cave else "前往挂机"
	if locked: go = Enums.realm_name(int(place.min_realm))+"境开放"
	elif selected==sim.current() or (cave and sim.current()==""): go = "回到静修" if cave else "回到战斗"
	view.btn(go,933,684,202,view.enter.bind("" if cave else selected,false),false,self).disabled = locked
	view.btn("卸下道印" if active==selected else ("佩上道印" if rank else "尚未解锁"),1151,684,221,equip,true,self).disabled = rank==0
	_update_text()

func _update_text():
	var rank = sim.imprint_rank(selected)
	var val = sim.imprint_progress(selected)
	var d = sim.imprints[selected]
	var desc = "累计静修  "+view.time_left(val) if selected=="still" else "最高通关  %d 层"%val
	if rank==4: desc += "   ·   已圆满"
	else:
		var left = int(d.thresholds[rank])-val
		desc += "    ·    还差 "+(view.time_left(left) if selected=="still" else "%d 层"%left)
	progress.text = desc

func refresh():
	for i in order.size():
		if old_ranks[i]!=sim.imprint_rank(order[i]):
			chapter = 0
			render()
			return
	_update_text()

func _shade(c):
	var x = c.size.x
	var y = c.size.y
	var bottom = Color("112c27ed")
	c.draw_polygon([Vector2.ZERO,Vector2(x,0),c.size,Vector2(0,y)],[Color("0f2a25fa"),Color("0f2a2500"),Color("0f2a2522"),bottom])
	c.draw_polygon([Vector2(0,117),Vector2(x,117),c.size,Vector2(0,y)],[Color("14292300"),Color("14292300"),bottom,bottom])
	c.draw_rect(Rect2(Vector2.ZERO,c.size),BRONZE,false,2)
	c.draw_rect(Rect2(Vector2.ONE*5,c.size-Vector2.ONE*10),Color(GOLD,.75),false,1)

func _path(c,rank):
	c.draw_line(Vector2(0,6),Vector2(824,6),Color("bda078"),1.4,true)
	for i in 4:
		var pos = Vector2(103+206*i,6)
		if i<rank: c.draw_line(Vector2(0,6),pos,PINE,2.0,true)
		Ink.lozenge(c,pos,Vector2(11,9),PINE if i<rank else BRONZE)
		Ink.lozenge(c,pos,Vector2(7,5),GOLD if i<rank else WHITE)
