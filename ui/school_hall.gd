extends Control
## One visible selection. All changes use the same simulation as combat and rest.
const Art=preload("res://ui/world_art.gd")
const Style=preload("res://ui/ink_theme.gd")
const Test=preload("res://core/systems/school_drill.gd")
const S=preload("res://core/systems/lineage.gd")
const Choice=preload("res://ui/school_dialog.gd")
const INK=Style.INK
const PINE=Style.PINE
const TEA=Style.TEA
const BRONZE=Style.BRONZE
const TABS=["访山门","师承","庶务堂","兑换"]
const GREETINGS=[
	"「从前我也喜欢快剑。后来才懂，削竹，得顺着它的筋来。」",
	"「坐定，听到泉边哪一滴水最先落下了吗？」",
	"「这面盾借你。试阵时只记一件事，守住身后的车辙。」",
	"「鹰先认得你。人也一样，见过一次，就算半个故人。」",
	"「石上有一横，是山。你得背着它走，才知道这一横有多重。」",
	"「石头不说话，敲一敲，便知道裂纹在哪里。」"
]
var v
var line
var content
var school=0
var tab=0
var selected=-1
var product=""
var ticker
var task_label
var last_realm=-1

func open(view):
	v=view
	line=v.sim.lineage
	mouse_filter=MOUSE_FILTER_IGNORE
	school=v.sect_index
	if school!=S.FREE and not line.river.school_known(school): school=0
	tab=v.sect_tab
	if tab==3 and school<S.FREE:
		if v.sect_product in line.product_list(school): product=v.sect_product
	selected=line.state.method
	render()

func click(label,x,y,width,fn,primary=false,parent=null,sz=21):
	var b=v.btn(label,x,y,width,fn,primary,content if parent==null else parent)
	b.add_theme_font_size_override("font_size",sz)
	return b

func text(s,x,y,w,sz=21,col=INK):
	return v.txt(s,x,y,w,sz,col,content)

func para(s,x,y,w,h,sz=21,col=TEA):
	return Art.wrap(v,content,s,x,y,w,h,sz,col)

func switch_tab(i):
	tab=i
	if tab==1: selected=line.state.method
	if tab in [2,3] and school==S.FREE: school=line.state.home if line.state.home!=S.FREE else 0
	render()

func pick(i):
	school=i
	product=""
	if i==S.FREE: tab=0
	render()

func render():
	if is_instance_valid(content):
		remove_child(content)
		content.queue_free()
	content=v.put(Control.new(),0,0,1600,900,self)
	content.mouse_filter=MOUSE_FILTER_IGNORE
	ticker=null
	task_label=null
	v.sect_index=school
	v.sect_tab=tab
	v.sect_product=product
	line.dirty=false
	last_realm=v.g.realm
	for i in TABS.size():
		click(TABS[i],376+145*i,168,133,switch_tab.bind(i),tab==i)
	if v.map_view.is_empty(): click("游览世界",986,168,187,v.show_page.bind("世界"))
	else: click("案上来信",986,168,187,v.read_mail)
	if tab==1:
		methods()
	else:
		list_schools()
		if tab==0:
			if school==S.FREE: wanderer()
			else: gateway()
		elif tab==2: duties()
		elif tab==3: exchange()
	refresh()

func list_schools():
	var rows=0
	for i in [0,1,2,3,4,5,6]:
		if i!=S.FREE and not line.river.school_known(i): continue
		var x=207
		var y=260+rows*66
		rows+=1
		if i==S.FREE: y=666
		var b=click(S.NAMES[i],x,y,239,pick.bind(i),school==i,null,23)
		var selected_col=Style.GOLD if i==school else BRONZE
		if i==line.state.home:
			Art.token(v,b,3,11,3,48)
		if i==line.state.focus:
			v.txt("修",192,13,29,17,selected_col,b)
		elif line.row(i).has("registered"):
			v.txt("记",192,13,29,17,selected_col,b)
		elif i!=S.FREE and line.row(i).court.has("seat"):
			v.txt("客",192,13,29,17,selected_col,b)
		b.tooltip_text=line.rank_name(i)+("    ·    当前修习" if line.state.focus==i else "")

func common_header(x,y):
	var home=line.state.home
	var status=S.NAMES[home]+(" · "+line.rank_name(home) if home!=S.FREE else "")
	text("归属  "+status,x,y,409,20,TEA)
	var label=text("修习  "+S.NAMES[line.state.focus],x+430,y,469,20,PINE)
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	v.ribbon(x,y+48,900,content)

