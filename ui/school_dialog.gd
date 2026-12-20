extends Control
## Brief, optional previews. A new modal owns its buttons; dismissing it does
## not commit an order, enter a battle, or pause the active journey.
const S=preload("res://core/systems/lineage.gd")
const Test=preload("res://core/systems/school_drill.gd")
const Art=preload("res://ui/world_art.gd")
const Style=preload("res://ui/ink_theme.gd")
const INK=Style.INK
const PINE=Style.PINE
const TEA=Style.TEA
const BRONZE=Style.BRONZE
const LETTERS=[
	"「新剑磨好以前，多削几支竹桨。刀落下时别急，待竹子先开口。」",
	"「泉自高处来，到谷底也不肯停。累的时候，让自己也像水一样歇在一方潭里。」",
	"「你那面盾就留在桥头。往来的人都知道，若有急事，取下来就能替人挡一阵风雪。」",
	"「留给你一片鹰羽。以后过北岭，看到天上有白点，便举一举它。我们会有人来接。」",
	"「从山下背上来的第一块石头，已经垫在阶下。进出山门时，你每次都要从它身上走过。」",
	"「新拓本铺在廊下，缺的那一角留给你。下雨了也不必收，雨里更看得清字的深浅。」"
]
var hall
var v
var shade
var p
var title_label
var ticket
var busy=false

static func frame(h,title,kicker):
	var view=h.v
	var bg=view.modal()
	var modal=view.put(load("res://ui/school_dialog.gd").new(),0,0,1600,900,bg)
	modal.v=view
	modal.hall=h
	modal.shade=bg
	modal.p=view.paper(256,123,1088,654,true,modal)
	modal.p.scenery=false
	modal.title_label=view.txt(title,46,30,638,34,INK,modal.p)
	var tag=view.txt(kicker,562,48,477,19,BRONZE,modal.p)
	tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	view.ribbon(42,103,1004,modal.p)
	return modal

func paragraph(s,x,y,w,h,sz=21,col=TEA):
	return Art.wrap(v,p,s,x,y,w,h,sz,col)

func button(label,x,w,job,primary=false):
	var b=v.btn(label,x,562,w,job,primary,p)
	b.add_theme_font_size_override("font_size",22)
	return b

func dismiss():
	if busy: return
	busy=true
	shade.queue_free()

static func lesson(h,i):
	var report=Test.lesson(h.v.sim,i)
	var m=frame(h,"试学   ·   "+report.headline,S.NAMES[i]+"    /    "+S.METHODS[i])
	var v=h.v
	var p=m.p
	Art.portrait(v,p,Art.SCHOOL_FACES[i],52,137,300,400,S.GUIDES[i])
	v.txt(report.label,398,136,638,22,PINE,p)
	for k in report.rows.size():
		var row=report.rows[k]
		v.txt(row[0],400,203+66*k,381,21,INK,p)
		var value=v.num(row[1]) if i==1 else row[1]
		var label=v.txt(value,775,202+66*k,245,22,BRONZE,p)
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	v.ribbon(399,459,629,p)
	m.paragraph(report.note,400,480,635,68,20)
	m.paragraph("免费演练    ·    真实挂机照常继续",53,572,493,50,19,PINE)
	m.button("再试一次",572,210,m.again.bind(i))
	m.button("回到山门",800,235,m.dismiss,true)

func again(i):
	if busy: return
	dismiss()
	hall.call_deferred("show_lesson",i)

static func letter(h,i):
	var m=frame(h,"师父来信",S.NAMES[i]+"    /    "+S.GUIDES[i])
	Art.portrait(h.v,m.p,Art.SCHOOL_FACES[i],52,138,311,415,S.GUIDES[i])
	m.paragraph(LETTERS[i],417,204,558,224,26,INK)
	m.paragraph("随身留存，重回山门可再读。",419,464,570,65,20,PINE)
	m.button("收好师信",746,282,m.dismiss,true)

