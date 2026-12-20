extends Control
## A non-blocking journal. The tabs share a modal, so browsing never stacks
## windows. Previews deliberately retain their start conditions until refreshed.
const Art=preload("res://ui/world_art.gd")
const Ink=preload("res://ui/inkwork.gd")
const Style=preload("res://ui/ink_theme.gd")
const Desk=preload("res://ui/outfit_desk.gd")
const ButtonFace=preload("res://ui/collection_button.gd")
const Trial=preload("res://core/systems/encounter_preview.gd")
const Record=preload("res://core/systems/encounter_journal.gd")
const TimeLabel=preload("res://ui/return_receipt.gd")
const Gauge=preload("res://ui/spirit_meter.gd")
const Temper=preload("res://ui/artifact_workshop.gd")
const PAGES=["修行收益","战斗记录","关卡复盘","搭配试阵"]
const GOLD=Style.GOLD
const WHITE=Style.WHITE
const JADE=Style.JADE
const PALE=Style.MIST
const PEACH=Style.PEACH
const INK=Style.INK
const PINE=Style.PINE
const TEA=Style.TEA
const BRONZE=Style.BRONZE
var v
var sim
var g
var book
var shade
var page=-1
var tabs=[]
var body
var left
var right
var location=""
var is_trial=false
var from_challenge=false
var challenge_site=""
var choice="当前"
var selected=0
var test={}
var estimates={}
static func health(n):
	return maxi(1,int(n)) if n>0 else 0

var back
var site_buttons={}
var samples=[]
var detail
var live=[]
var time_label
var stamp=-1
var last_event={}
var is_gate=false
var test_power=0
var test_step=0
var test_attrs={}
var snapshot_label
var sample_buttons=[]

func open(view,tab=0,id="",trial=false):
	v=view
	g=v.g
	sim=v.sim
	book=sim.journal
	shade=get_parent()
	mouse_filter=MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	from_challenge=trial and tab==3
	challenge_site=id
	is_trial=trial
	location=id if id!="" else sim.current()
	if location=="": location=book.latest_site()
	if location=="": location=sim.r.last_map if sim.r.last_map!="" else "realm_forest"
	if tab==2 and id=="" and not book.state.trial.is_empty() and book.state.trial.time>book.latest(location).get("time",-1):
		is_trial=true
		location=book.state.trial.id
	v.glaze(0,0,1344,706,true,self).scenery=false
	v.icon("山海志",29,16,47,GOLD,self)
	v.txt("修行录",89,14,150,33,WHITE,self)
	for i in 4:
		var b=option(self,PAGES[i],248+176*i,16,162,47,switch.bind(i),true,21)
		b.disabled=sim.r.trial!="" and i!=1
		tabs.append(b)
	time_label=label(self,"",957,23,286,19,JADE,HORIZONTAL_ALIGNMENT_RIGHT)
	option(self,"×",1269,16,49,47,shade.queue_free,true,32).accessibility_name="关闭修行录"
	v.paper(14,78,778,613,false,self).scenery=false
	v.glaze(803,78,525,613,false,self).scenery=false
	switch(tab)
	back.grab_focus()

func option(parent,title,x,y,w,h,job,dark=false,sz=20,kind=-1):
	var b=v.put(ButtonFace.new(),x,y,w,h,parent)
	b.setup(title,kind if kind>=0 else (ButtonFace.Face.HEADER if dark else ButtonFace.Face.TAB),job)
	b.add_theme_font_size_override("font_size",sz)
	return b

func label(parent,s,x,y,w,sz,tint,align=HORIZONTAL_ALIGNMENT_LEFT):
	var l=v.txt(s,x,y,w,sz,tint,parent)
	l.clip_text=true
	l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	l.horizontal_alignment=align
	return l

func outlet(parent,x,y,w,h):
	var p=v.put(Control.new(),x,y,w,h,parent)
	p.mouse_filter=MOUSE_FILTER_IGNORE
	return p

func scroll(parent,x,y,w,h,total):
	var holder=v.put(ScrollContainer.new(),x,y,w,h,parent)
	holder.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	holder.follow_focus=true
	var pane=Control.new()
	pane.mouse_filter=MOUSE_FILTER_IGNORE
	pane.custom_minimum_size=Vector2(w-19,maxf(total,h))
	holder.add_child(pane)
	return pane

