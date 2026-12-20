extends Control
## Optional blacksmith visit. The itinerary and combat do not pause or change.
const T=preload("res://core/systems/artifact_temper.gd")
const Play=preload("res://core/systems/temper_preview.gd")
const Art=preload("res://ui/world_art.gd")
const Style=preload("res://ui/ink_theme.gd")
const INK=Style.INK
const PINE=Style.PINE
const TEA=Style.TEA
const SEAL=Style.SEAL
const BRONZE=Style.BRONZE
var v
var bg
var p
var forge
var chosen=""
var real=false
var decision=""
var pending=false
var show_intro=false
var ledger_frame=-1

static func open(view,from_market=false):
	if view.get_child(-1)!=view.note or view.sim.r.trial!="": return
	var shade=view.modal()
	var board=view.put(load("res://ui/artifact_workshop.gd").new(),0,0,1600,900,shade)
	board.setup(view,shade,from_market)

static func read_battle(view):
	if view.get_child(-1)!=view.note or view.sim.r.trial!="" or view.sim.current()=="": return
	var key=view.sim.battle().get("temper","")
	if key=="": key=view.sim.forge.state.active
	if key=="": return
	var shade=view.modal()
	var board=view.put(load("res://ui/artifact_workshop.gd").new(),0,0,1600,900,shade)
	board.real=true
	board.setup(view,shade,false)
	if board.chosen!=key:
		board.chosen=key
		board.build()

func setup(view,shade,from_market):
	v=view
	bg=shade
	forge=v.sim.forge
	show_intro=not forge.state.visited or from_market
	var current=forge.state.active
	if not from_market and is_instance_valid(v.reliquary):
		var item=v.g.find_gear(v.reliquary.current)
		if item.get("template","") in T.EFFECTS: current=item.template
	if current=="":
		for key in T.EFFECTS:
			if v.g.wearing(key):
				current=key
				break
	chosen="artifact_forest" if current=="" else current
	build()

func _process(_delta):
	if not real or pending or show_intro or not is_instance_valid(v): return
	if ledger_frame!=v.sim.r.seconds: update_ledger()

func update_ledger():
	ledger_frame=v.sim.r.seconds
	var lines=forge.state.last.get(chosen,[]).duplicate()
	var heading="最近一次实际发动"
	if v.sim.current()!="":
		var current=v.sim.battle()
		if current.get("temper","")==chosen:
			if current.get("spent_power",false):
				lines=current.temper_notes.duplicate()
				if current.pending!="": lines.append("等待后续出手    ·    "+current.pending)
				heading="本场已发动"
			else:
				heading="本场等待首次发动    /    上次记录"
	ledger_title.text=heading
	if lines.is_empty(): lines.append("尚无记录。实战发动后，将在这里记下回合与结果。")
	for i in ledger_rows.size():
		ledger_rows[i].text=lines[i] if i<lines.size() else ""

func dismiss():
	bg.queue_free()

func text(s,x,y,w,sz=21,color=INK):
	return v.txt(s,x,y,w,sz,color,p)

func paragraph(s,x,y,w,h,sz=20,color=TEA):
	return Art.wrap(v,p,s,x,y,w,h,sz,color)

func button(label,x,y,w,fn,hot=false,sz=21):
	var b=v.btn(label,x,y,w,fn,hot,p)
	b.add_theme_font_size_override("font_size",sz)
	return b

func build():
	if is_instance_valid(p):
		remove_child(p)
		p.queue_free()
	p=v.paper(117,63,1366,774,true,self)
	p.scenery=false
	text("百炉巷",45,26,173,34)
	text("器性    /    "+("匠首闻烬" if show_intro else "每套搭配仅一件生效"),204,40,525,21,BRONZE)
	var active=text("当前   "+description(forge.state.active),715,41,423,21,PINE)
	active.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	button("离开",1168,29,146,dismiss)
	v.ribbon(43,98,1278,p)
	if show_intro:
		introduce()
		return
	choose_grid()
	detail()

func description(key):
	return "守常" if key=="" else DataDB.get_entry("gear",key).name+" · "+T.title(key)