func gateway():
	var i=school
	var data=line.row(i)
	var home=line.state.home==i
	var current=line.state.focus==i
	var region=["松陵郡","听雪川","砚山道"][i/2]
	Art.portrait(v,content,Art.SCHOOL_FACES[i],481,258,354,467,S.GUIDES[i],S.CRAFT[i])
	text(region+"    /    "+S.CATEGORY[i],869,254,324,20,BRONZE)
	var rank=text(line.rank_name(i),1184,254,199,20,PINE)
	rank.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	text(S.NAMES[i],866,294,199,35)
	click("议事厅",1063,291,168,preload("res://ui/council_hall.gd").open.bind(v,i))
	click("试学",1242,291,140,Choice.lesson.bind(self,i))
	para(GREETINGS[i],870,357,514,83,21,TEA)
	v.ribbon(867,443,516,content)
	text("传承   "+S.METHODS[i]+("    ·    已习得" if line.learned(i) else "    ·    内门习得"),870,455,514,22,PINE)
	para(S.EFFECTS[i],870,496,518,66,20,INK)
	if i in [2,4] and not home:
		var place="已通过试阵" if data.has("exam") else ("守桥三回合" if i==2 else "守足六回合")
		text(place+"    ·    门望 %d    贡献 %d"%[data.merit,data.credit],871,566,510,19,BRONZE)
		var active=data.has("registered")
		if active:
			click("取消记名",868,613,161,ask.bind("withdraw",i,null),false,null,19)
			if not current: click("修习此门",1039,613,162,ask.bind("focus",i,null),false,null,19)
			else: click("恢复默认",1039,613,162,ask.bind("focus",line.state.home,null),false,null,19)
		else:
			click("登记记名",868,613,333,ask.bind("register",i,null))
		if not data.has("exam"):
			click("入门试阵",1211,613,172,Choice.exam_prompt.bind(self,true),true)
		else:
			click("正式拜师",1211,613,172,ask.bind("home",i,null),true).disabled=not line.eligible(i)
		ticker=text("",870,685,515,18,PINE)
		return
	if home:
		text(line.next_goal(i),870,560,510,19,BRONZE)
		ticker=text("",870,602,525,19,PINE)
		var caption="考亲传" if data.rank==2 else "考长老"
		if line.can_promote(i):
			click(caption,868,668,163,Choice.exam_prompt.bind(self,false),true)
		else:
			click("本门庶务",868,668,163,switch_tab.bind(2))
		click("师信",1043,668,155,read_guide)
		click("查看师承" if current else "修习本门",1211,668,172,switch_tab.bind(1) if current else ask.bind("focus",i,null),true)
	else:
		var caption="可直接拜师   ·   试学自愿，入门不收晶石"
		if i==3: caption="鹰羽邀帖已收好   ·   可正式拜师"
		if data.rank>0: caption="离门保留   ·   门望 %d    贡献 %d"%[data.merit,data.credit]
		para(caption,870,571,512,61,20,BRONZE)
		click("暂做散修" if line.state.home==S.FREE else "看看师承",869,667,235,v.return_to_run if line.state.home==S.FREE else switch_tab.bind(1))
		click("回归山门" if data.rank>0 else "拜入师门",1116,667,266,ask.bind("home",i,null),true)

func show_lesson(i):
	Choice.lesson(self,i)

func read_guide():
	if school<2: v.read_mail(S.LETTERS[school])
	else: Choice.letter(self,school)

func wanderer():
	common_header(482,263)
	Art.landscape(v,content,0,482,331,380,218,"一叶扁舟    ·    天南自修")
	text("行历    %d"%line.row(S.FREE).merit,492,577,367,28,INK)
	ticker=text("",492,633,395,19,PINE)
	text("自观",900,331,445,34)
	para("身无师门时，每修满半小时积一行历。累计四点，可选择入静或行路。也能继续用已学会的宗门门法。",902,404,458,143,22)
	para("入静    ·    静修速率提高 3%\n行路    ·    普通秘境晶石加 3 个百分点",901,554,476,91,20,PINE)
	if line.state.home!=S.FREE:
		click("离门做散修",899,667,221,ask.bind("home",S.FREE,null))
	elif line.state.focus!=S.FREE:
		click("改修行历",899,667,221,ask.bind("focus",S.FREE,null))
	else: click("案上来信",899,667,221,v.read_mail)
	click("选用传承",1134,667,244,switch_tab.bind(1),true)