static func recommend(h,i):
	var m=frame(h,"举荐信",S.NAMES[i]+"    /    亲传")
	Art.token(h.v,m.p,3,52,159,350)
	m.paragraph("「今日传功堂前，弟子守满五回合，遇险而不乱。山路尚长，盼诸位见信，肯借一盏灯，许一场问道。」",428,174,531,254,25,INK)
	m.paragraph(S.GUIDES[i]+"　谨荐\n\n亲传考核已过，返宗无需重考。",429,401,522,136,20,PINE)
	m.button("收好举荐信",746,282,m.dismiss,true)

static func prompt_text(h,t):
	var info=h.line
	var i=t.id
	var d=info.row(i)
	var x=t.value
	var name_text=S.NAMES[i]
	match t.action:
		"home":
			var departing=info.state.home
			var seal="掌门印交由门人代管，回门后仍可接印。" if departing!=S.FREE and info.row(departing).court.has("head") else ""
			if i==S.FREE:
				return ["离门做散修","从"+S.NAMES[info.state.home]+"离门，改记散修行历。","已习传承、装备、门望、贡献、职阶和余秒全都保留。原门职务、委托和阵法暂停，回门时继续。"+seal,"确认离门"]
			var route="从"+S.NAMES[info.state.home]+"转入"+name_text if info.state.home!=S.FREE else "拜入"+name_text
			var rank=S.RANKS[maxi(d.rank,2 if d.merit>=4 else 1)]
			var tip="正式宗籍只有一处。入门后默认修习新师门，其他记名保留。原门门望、贡献、余秒与传承保留，职务、委托和设施暂停。"+seal
			if info.state.method>=6: tip+="\n离开散修身份时，自观暂停。"
			return [route,"入门身份    "+rank+"     ·     门望 %d     贡献 %d"%[d.merit,d.credit],tip,"确认拜师"]
		"register":
			return ["记名于"+name_text,"保留当前师门与修习安排。","可先试阵。记名后须主动点「修习此门」，才会把有效修习时间记到这里。即使达标，也由你亲自决定是否转正。","确认记名"]
		"withdraw":
			return ["取消记名","门望、贡献、余秒和试阵进度都会保留。","若正在修习此门，将恢复当前正式师门或散修行历。","确认取消"]
		"focus":
			return ["改修"+name_text,"原修习    "+S.NAMES[info.state.focus]+"    →    "+name_text,"有效时间只在一处累积。选修记名门派时，正式师门的职务与悬赏暂停。既有门法和挂机地点不变。","确认改修"]
		"method":
			return ["停用传承" if x<0 else "改用"+S.method_name(x),"当前    "+S.method_name(info.state.method),"主动停用后，新学门法也不会自动启用。" if x<0 else S.EFFECTS[x]+"\n\n静修从下一秒起效，已开局的战斗沿用旧法。","确认选择"]
		"role":
			var desc=["原职务余秒保留。仍会自动累积基础门望和贡献。","每满两小时有效履职，可得 20 晶石。","每满两小时有效履职，另得 1 贡献，不增加门望。"]
			return ["职务   ·   "+S.ROLES[x],"当前    "+S.ROLES[d.role],desc[x]+"\n\n打坐和普通秘境都能履职，无需每日续任。","确认安排"]
		"task":
			var tsk=S.TASKS[i]
			return ["悬赏   ·   "+tsk[0],"完成可获本门贡献 +%d"%tsk[4],("只计接取后的"+tsk[1]+"，达成后自动结清。每卷一次，不限时。\n\n"+("当前挂机可完成。" if info.task_plan(i) and i==info.state.focus else "当前安排不会推进这份委托。")) if x else "暂停时保留进度，重新接取后继续。暂停期间的时间与战果不补算。","确认接取" if x else "确认暂停"]
		"purchase":
			var data=S.PRODUCTS[x]
			var tail="换得后收入行囊，由你决定是否穿戴。" if x in S.BOOKS else "门望与职阶保持不变。"
			return ["兑换   ·   "+data[0],"%s贡献    %d  →  %d"%[name_text,d.credit,d.credit-data[1]],data[3]+"\n\n"+tail,"确认兑换"]
	return []