func introduce():
	Art.portrait(v,p,9,55,132,434,574,"闻烬","铸日庄  ·  匠首")
	text("借一炉真火",548,151,718,37)
	var greeting="「法宝跟着人久了，脾气也就藏不住。第一下少使两分力，有的能救命，有的能把下一招送得更远。」"
	if v.sim.river.state.get("w03","")=="rubbing": greeting="「砚山那张拓本我看过。最底下那人的手艺，我在这枚印上见过。既然来了，借我的炉火一试？」"
	paragraph(greeting,550,236,688,133,24,INK)
	for i in 3:
		var key=T.MAIN[i]
		v.treasure("artifact",590+214*i,367,109,BRONZE,p,key)
		v.center(description(key),535+214*i,485,228,20,BRONZE,p)
	var tip="免费辨识，不耗副本。可反复改选，也能恢复守常。\n打坐或推层照常继续，新选择从下一场开局生效。"
	if v.g.realm<4: tip="元婴开放第一件法宝，炼虚开放第二件。\n你现在可以试读战谱，突破后再来辨识。"
	paragraph(tip,550,548,701,85,21,PINE)
	if forge.state.visited:
		button("看实战记录",551,657,299,func():
			real=true
			practice())
	else: button("试读战谱",551,657,299,practice)
	var go=button("",875,657,380,visit,true)
	go.text="已访 · 打开器谱" if forge.state.visited else ("拜访闻烬" if v.g.realm>=4 else "元婴可辨识")
	go.disabled=v.g.realm<4

func visit():
	real=false
	if forge.visit():
		if v.page=="法宝":
			for btn_node in v.ui.find_children("*","Button",true,false):
				if btn_node.text=="百炉巷": btn_node.text="器性"
		AudioManager.play_sfx("tap")
		practice()

func practice():
	show_intro=false
	build()

func choose_grid():
	text("器谱",48,129,175,26,INK)
	text("「佩」为穿戴中，淡色可借样",174,140,345,18,PINE)
	var index=0
	for key in T.EFFECTS:
		var i=index%2
		var j=index/2
		var x=50+i*210
		var y=193+j*93
		var selected=chosen==key
		var item=Play.carried(v.sim,key)
		var b=button("",x,y,198,select.bind(key),selected)
		b.size.y=82
		b.accessibility_name="器谱"+DataDB.get_entry("gear",key).name
		b.tooltip_text="已佩戴" if v.g.wearing(key) else ("已收藏" if not item.is_empty() else "未获得，可借样试读")
		var icon=v.treasure("artifact",11,13,55,BRONZE,b,key)
		if item.is_empty(): icon.modulate.a=.55
		v.txt(DataDB.get_entry("gear",key).name,72,8,110,20,Style.WHITE if selected else INK,b)
		v.txt(T.title(key),72,42,105,17,Style.GOLD if selected else BRONZE,b)
		if v.g.wearing(key):
			v.txt("佩",151,41,30,16,Style.GOLD if selected else SEAL,b)
		index+=1
	button("问炉师",50,676,193,return_intro)
	button("恢复守常",256,676,202,propose.bind("")).disabled=forge.state.active==""

func return_intro():
	show_intro=true
	pending=false
	build()

func select(key):
	if chosen!=key: real=false
	chosen=key
	pending=false
	build()

func toggle_history():
	real=not real
	build()

func detail():
	var meta=T.EFFECTS[chosen]
	var item=Play.carried(v.sim,chosen)
	var slot=Play.slot_for(v.sim,chosen)
	var name_text=DataDB.get_entry("gear",chosen).name
	v.treasure("artifact",496,112,132,BRONZE,p,chosen)
	text(name_text+"  ·  "+meta[0],651,131,461,30)
	var loc="未获得    ·    借样演练"
	if not item.is_empty():
		loc=("未佩戴" if slot=="" else v.g.SLOT_NAMES[slot])+"    ·    %d 星    蕴养 %d 级"%[item.refine,v.g.nurture_level(item)]
	text(loc,652,187,516,20,PINE)
	button("回到演练" if real else "实战记录",1132,140,178,toggle_history,real)
	paragraph("每战首次发动，法宝本次伤害降至 80%。"+meta[1],507,246,801,81,22,INK)
	if real: ledger()
	else: timeline(Play.compare(v.sim,chosen))
	v.ribbon(499,631,813,p)
	if pending:
		var target="守常" if decision=="" else description(decision)
		text("下场起  "+target,510,652,412,22,PINE)
		text("保留星级、品质与蕴养，免费改选。",510,694,450,18,TEA)
		button("再想想",934,664,155,cancel)
		button("确认改选",1101,664,208,apply_now,true)
		return
	var why="当前战斗保持原样，下一场生效。"
	var can_set=forge.state.visited and slot!=""
	var label="启用"+meta[0]
	if not forge.state.visited:
		why="首次拜访炉师后可以改选。"
		label="去见闻烬"
	elif item.is_empty():
		why="取得并佩戴这件法宝后可启用。"
		label="尚未获得"
	elif slot=="":
		why="回到角色页，先将这件法宝穿戴在身。"
		label="尚未佩戴"
	elif forge.state.active==chosen:
		why="可在左侧恢复守常。"
		label="已选用"
		can_set=false
	paragraph(why,509,675,493,65,20,PINE)
	var use=button(label,1030,664,276,propose.bind(chosen) if forge.state.visited else return_intro,true)
	use.disabled=forge.state.visited and not can_set