func methods():
	var chosen=line.state.method
	text("当前传承    "+S.method_name(chosen),216,254,566,26)
	var top=text("静修从下一秒起效    ·    战斗在开局定下",743,261,629,19,PINE)
	top.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var ids=[]
	for i in S.METHODS.size():
		if i<S.FREE and (line.river.school_known(i) or line.learned(i)): ids.append(i)
		if i>=S.FREE and line.state.home==S.FREE: ids.append(i)
	if selected not in ids: selected=ids[0]
	for index in ids.size():
		var i=ids[index]
		var x=217+212*(index%2)
		var y=326+index/2*82
		var b=click(S.METHODS[i],x,y,199,view_method.bind(i),i==selected,null,20)
		if not line.learned(i): b.tooltip_text="入内门后习得" if i<S.FREE else "需要四点行历"
		if chosen==i: v.txt("用",161,16,23,15,Style.GOLD if i==selected else Style.SEAL,b)
	click("停用传承",217,666,197,ask.bind("method",line.state.home,-1)).disabled=chosen==-1 and line.state.manual
	if i_am_recommended():
		click("举荐信",664,687,266,Choice.recommend.bind(self,line.state.home),false,null,19).size.y=44
	click("查看山门",429,666,197,visit_teacher)
	var i=selected
	if i<6:
		Art.portrait(v,content,Art.SCHOOL_FACES[i],666,320,262,352,S.GUIDES[i])
	else: Art.landscape(v,content,0,666,320,262,352,"散修")
	text(S.METHODS[i],962,323,413,32)
	var byline=S.NAMES[mini(i,S.FREE)]+"    ·    "+("已习得" if line.learned(i) else "待领悟")
	if i==line.state.home and i<S.FREE: byline+="    ·    "+line.rank_name(i)
	text(byline,964,390,406,20,BRONZE)
	para(S.EFFECTS[i],964,448,405,124,22,INK)
	var why="同一时刻只使用一种传承。"
	if not line.learned(i): why=line.next_goal(mini(i,S.FREE))
	para(why,963,579,419,70,19,PINE)
	click("正在使用" if chosen==i else "启用"+S.METHODS[i],962,666,411,ask.bind("method",line.state.home,i),true).disabled=chosen==i or not line.learned(i)

func i_am_recommended():
	return line.state.home!=S.FREE and line.row(line.state.home).has("recommend")

func visit_teacher():
	school=mini(selected,S.FREE)
	switch_tab(0)

func view_method(i):
	selected=i
	render()

func duties():
	var i=school
	var d=line.row(i)
	var home=i==line.state.home
	common_header(482,258)
	text(S.NAMES[i]+"  ·  "+line.rank_name(i),484,326,424,26)
	var ledger=text("门望 %d    贡献 %d"%[d.merit,d.credit],944,335,429,20,BRONZE)
	ledger.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	ticker=text("",485,382,885,20,PINE)
	for k in 3:
		var active=k==d.role
		var x=481+302*k
		var b=click(S.ROLES[k],x,436,285,ask.bind("role",i,k),active)
		b.disabled=not home
		var desc=["只积本门基础进度","每两小时  +20 晶石","每两小时  +1 贡献"][k]
		v.center(desc,x,500,285,19,TEA,content)
	v.ribbon(481,543,893,content)
	if not home:
		para("正式入门后可任职与接取悬赏。原师门的职务、余秒与未完成委托都会保留。",482,571,865,83,21)
		click("拜访山门",1111,661,262,switch_tab.bind(0),true)
		return
	if i<S.TASKS.size():
		var t=S.TASKS[i]
		text("悬赏    "+t[0]+"     ·     贡献 +%d"%t[4],485,562,655,23,INK)
		task_label=text("",485,611,680,20,PINE)
		var active=d.has("task")
		if d.has("paid"):
			para(t[5],485,658,875,80,19,TEA)
			text("已结清",1225,569,154,21,BRONZE)
		else:
			var status="当前计划可完成" if line.task_plan(i) else "需自行调整挂机地点"
			if line.state.focus!=i: status="正在修习记名门派，本门庶务暂停"
			text(status+"    ·    达成后自动入账",485,662,655,19,TEA)
			click("暂停委托" if active else "接取悬赏",1163,572,211,ask.bind("task",i,not active),not active).disabled=not line.commission_ok(i)
	else:
		para("巡山已满 %d 次，执法已满 %d 次。\n任职跨日保留，轮换后各自接续，未接取的时段不会补记。"%[d.patrols,d.inspections],485,570,870,97,21)
	if i!=line.state.focus: click("修习本门",1163,658,211,ask.bind("focus",i,null),true)