static func applied(h,t):
	match t.action:
		"home":
			if t.id==S.FREE: return "已转为散修    ·    开始记录行历"
			return S.NAMES[t.id]+"    ·    "+h.line.rank_name(t.id)+"    ·    可查师信"
		"purchase": return "已兑换"+S.PRODUCTS[t.value][0]+"    ·    本门剩余 %d 贡献"%h.line.row(t.id).credit
		"method": return "传承    ·    "+S.method_name(t.value)
		"focus": return "当前修习    ·    "+S.NAMES[t.id]
		"role": return "庶务堂    ·    "+S.ROLES[t.value]
		"register": return "已在"+S.NAMES[t.id]+"记名，修习安排不变"
		"task": return "已接取委托" if t.value else "委托已暂停"
	return "已记入本卷"

static func confirm(h,t):
	if h.v.get_child(-1)!=h.v.note: return
	var lines=prompt_text(h,t)
	if lines.is_empty(): return
	var m=frame(h,lines[0],"修习安排    /    原处照常挂机")
	m.ticket=t
	var i=t.id
	if t.action=="purchase" and (t.value in S.BOOKS or t.value=="field"):
		Art.token(h.v,m.p,2 if t.value=="field" else i,49,165,337)
	elif i==S.FREE or t.action in ["method","role","task"]:
		Art.token(h.v,m.p,3,45,146,356)
	else: Art.portrait(h.v,m.p,Art.SCHOOL_FACES[i],60,137,304,405,S.GUIDES[i])
	m.paragraph(lines[1],411,176,620,107,25,INK)
	m.paragraph(lines[2],411,284,601,237,22,TEA)
	m.button("再想想",524,237,m.dismiss)
	m.button(lines[3],780,252,m.commit,true)

func commit():
	if busy: return
	dismiss()
	hall.apply(ticket)

static func exam_prompt(h,entrance):
	var i=h.school
	var d=h.line.row(i)
	var target=(3 if i==2 else 6) if entrance else (5 if d.rank==2 else 7)
	var m=frame(h,"入门试阵" if entrance else "传功堂   ·   考"+S.RANKS[d.rank+1],S.NAMES[i]+"    /    演武台")
	Art.portrait(h.v,m.p,Art.SCHOOL_FACES[i],53,138,300,400,S.GUIDES[i])
	m.paragraph("撑过 %d 回合"%target,407,179,519,82,32,INK)
	var line1="借用练功装，试阵通过后即可选择正式拜师。记名与拜师均由你决定。" if entrance else "按你此刻穿戴的装备和传承，与"+("师兄" if d.rank==2 else "长老")+"切磋。撑到最后一回合结束，气血仍有剩余即可。"
	m.paragraph(line1+"\n\n不扣贡献、丹药或挑战次数，失败可重试。",408,290,602,246,23)
	m.button("暂缓",523,229,m.dismiss)
	m.button("开始试阵" if entrance else "开始切磋",771,264,m.execute.bind(entrance),true)