func switch(n,explicit=false):
	if sim.r.trial!="" and n!=1: return
	if page!=n and not explicit:
		is_gate=false
		if n==2:
			is_gate=book.latest(location).get("win",false)
			if page>=0:
				is_trial=not book.state.trial.is_empty() and book.state.trial.time>book.latest(location).get("time",-1)
			if is_trial: location=book.state.trial.id
	if n==3 and from_challenge:
		is_trial=true
		location=challenge_site
	if n in [0,1]: is_trial=false
	page=n
	for i in 4: tabs[i].mark(i==page)
	reset()
	match page:
		0: _summary()
		1: _log()
		2: _debrief()
		3: _drill()
	refresh_clock()
	
func reset():
	if is_instance_valid(body):
		remove_child(body)
		body.queue_free()
	body=outlet(self,0,0,1344,706)
	left=outlet(body,30,93,746,582)
	right=outlet(body,803,78,525,613)
	detail=null
	site_buttons.clear()
	live.clear()
	samples.clear()
	sample_buttons.clear()
	time_label.text=""
	stamp=-1
	var caption="继续挂机" if page==0 else "继续战斗" if page==1 else "关闭"
	var action=shade.queue_free
	if from_challenge:
		caption="返回挑战"
		action=leave.bind(v.trial_preview.bind(challenge_site))
	back=v.gilt(caption,277,540,226,action,right)
	v.ribbon(25,522,474,right)

func leave(action):
	if shade.is_queued_for_deletion(): return
	shade.tree_exited.connect(action,CONNECT_DEFERRED)
	shade.queue_free()

func _process(_dt):
	if is_instance_valid(sim) and stamp!=int(sim.r.seconds): refresh_clock()

func refresh_clock():
	stamp=int(sim.r.seconds)
	var elapsed=maxi(0,stamp-int(book.start.seconds))
	time_label.text="本次  "+TimeLabel.duration(elapsed)
	if page==0 and live.size()>=8:
		var total=0
		for n in g.chests.values(): total+=int(n)
		var gained=sim.earned
		var items=["+"+v.num(gained),"+%d"%sim.session_coins,"× %d"%sim.session_boxes,"%d 场"%sim.session_wins]
		for i in 4: live[i].text=items[i]
		live[4].text=g.get_realm_text()+"层"
		live[5].text="%d  →  %d"%[book.start.power,g.get_power()]
		live[6].text="%d  →  %d"%[book.start.hp,g.hp_max]
		live[7].text="待开  %d 只"%total
		for id in site_buttons:
			var best=int(sim.r.maps.get(id,{}).get("best",0))
			var opened=best-book.first_layers.get(id,0)
			site_buttons[id][0].text="第 %d 层"%best if best>0 else "尚未通关"
			site_buttons[id][1].text="新增 %d 层"%opened if opened>0 else ("挂机中" if id==sim.current() else "")
		if live.size()>8:
			var goal=sim.Wish.info(sim)
			if not goal.is_empty(): live[8].text=goal.title+"   "+goal.label+"    ·    "+goal.hint
	elif page==1 and live.size()==13: update_log()
	elif page==3 and is_instance_valid(snapshot_label):
		var now=Trial.target(sim,location,is_trial)
		if now!=test or g.get_power()!=test_power or g.get_step()!=test_step or sim.attributes!=test_attrs:
			snapshot_label.text="实战状态已变化，点击「重新试阵」更新。"

func banner(title,caption,path,monster=-1):
	Art.image(v,right,load(path),6,7,513,144)
	v.ornament(6,7,513,144,Desk.veil,right)
	var w=354 if monster!=-1 else 475
	v.outline(label(right,title,26,27,w,31 if title.length()<12 else 25,GOLD),3)
	v.outline(label(right,caption,27,83,w,20,WHITE),3)
	if monster!=-1: Art.image(v,right,preload("res://ui/spirit_art.gd").foe(monster),365,9,140,139,true)