func timeline(report):
	text("十二回合演练",510,335,278,23,INK)
	var assumptions=text("借样 · 法宝一" if report.borrowed else "当前法宝",808,340,166,18,BRONZE)
	assumptions.mouse_filter=MOUSE_FILTER_PASS
	assumptions.tooltip_text="沿用当前角色属性，起始气血为 76%。未穿戴的法宝暂放在法宝一。演练不消耗道具。"
	text("假定全命中    ·    无暴击",1036,339,287,18,TEA)
	for n in 12:
		var r=report.turns[n]
		var col=Color("e2ebe2")
		if r.guard: col=Color("dae3e9")
		elif not r.slots.is_empty(): col=Color("ffebba")
		if r.first: col=Color("f1cc86")
		var cell=v.put(Panel.new(),507+n*67,386,61,84,p)
		cell.add_theme_stylebox_override("panel",Style.box(col,BRONZE if r.first else Color("76968c88"),4))
		v.center("%d"%r.number,0,5,61,18,TEA,cell)
		var mark="守" if r.guard else "击"
		if not r.slots.is_empty(): mark="双" if r.slots.size()==2 else ("一" if r.slots[0]==0 else "二")
		v.center(mark,0,35,61,22,SEAL if r.first else INK,cell)
		cell.tooltip_text="第 %d 回合   伤害 %d"%[r.number,r.hit]
		if r.spell!="": cell.tooltip_text+="   ·   "+r.spell
		if not r.lines.is_empty(): cell.tooltip_text+="\n"+"\n".join(r.lines)
		if r.fire: v.txt("火",39,10,20,13,SEAL,cell)
	var line="    /    ".join(report.turns[report.proc-1].lines) if report.proc>0 else "无发动窗口"
	if report.events.size()>1: line+="    ·    "+report.events[1][1]
	paragraph(line,508,483,802,61,19,PINE)
	var delta=report.damage-report.reference
	text("较守常   伤害 %s    余血 %s"%[signed_delta(delta),signed_delta(report.health_change)],510,539,794,20,BRONZE)
	var risk=T.EFFECTS[chosen][2]
	if chosen=="artifact_volcano" and report.fire==0: risk="演练中没有后续火术，本次借火只损失法宝伤害。"
	if chosen=="artifact_volcano" and report.fire>0:
		risk="第 %d 回合火术接力。"%report.fire+("本次未补足首击损失，可试着强化火术或保留守常。" if delta<0 else "若在这之前结束战斗，借火就会落空。")
	if chosen=="artifact_forest": risk="演练预设身中蛇毒。无毒时改为回血，不会超过气血上限。"
	if chosen=="artifact_trial_ravine": risk="演练假设第五回合起敌血低于一半，提前发动可能落空。"
	paragraph(risk,509,580,799,49,18,TEA)

func signed_delta(value):
	if value==0: return "不变"
	return ("+" if value>0 else "−")+(str(absi(value)) if absi(value)<100 else v.num(absi(value)))

var ledger_rows=[]
var ledger_title

func ledger():
	ledger_title=text("",510,346,780,25,PINE)
	ledger_rows.clear()
	for i in 5:
		var entry=text("",510,404+43*i,793,20,INK)
		entry.clip_text=true
		entry.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		ledger_rows.append(entry)
	update_ledger()

func propose(key):
	decision=key
	pending=true
	build()

func cancel():
	pending=false
	build()

func apply_now():
	if not pending: return
	pending=false
	if forge.choose(decision):
		AudioManager.play_sfx("equip")
		v.tell("器性  ·  "+description(decision)+"    下场生效")
		if is_instance_valid(v.reliquary): v.reliquary.refresh()
		v.refresh()
	build()