func execute(entrance):
	if busy: return
	var result=Test.attempt(v.sim,hall.school,entrance)
	if result.is_empty():
		dismiss()
		return
	hall.render()
	v.hud_refresh()
	var i=hall.school
	for child in p.get_children():
		p.remove_child(child)
		child.queue_free()
	var heading="试阵通过" if entrance else "晋升"+hall.line.rank_name(i)
	if not result.promoted: heading="切磋未过" if not result["pass"] else "成绩未保存"
	v.txt(heading,46,31,601,34,INK,p)
	v.txt("撑过 %d / %d    ·    余血 %d"%[result.held,result.target,result.hp],668,44,386,21,PINE,p)
	v.ribbon(43,100,1002,p)
	Art.token(v,p,3,49,127,240)
	v.center(result.opponent,44,388,249,24,BRONZE,p)
	var note="通过后可正式拜师。" if entrance else ("举荐信已存入师承。" if hall.line.row(i).rank==3 else "已记入本门名册。")
	if not result.promoted: note="调整穿戴后可再试。\n原有身份与进度保留。"
	paragraph(note,52,444,259,102,19,PINE)
	for n in result.rounds.size():
		var r=result.rounds[n]
		var y=128+55*n
		var row=v.put(Panel.new(),320,y,716,46,p)
		row.add_theme_stylebox_override("panel",Style.box(Color("d4ebe2") if r.alive else Color("f2dbcd"),Color("69918366")))
		v.txt("%02d"%(n+1),15,5,57,20,BRONZE,row)
		var move="守势" if r.guard else ("命中" if r.damage>0 else "落空")
		v.txt(move,78,5,118,20,TEA,row)
		v.txt("承伤  %d"%r.hurt,223,5,194,20,INK,row)
		v.txt("气血  %d"%r.health,454,5,232,20,PINE if r.alive else Style.SEAL,row)
		row.tooltip_text=r.own+"    /    "+r.reply
		if SettingsManager.interface_motion: v.reveal(row,.12,.17+n*.086)
	AudioManager.play_sfx("win" if result.promoted else "lose")
	if not result.promoted: button("再试一次",512,228,execute.bind(entrance))
	button("收起战谱",768,265,dismiss,true)

static func preview_book(h,i):
	var v=h.v
	var item=S.BOOKS[i]
	var title=S.PRODUCTS[item][0]
	var m=frame(h,title+"   ·   试读",S.NAMES[i]+"    /    当前穿戴不会变化")
	Art.token(v,m.p,i,55,178,329)
	var twin=S.TWINS[i]
	var pair=DataDB.get_entry("gear",twin).name
	var has_pair=false
	for gear in v.g.gears:
		if gear.template==twin: has_pair=true
	var where="已穿戴" if v.g.wearing(twin) else ("在行囊中" if has_pair else "未获得")
	m.paragraph(pair+"    ·    "+where,405,144,608,55,24,PINE)
	var note="搭配后生效。"
	if i==0:
		var hits=Test.bamboo_combo(v.sim)
		note="借剑七回合，第四回合首次蓄势命中。\n主击 %d  →  %d。\n第七回合再次蓄势，仍为 %d。"%[hits[0][3],hits[1][3],hits[1][6]]
	else:
		var current=v.g.find_gear(int(v.g.equipped_gear.get("mind",-1)))
		var planned=v.g.equipped_gear.duplicate()
		planned.erase("mind")
		var gear_stats=v.g.stats_with(planned)
		var pairs=v.g.wearing(twin)
		var now=v.sim.sitting_rate
		var projected=v.g.get_cultivation_required()/v.g.base_seconds()*v.g.cultivation_multiplier(gear_stats.cult_pct,false)
		projected*=v.sim.sitting_multiplier(v.sim.r.imprint)*h.line.sitting(h.line.state.method)*(1.20 if pairs else 1.)
		note="静修每分钟    "+v.num(now*60.)+"  →  "+v.num(projected*60.)+"\n"
		if not current.is_empty() and current.template!=item:
			note+="换下"+DataDB.get_entry("gear",current.template).name
			if "rain" in v.sim.combos: note+="，失去松间听雨"
			note+="。\n"
		note+="激活一泓照月，静修速率提高 20%。" if pairs else "穿上清心诀后方可激活一泓照月。"
		if pairs and (v.sim.loadout.has("artifact_1") or v.sim.loadout.has("artifact_2")): note+="\n佩戴中的法宝静修蕴养另加 8 个百分点。"
	m.paragraph(note,405,237,610,198,21,INK)
	m.paragraph("搭配物出自幽林普通宝匣，师门不出售。",405,462,610,80,19,TEA)
	m.button("回到兑换",753,271,m.dismiss,true)