func _summary():
	v.txt("本次修行",12,3,310,28,INK,left)
	label(left,"含本次登录时的离线结算",319,12,412,19,TEA,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 4:
		var x=6+i*185
		var panel=v.put(Panel.new(),x,63,178,109,left)
		panel.add_theme_stylebox_override("panel",Style.box(Color("d9ebe2"),Color("92b9a8"),6))
		v.icon(["静修","晶石","宝匣","交锋"][i],13,11,35,BRONZE,panel)
		v.txt(["修为","晶石","新获宝匣","得胜"][i],56,13,117,19,TEA,panel)
		live.append(label(panel,"",8,57,161,23,BRONZE if i==0 else PINE,HORIZONTAL_ALIGNMENT_CENTER))
	v.txt("秘境最高通关",11,200,333,24,INK,left)
	label(left,"点选画卷查看关卡复盘",339,205,393,19,TEA,HORIZONTAL_ALIGNMENT_RIGHT)
	var i=0
	for id in DataDB.get_all("secret_realms"):
		var d=DataDB.get_entry("secret_realms",id)
		var x=5+i*148
		var b=option(left,"",x,250,142,190,view_site.bind(id),true,20,ButtonFace.Face.SEAT)
		b.mark(id==sim.current())
		b.accessibility_name=d.name+"复盘"
		Art.image(v,b,load(d.background),7,7,128,174)
		v.ornament(7,7,128,174,func(c): Ink.gradient(c,Rect2(Vector2.ZERO,c.size),Color("041f2a16"),Color("031f28fd")),b)
		v.outline(v.center(d.name,5,75,132,21,WHITE,b),3)
		var peak=v.outline(v.center("",3,110,136,19,GOLD,b),3)
		var delta=v.outline(v.center("",3,144,136,17,JADE,b),3)
		site_buttons[id]=[peak,delta]
		i+=1
	v.ribbon(13,461,718,left)
	var t=sim.r.get("last_trial",{})
	if t.is_empty():
		v.txt("限次挑战",12,482,360,22,BRONZE,left)
		v.txt("今日剩余 %d / 3 次。只在主动挑战时扣除次数。"%(3-sim.r.spent),13,529,694,20,TEA,left)
	else:
		v.txt("上次挑战    "+DataDB.get_entry("secret_realms",t.map).name+"    ·    %d 回合"%t.rounds,13,480,530,22,BRONZE,left)
		var info=label(left,t.record,13,530,706,20,PINE)
		info.tooltip_text=t.record
		info.mouse_filter=MOUSE_FILTER_PASS
		if not book.state.trial.is_empty(): option(left,"查看复盘   ›",569,472,161,48,view_trial)
	var active=sim.current()
	var cave=active==""
	var scene=DataDB.get_entry("caves" if cave else "secret_realms",g.cave_id if cave else active)
	banner(scene.name,"正在静修" if cave else "自动闯关中",scene.background)
	for j in 4:
		var y=166+j*46
		v.txt(["当前境界","战力变化","气血上限","我的宝匣"][j],26,y,158,21,PALE,right)
		live.append(label(right,"",177,y-1,319,23,WHITE,HORIZONTAL_ALIGNMENT_RIGHT))
	v.ribbon(25,365,474,right)
	if sim.r.wish!="":
		v.txt("收集追踪",26,380,244,22,GOLD,right)
		live.append(label(right,"",26,427,469,20,JADE))
		option(right,"查看   ›",356,375,139,43,leave.bind(v.open_wish),true)
	else:
		v.txt("收集目标",26,381,236,22,GOLD,right)
		Art.wrap(v,right,"在组合图鉴中选择一组追踪，开出所需道具时会提示进度。",26,429,467,75,20,PALE)
		option(right,"组合图鉴",341,375,154,43,leave.bind(v.show_page.bind("组合",true,{"origin":"静修"})),true)
	if not v.last_summary.is_empty(): option(right,"回看离线收益",296,28,198,45,leave.bind(v.report.bind(true)),true,19)
	v.dusk("查看宝匣",22,540,244,leave.bind(v.show_page.bind("宝匣")),right)

func view_site(id):
	location=id
	is_trial=false
	is_gate=book.latest(id).get("win",false)
	switch(2,true)

func view_trial():
	location=book.state.trial.id
	is_trial=true
	switch(2,true)

func redraw_detail():
	reset()
	_debrief()
	refresh_clock()

func _log():
	var id=sim.current()
	if id=="": id=location
	var d=DataDB.get_entry("secret_realms",id)
	var m=sim.r.fight if sim.r.trial!="" else sim.r.maps.get(id,{})
	v.txt("最近十回合",10,4,285,28,INK,left)
	label(left,"实时更新    ·    最新的回合在上方",301,12,429,19,TEA,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 10:
		var y=66+i*50
		var line=label(left,"",147,y,490,20,PINE if i==0 else INK)
		line.mouse_filter=MOUSE_FILTER_PASS
		live.append([label(left,"",10,y,133,18,BRONZE),line,label(left,"",643,y,85,19,TEA,HORIZONTAL_ALIGNMENT_RIGHT)])
		if i<9: v.ribbon(11,y+42,715,left)
	banner(d.name,"限次挑战" if sim.r.trial!="" else "普通秘境",d.background)
	v.txt("本次在此地",27,163,357,23,GOLD,right)
	for i in 3:
		var y=214+i*48
		v.txt(["交战时长","得胜场数","受挫场数"][i],26,y,150,21,PALE,right)
		live.append(label(right,"",173,y-2,321,23,WHITE,HORIZONTAL_ALIGNMENT_RIGHT))
	v.ribbon(25,363,474,right)
	if sim.r.trial!="":
		Art.wrap(v,right,"挑战进行中，战斗结束后会自动回到原来的挂机地点。可从关卡复盘查看本场结果。",27,387,465,110,21,PALE)
	else:
		Art.wrap(v,right,"回合明细仅保留本次在线记录。受挫、闯过关隘和限次挑战会单独留在复盘里。",27,382,465,114,21,PALE)
		if sim.current()!="" and (sim.forge.state.active!="" or m.get("temper","")!=""):
			v.dusk("器性记录",22,540,244,leave.bind(Temper.read_battle.bind(v)),right)
		else: v.dusk("查看复盘",22,540,244,switch.bind(2),right)

func update_log():
	var id=sim.current() if sim.current()!="" else location
	for i in 10:
		if i>=book.recent.size():
			if i==0: live[0][1].text="交锋后自动记录每个回合。"
			break
		var row=book.recent[i]
		var fields=live[i]
		fields[0].text=("挑战" if row.trial else "%d层"%row.level)+" · "+str(row.round)+"回"
		fields[1].text=row.line
		fields[1].tooltip_text=DataDB.get_entry("secret_realms",row.id).name+"    我方气血 %d    敌方气血 %d\n"%[health(row.life),health(row.hp)]+row.line
		fields[2].text=row.result
		fields[2].add_theme_color_override("font_color",Style.SEAL if row.result=="受挫" else PINE)
	live[10].text=TimeLabel.duration(book.run_seconds.get(id,0))
	live[11].text="%d 场"%book.victories.get(id,0)
	live[12].text="%d 场"%book.defeats.get(id,0)

func region_strip(trial_only=false):
	var i=0
	for id in DataDB.get_all("secret_realms"):
		var site=DataDB.get_entry("secret_realms",id)
		var b=option(left,site.name,5+i*148,1,141,47,choose_site.bind(id),false,20)
		b.mark(id==location and (not is_trial or trial_only))
		site_buttons[id]=b
		b.disabled=g.realm<site.min_realm or (page==3 and from_challenge)
		if from_challenge and page==3: b.tooltip_text="返回秘境列表可选择其他挑战"
		if g.realm<site.min_realm: b.tooltip_text=Enums.realm_name(int(site.min_realm))+"境可入"
		i+=1

func choose_site(id):
	location=id
	if page==3: switch(3)
	else:
		is_trial=false
		is_gate=book.latest(id).get("win",false)
		redraw_detail()

func choose_event(kind):
	is_trial=kind==2
	is_gate=kind==1
	if is_trial: location=book.state.trial.id
	redraw_detail()

func foe_banner(d,name_text,caption,boss):
	var tile=int(DataDB.get_entry("monsters",d.waves[-1 if boss else 0]).tile)
	banner(name_text,caption,d.background,tile)

func meter(y,name_text,amount,limit,pigment):
	v.txt(name_text,27,y,162,20,PALE,right)
	label(right,"%d  /  %d"%[health(amount),health(limit)],186,y,309,21,WHITE,HORIZONTAL_ALIGNMENT_RIGHT)
	var bar=v.put(Gauge.new(),32,y+40,456,14,right)
	bar.pigment=pigment
	bar.max_value=limit
	bar.value=amount

func _debrief():
	region_strip()
	var d=DataDB.get_entry("secret_realms",location)
	var records=[book.state.loss.get(location,{}),book.state.gates.get(location,{}),book.state.trial]
	var mode=2 if is_trial else 1 if is_gate else 0
	if records[mode].is_empty() and not records[1 if mode==0 else 0].is_empty():
		mode=1 if mode==0 else 0
		is_gate=mode==1
		is_trial=false
	for i in 3:
		var b=option(left,["上次受挫","闯过关隘","上次限次挑战"][i],6+247*i,68,238,48,choose_event.bind(i))
		b.mark(mode==i)
		b.disabled=records[i].is_empty()
	last_event=records[mode].duplicate(true)
	var rec=last_event
	if rec.is_empty():
		v.icon("交锋",319,188,96,BRONZE,left)
		v.center("尚无关卡记录",29,310,682,28,INK,left)
		Art.wrap(v,left,"首次通关、百层首领和重试成功都会留在这里。\n遇到难关时，还可以查看最后五回合。",124,386,550,122,22,TEA)
		banner(d.name,"普通秘境",d.background)
		v.txt("先试试手上的搭配",27,189,463,26,GOLD,right)
		Art.wrap(v,right,"用当前装备或已存的搭配预设预演一场战斗。试阵不影响挂机，不会消耗次数或丹药。",27,252,466,160,22,PALE)
	else:
		var info=("限次挑战" if rec.trial else "第 %d 层"%rec.level)+"    ·    "+Record.reason(rec)
		label(left,info,13,144,494,27,PINE if rec.win else Style.SEAL)
		label(left,"共 %d 回合"%rec.rounds,496,151,226,20,TEA,HORIZONTAL_ALIGNMENT_RIGHT)
		var cols=[10,108,266,418,565,661,740]
		for i in 6: label(left,["回合","我方余血","敌方余血","造成伤害","净变化","状态"][i],cols[i],210,cols[i+1]-cols[i],19,BRONZE)
		for i in rec.rows.size():
			var row=rec.rows[i]
			var y=251+47*i
			v.ribbon(12,y-5,712,left)
			var data=[str(int(row[0])),str(health(row[1])),str(health(row[2])),str(roundi(row[3])),"%+d"%roundi(row[4]),("丹" if row[5] else "")+("晕" if row[6] else "")]
			for j in 6:
				var col=(Style.SEAL if row[4]<0 else PINE) if j==4 else INK
				label(left,data[j],cols[j],y+1,cols[j+1]-cols[j]-5,20,col)
		v.ribbon(12,492,712,left)
		Art.wrap(v,left,"最后五回合    ·    净变化含回复与受伤。丹为服丹，晕为敌方眩晕。",13,514,710,63,19,TEA)
		var foe=sim.enemy(rec.id,{"level":rec.level},rec.trial)
		foe_banner(d,foe.name,d.name+"    ·    "+rec.kind,rec.kind in ["挑战","首领"])
		meter(163,"我方气血",rec.life,rec.limit,JADE)
		meter(233,"敌方气血",rec.hp,rec.enemy_max,PEACH)
		label(right,"当时战力  %d"%rec.power,26,310,239,20,PALE)
		label(right,"第 %d 次尝试"%rec.tries,265,310,229,20,WHITE,HORIZONTAL_ALIGNMENT_RIGHT)
		v.ribbon(24,361,473,right)
		var note=Record.advice(rec)
		if not rec.win and rec.kind in ["首领","挑战"] and rec.hp>=rec.enemy_max*.1 and rec.rounds>1 and rec.life<=0:
			note+="\n可试试提高减伤，或用破甲缩短战斗。"
		if not rec.win and rec.tries>1 and not rec.trial:
			note="最接近通关时敌方剩 %d 气血。\n"%health(rec.closest)+note
		if not rec.win and not rec.trial and sim.r.maps.get(location,{}).get("best",0)>=rec.level:
			note="此层后来已通关。试阵将按当前进度进行。"
		Art.wrap(v,right,note,26,379,468,135,19 if note.length()>54 else 21,GOLD)
	v.dusk("搭配试阵",22,540,244,switch.bind(3),right).disabled=g.realm<d.min_realm

func set_mode(special):
	is_trial=special
	switch(3)

func _drill():
	region_strip(true)
	test=Trial.target(sim,location,is_trial)
	if test.is_empty():
		v.center("境界不足，暂时无法试阵。",13,229,725,24,TEA,left)
		return
	test_power=g.get_power()
	test_step=g.get_step()
	test_attrs=sim.attributes.duplicate(true)
	var d=DataDB.get_entry("secret_realms",location)
	var foe=test.foe
	foe_banner(d,foe.name,d.name+"    ·    "+("限次挑战" if is_trial else "第 %d 层"%test.level),foe.type in ["挑战","首领"])
	for i in 2:
		var b=option(left,["自动闯关","限次挑战"][i],6+i*178,67,169,47,set_mode.bind(i==1))
		b.disabled=from_challenge
		b.mark(is_trial==(i==1))
	label(left,"从满血开战    ·    不扣次数和丹药",365,75,363,19,TEA,HORIZONTAL_ALIGNMENT_RIGHT)
	var title="挑战首领" if is_trial else "第 %d 层"%test.level+"    ·    "+foe.type
	v.txt(title,10,139,472,26,INK,left)
	option(left,"重新试阵",552,130,178,48,switch.bind(3))
	label(left,"敌方气血 %d    攻击 %.1f    防御 %.1f    速度 %d"%[foe.max,foe.atk,foe.def,foe.speed],11,188,717,20,TEA)
	estimates=Trial.compare(sim,test,true)
	if not estimates.has(choice): choice=Trial.CURRENT
	selected=0
	var cols=[15,175,370,537,740]
	for i in 4:
		label(left,["搭配","得胜场次","平均回合","平均服丹" if is_trial else "开局气血"][i],cols[i],241,cols[i+1]-cols[i],19,BRONZE)
	var index=0
	for title_key in [Trial.CURRENT]+Trial.Outfits.NAMES:
		var row=estimates.get(title_key,{})
		var y=284+57*index
		var b=option(left,"",5,y,729,50,pick.bind(title_key))
		b.disabled=row.is_empty()
		b.accessibility_name=title_key+"试阵"
		b.mark(choice==title_key)
		samples.append(b)
		var same=not row.is_empty() and title_key!=Trial.CURRENT and Trial.Outfits.differences(sim,row.plan).is_empty()
		label(b,title_key+("  ·  在用" if same else ""),13,8,151,20,TEA if row.is_empty() else PINE)
		if row.is_empty():
			label(b,"未保存可用搭配",171,9,420,19,TEA)
		else:
			label(b,"%d / %d"%[row.wins,Trial.SAMPLES],171,8,177,21,PINE if row.wins else Style.SEAL)
			label(b,"%.1f"%row.turns,367,8,150,21,INK)
			label(b,"%.1f 枚"%row.pills if is_trial else str(int(row.hp)),533,8,186,21,INK)
		index+=1
	snapshot_label=Art.wrap(v,left,"每套搭配各试 12 场，条件相同。点选右侧胜负可看过程。",10,523,722,64,19,TEA)
	v.dusk("搭配预设",22,540,244,open_presets,right)
	reveal_sample(0)

func open_presets():
	v.outfit_state["搭配"]={"title":choice if choice!=Trial.CURRENT else ("挑战" if is_trial else "推层")}
	if from_challenge: v.challenge_return=challenge_site
	leave(v.show_page.bind("搭配",true,{"origin":"秘境" if from_challenge else "静修"}))

func pick(title_key):
	choice=title_key
	for i in samples.size(): samples[i].mark(([Trial.CURRENT]+Trial.Outfits.NAMES)[i]==choice)
	reveal_sample(selected)

func reveal_sample(n):
	selected=n
	if is_instance_valid(detail):
		right.remove_child(detail)
		detail.queue_free()
	detail=outlet(right,0,153,525,361)
	sample_buttons.clear()
	var report=estimates[choice]
	var entry=report.samples[n]
	var title=choice+"    ·    第 %d 场    "%(n+1)+("得胜" if entry.won else "耗尽回合" if entry.timeout else "受挫")
	label(detail,title,25,5,377,22,GOLD)
	label(detail,"%d 回合"%entry.rounds,381,7,117,19,WHITE,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in Trial.SAMPLES:
		var item=report.samples[i]
		var b=option(detail,"胜" if item.won else "限" if item.timeout else "负",24+40*i,52,37,42,reveal_sample.bind(i),true,18)
		sample_buttons.append(b)
		b.mark(n==i)
		if n!=i: b.add_theme_color_override("font_color",JADE if item.won else PEACH)
		b.tooltip_text="第 %d 场    %d 回合    服丹 %d 枚"%[i+1,item.rounds,item.pills]
		if n==i and is_inside_tree() and get_viewport().gui_get_focus_owner()==null: b.grab_focus()
	label(detail,"余血    我方 %d    敌方 %d    ·    服丹 %d 枚"%[health(entry.hero),health(entry.foe),entry.pills],26,109,473,19,PALE)
	v.ribbon(24,156,474,detail)
	var pane=scroll(detail,24,169,478,184,0)
	var y=0
	for i in entry.trace.size():
		var turn=entry.trace[entry.trace.size()-1-i]
		var msg="%02d    "%turn.turn+turn.line
		var row=Art.wrap(v,pane,msg,3,y,442,150,19,WHITE if i==0 else PALE)
		var h=ceili(row.get_line_height()*row.get_line_count()+5*row.get_line_count()+6)
		row.set_meta("wrapped",Vector2(442,h))
		row.size.y=h
		y+=h
	pane.custom_minimum_size.y=maxi(183,y)