func exchange():
	var i=school
	var d=line.row(i)
	var products=line.product_list(i)
	if product not in products: product=products[0]
	common_header(482,258)
	text(S.NAMES[i]+"    ·    "+line.rank_name(i),483,328,487,25)
	var status=text("本门贡献  %d      门望  %d"%[d.credit,d.merit],890,336,478,20,PINE)
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	for j in products.size():
		var key=products[j]
		var label=S.PRODUCTS[key][0]+"  ·  %d"%S.PRODUCTS[key][1]
		click(label,482,406+74*j,263,view_product.bind(key),product==key,null,20)
	var entry=S.PRODUCTS[product]
	if product=="pill": v.treasure("pill_heal_small",769,400,135,BRONZE,content)
	elif product=="stipend": Art.token(v,content,3,766,384,149)
	else: Art.token(v,content,2 if product=="field" else S.BOOKS.find(product),761,384,158)
	text(entry[0],941,400,437,31)
	text("需 %d 贡献     ·     %s起"%[entry[1],S.RANKS[entry[2]]],942,468,417,20,BRONZE)
	para(entry[3],774,538,602,106,20,TEA)
	var lock=line.restriction(i,product)
	if product=="field" and d.field>0:
		ticker=text("",774,666,369,19,PINE)
	elif product in S.BOOKS:
		click("配装预览",773,659,194,Choice.preview_book.bind(self,i))
	elif product=="pill": text("已有 %d 枚"%v.g.item_counts.get("pill_heal_small",0),775,671,305,19,PINE)
	else: text("仅从本门扣除",775,671,311,19,PINE)
	var caption=lock if lock!="" else "兑换"+entry[0]
	click(caption,1040,659,335,ask.bind("purchase",i,product),lock=="").disabled=lock!=""

func view_product(key):
	product=key
	render()

func ask(action,i,value):
	if action=="role" and line.row(i).role==value: return
	Choice.confirm(self,line.order(action,i,value))

func apply(ticket):
	if v.sim.choose_lineage(ticket):
		AudioManager.play_sfx("coin" if ticket.action=="purchase" else "chest")
		if ticket.action=="home":
			tab=0
			school=ticket.id
		if ticket.action=="method": selected=ticket.value
		render()
		v.hud_refresh()
		v.tell(Choice.applied(self,ticket))
		return true
	v.tell("这次变更没有入账，请查看当前条件")
	render()
	return false

func refresh():
	if (line.dirty or last_realm!=v.g.realm) and v.get_child(-1)==v.note:
		render()
		return
	if not is_instance_valid(ticker): return
	var i=school
	var d=line.row(i)
	if tab==3:
		ticker.text="剩余  "+v.time_left(d.field)
	elif tab==2:
		var timer="基础还需 "+v.time_left(S.PERIOD-d.seconds)
		if i==line.state.home and d.role!=0:
			var key="patrol" if d.role==1 else "law"
			timer+="     "+S.ROLES[d.role]+"还需 "+v.time_left(S.SHIFT-d[key])
		ticker.text=timer+("    ·    暂停" if i!=line.state.focus else "")
	elif i==S.FREE:
		ticker.text="距下次行历  "+v.time_left(S.PERIOD-d.seconds) if i==line.state.focus else "约半小时增加一点行历"
	else:
		var mark="修习中" if i==line.state.focus else "进度保留"
		ticker.text=mark+"   ·   门望 %d   贡献 %d   ·   余 %s"%[d.merit,d.credit,v.time_left(S.PERIOD-d.seconds)]
		if line.state.home!=i:
			ticker.text=mark+"    ·    距下次积累还需 "+v.time_left(S.PERIOD-d.seconds)
			if not d.has("registered"): ticker.text="记名可先修习    ·    转正须通过试阵" if not d.has("exam") else "试阵已过    ·    是否拜师由你决定"
	if is_instance_valid(task_label):
		var t=S.TASKS[i]
		task_label.text=t[1]+"    "+(v.time_left(d.progress)+" / 2 小时" if i==1 else "%d / %d %s"%[d.progress,t[3],t[2]])
