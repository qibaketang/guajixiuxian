extends Control
## All pages of a chapter share one modal and a single, uncommitted preview.
const Rules=preload("res://core/systems/lineage.gd")
const C=preload("res://core/systems/school_council.gd")
const Tower=preload("res://core/systems/bridge_tower.gd")
const Meet=preload("res://core/systems/school_meet.gd")
const Art=preload("res://ui/world_art.gd")
const Style=preload("res://ui/ink_theme.gd")
const INK=Style.INK
const PINE=Style.PINE
const TEA=Style.TEA
const BRONZE=Style.BRONZE
const VIEWS=["往来","会武","议事","掌印","旧事"]
const TITLES={"vip":"贵宾来访","offered":"客卿邀书","guest":"受任客卿","resigned":"辞去客席","honor":"会武题名","renew":"修缮产业","seal":"接掌师门","retire":"交还掌印","entrust":"托付山门"}
const PLATES=[
	"res://assets/art/world/songling_v12.png",
	"res://assets/art/world/tingxue_v12.png",
	"res://assets/art/world/yanshan_v12.png"
]
var v
var line
var school
var d
var court
var mine
var shade
var paper
var tab=0
var preview=0
var ticket={}
var report={}
var selection=0
var stage=0
var tower_choice=0
var mark=""
var book_page=0
var source=""
var banner=""
var old_role=""
var old_credit=0
var old_realm=0

static func open(view,i,start=-1):
	if view.sim.r.trial!="" or view.get_child(-1)!=view.note or not view.sim.river.school_known(i): return
	var cover=view.modal()
	var hall=view.put(load("res://ui/council_hall.gd").new(),0,0,1600,900,cover)
	hall.setup(view,cover,i,start)

func setup(view,bg,i,start):
	v=view
	shade=bg
	line=v.sim.lineage
	school=i
	d=line.row(i)
	court=d.court
	mine=i==line.state.home
	source=v.page
	if source=="世界":
		var atlas=v.atlas
		var prior=atlas.selected
		shade.tree_exited.connect(func():
			if is_instance_valid(atlas) and atlas.is_inside_tree() and atlas.selected==prior: atlas.show_site(prior),CONNECT_DEFERRED)
	preview=maxi(0,court.policy)
	tab=start
	stage=mini(2,court.get("tower",0))
	if tab<0:
		tab=0
		if mine:
			if d.rank>=4: tab=2
			else: tab=1
	if not court.history.is_empty(): mark=court.history[-1]
	build()

func _process(_delta):
	if not is_instance_valid(v) or not ticket.is_empty(): return
	if v.g.realm!=old_realm or old_credit!=d.credit or old_role!=line.rank_name(school):
		build()

func text(s,x,y,w,sz=21,color=INK):
	return v.txt(s,x,y,w,sz,color,paper)

func para(s,x,y,w,h,sz=21,color=TEA):
	return Art.wrap(v,paper,s,x,y,w,h,sz,color)

func button(s,x,y,w,fn,selected=false,sz=20):
	var b=v.btn(s,x,y,w,fn,selected,paper)
	b.add_theme_font_size_override("font_size",sz)
	return b

func dismiss():
	shade.queue_free()

func flip(k):
	tab=k
	report={}
	ticket={}
	banner=""
	book_page=0
	if tab==4 and not court.history.is_empty(): mark=court.history[-1]
	preview=maxi(0,court.policy)
	build()

func build():
	if is_instance_valid(paper):
		remove_child(paper)
		paper.queue_free()
	old_role=line.rank_name(school)
	old_realm=v.g.realm
	old_credit=d.credit
	paper=v.paper(89,54,1422,792,true,self)
	paper.scenery=false
	text(Rules.NAMES[school],46,27,236,34)
	var role=old_role if old_role!="未入门" else "来客"
	text("议事厅   /   "+role,264,42,354,21,PINE)
	button({"世界":"返回舆图","宗门":"返回山门","坊市":"返回坊市"}[source],1205,28,172,dismiss)
	v.ribbon(44,101,1330,paper)
	for k in VIEWS.size():
		var b=button(VIEWS[k],46+144*k,126,132,flip.bind(k),k==tab,21)
		b.disabled=not ticket.is_empty()
	if school==Tower.HOME:
		button("试炼塔",766,126,148,flip.bind(5),tab==5).disabled=not ticket.is_empty()
	var note="门望 %d    ·    贡献 %d"%[d.merit,d.credit] if mine else "来往不改变宗籍与修习去处"
	var status=text(banner if banner!="" else note,927,139,442,20,BRONZE if banner=="" else PINE)
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	if not ticket.is_empty():
		confirm()
		return
	match tab:
		0: visitors()
		1: contest()
		2: decisions()
		3: succession()
		4: archive()
		5: tower()

func painting(side,caption,subtitle=""):
	var tex=Art.piece(load(PLATES[school/2]),2*(school%2)+side)
	var framed=Art.image(v,paper,tex,51,214,706,397)
	v.ornament(0,0,706,397,Art.shade,framed)
	v.outline(v.txt(caption,24,333,467,26,Style.WHITE,framed),3)
	if subtitle!="":
		var s=v.outline(v.txt(subtitle,409,341,273,19,Style.GOLD,framed),3)
		s.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT

func guide(title,body):
	text(title,800,219,547,30,INK)
	para(body,802,282,546,141,22,TEA)
	v.ribbon(799,428,557,paper)

func select_stage(id):
	stage=id
	tower_choice=0
	report={}
	banner=""
	build()

func select_kit(id):
	tower_choice=id
	report={}
	banner=""
	build()

func start_tower():
	if not v.sim.choose_lineage(line.order("tower",school)): return
	stage=0
	banner="试炼塔已开启    ·    可反复推演"
	update_source()
	build()

func test_kit():
	report=Tower.play(v.sim,stage,tower_choice)
	if report.is_empty(): return
	if report.first:
		AudioManager.play_sfx("chest")
		banner="全塔已通    ·    可随时重试" if stage==2 else "首次通过    ·    下一层已开放"
	else:
		AudioManager.play_sfx("tap")
		banner="已通过    ·    重试不重复题名" if report.won else "可以更换借装再试"
	update_source()
	build()

func tower():
	if school!=Tower.HOME: return
	if not court.has("tower"):
		painting(1,"雪关试炼塔","裴霜监试")
		guide("雪夜守桥","「药车要走七步，铁闸只开一瞬。若我只能借你一枚法印，你会带哪一枚上桥？」")
		para("三层推演，借用固定装备。选好即自动打完七回合，失败可以重试，不扣丹药、贡献或挑战次数，也没有秘藏掉落。",803,462,544,152,21,INK)
		var ok=Tower.ready(line)
		para("已经过试阵或获邀，免费开启。" if ok else "可在山门通过入门试阵，或在会武中取得邀书。无需拜师。",54,649,680,102,20,PINE)
		button("开启试炼塔" if ok else "去会武",967,652,379,start_tower if ok else flip.bind(1),true)
		return
	var cleared=court.tower
	for i in 3:
		var label=Tower.TITLES[i]+(" · 过" if cleared>i else "")
		var b=button(label,48+229*i,220,218,select_stage.bind(i),i==stage,19)
		b.disabled=cleared<i
		b.tooltip_text="通过上一层开启" if b.disabled else ("已通过，随时重试" if cleared>i else "当前试题")
	para(Tower.STORIES[stage],53,304,671,139,23,INK)
	for i in 3:
		var name_text=Tower.CHOICES[stage][i]
		button(name_text,49+i*228,452,214,select_kit.bind(i),i==tower_choice,21)
	var item=Tower.IDS[stage][tower_choice]
	var tip=Rules.EFFECTS[item] if stage==0 else v.sim.Temper.title(item)+"    ·    "+v.sim.Temper.EFFECTS[item][1]
	para(tip,55,533,658,101,20,PINE)
	button("再试一次" if not report.is_empty() else "推演七回合",48,666,270,test_kit,true)
	if cleared>stage and stage<2:
		button("下一层",334,666,209,select_stage.bind(stage+1))
	text("通过 %d / 3"%cleared,576,680,166,19,BRONZE)
	if report.is_empty():
		var tex=Art.piece(load(PLATES[1]),stage%2)
		var picture=Art.image(v,paper,tex,774,219,589,332)
		v.ornament(0,0,589,332,Art.shade,picture)
		v.outline(v.txt("霜桥卫    /    试炼塔",22,273,504,23,Style.WHITE,picture),3)
		var hint="借装固定气血上限 1000。第 3、6 回合自动守势。"
		hint+="零星法宝在第五回合发动。" if stage else "狼王会追击气血不足 400 的对手。"
		para(hint,776,592,579,136,21,PINE)
		return
	var result=("主击 " if stage==1 else "余血 ")+str(report.score)
	text(("通过" if report.won else "未通过")+"    ·    "+result,770,216,582,26,PINE if report.won else Style.SEAL)
	v.ribbon(771,273,589,paper)
	for j in 4: text(["回合","我方出招","回合末气血","要点"][j],776+143*j,289,140,18,BRONZE)
	for j in report.rows.size():
		var row=report.rows[j]
		for col in 4:
			text(str(row[col]),776+143*col,329+35*j,143,20,PINE if col==3 else INK)
	v.ribbon(774,597,584,paper)
	para("裴霜批注    "+report.note,780,619,574,133,21,PINE)

func visitors():
	var s=line.river.state
	var vip="vip" in court.history
	var seat=court.has("seat")
	var offer=C.invited(line,school)
	Art.portrait(v,paper,Art.SCHOOL_FACES[school],53,215,391,516,Rules.GUIDES[school],Rules.CRAFT[school])
	text("一席清谈",485,217,473,33)
	var titles=[]
	if vip: titles.append("贵宾")
	if seat: titles.append("客卿")
	if d.has("registered"): titles.append("记名")
	var active="、".join(titles) if not titles.is_empty() else "初来访学"
	if mine: active="本门"+old_role+("  ·  来往留档" if not titles.is_empty() else "")
	var badge=text(active,925,230,435,21,PINE)
	badge.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	v.ribbon(482,284,886,paper)
	var owner=Rules.GUIDES[school]
	text(C.INVITES[school]+"    /    "+owner,487,309,588,25,PINE)
	var clue=["白芦渡的旧信","碎雪桥的药车","石笈关的古碑"][school/2]
	var message="在「案上来信」中读到"+clue+"并回信后，可以再来赴约。两种回信都能结识故人。"
	var label="静候来信"
	if C.can_visit(line,school):
		message="「"+clue+"，承蒙相助。得空来坐坐？我有一件小东西，想单独给你看。」"
		label="赴约"
		if school==5 and s.get("w03")=="paving":
			message="钟素留下一张软纸。石料既然用来垫桥，趁墨没干，去替她补拓最后几行，便能一同观碑。"
			label="补拓残铭"
	if mine: message="本门弟子可直接与师长往来。外门旧交都记在「旧事」，离门后原有待遇仍在。"
	if vip: message=C.VISITS[school]
	para(message,489,366,618,115,21)
	var first=button("本门" if mine else ("已赴约" if vip else label),1131,380,222,ask.bind("vip",null),not vip and not mine and C.can_visit(line,school))
	first.disabled=mine or vip or not C.can_visit(line,school)
	v.ribbon(483,502,885,paper)
	text("客卿邀书",487,534,416,25,PINE)
	var intro="可在「会武」选借装或用自己的搭配。达标可获邀书，接受前一直为你留席。"
	if offer: intro="「愿请道友为后学讲一堂"+Meet.TITLES[school]+"。来去听凭心意，客席不必日日到场。」"
	if seat: intro="已受邀旁听，可阅会武批注。辞任只影响本席，记名、贵宾和他门来往都会保留。"
	if mine: intro="本门亲传可会武题名，长老可主持议事。入门前的客席只留于来往记录。"
	para(intro,487,591,618,128,21)
	if mine or not offer:
		button("去会武",1131,607,222,flip.bind(1))
	else:
		button("辞去客席" if seat else "接受邀书",1131,607,222,ask.bind("seat",not seat),not seat)
	if vip and not mine: text("本地坊市可重读此帖",488,704,595,18,BRONZE)

func contest():
	var native=mine and d.rank>=3
	var heading="亲传会武" if native else ("本门试演" if mine else "客卿试演")
	var outcome="亲传可在本门题名。现在先试两套借装。"
	if native: outcome="题名已留在师门。重试不会重复记名。" if "honor" in court.history else "首次达标时，自动记入本门会武题名。"
	if not mine: outcome="已有客卿邀书，可在「往来」查看。" if C.invited(line,school) else "首次达标可获客卿邀书。是否赴任由你决定。"
	text(Meet.TITLES[school],52,215,510,34)
	text(heading,530,231,226,20,BRONZE)
	para(Meet.GOALS[school],54,285,697,63,25,PINE)
	for j in 3:
		var name_text="借装 · "+Meet.SETS[school][j] if j<2 else "当前搭配"
		button(name_text,53+j*230,362,215,select_build.bind(j),selection==j)
	var hint="借用同一套练功装，比较两种出招。固定先手和掷骰顺序，不使用回气丹。"
	if selection==2: hint="以当前属性、传承和器性单独演练。固定先手与掷骰顺序，不改动正在进行的战斗。"
	if school==1: hint="以每秒一点为原速，对照一刻钟。当前搭配会按此刻有效的静修倍率演算，不消耗阵时。"
	para(hint,56,457,671,109,21)
	para(outcome,56,566,674,87,20,BRONZE)
	button("再试一次" if not report.is_empty() else "开始演练",52,666,302,play,true,22)
	button("看往来" if not mine else "看旧事",372,666,261,flip.bind(0 if not mine else 4))
	if report.is_empty():
		var tex=Art.piece(load(PLATES[school/2]),2*(school%2)+1)
		var picture=Art.image(v,paper,tex,773,219,589,335)
		v.ornament(0,0,589,335,Art.shade,picture)
		v.outline(v.txt(Meet.GUIDES[school],22,273,506,24,Style.WHITE,picture),3)
		para("可随时重试，不耗挑战次数、贡献和丹药。\n静修或普通推层照常继续。",779,601,575,115,21,PINE)
		return
	var title="达标" if report.won else "稍欠火候"
	text(title+"    /    "+report.name,771,217,382,27,INK)
	var result=text(report.result,1124,218,233,25,PINE)
	result.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	v.ribbon(774,276,584,paper)
	for r in report.rows.size():
		var row=report.rows[r]
		for col in 3: text(row[col],779+[0,146,366][col],299+r*40,[137,213,225][col],20,INK if col else BRONZE)
	if report.rows.size()<=3:
		text("同题对照   ·   "+Meet.GUIDES[school],777,431,524,20,BRONZE)
		for j in 2:
			var compare=Meet.score(v.sim,school,j)
			var y=484+j*46
			text("借装 · "+compare.name,779,y,207,19)
			text(compare.result,1003,y,180,20,PINE)
			text("达标" if compare.won else "未达标",1215,y,135,19,PINE if compare.won else TEA)
	v.ribbon(774,597,584,paper)
	para(Rules.GUIDES[school]+"批注    "+report.advice,779,624,581,116,21,PINE)

func select_build(j):
	selection=j
	report={}
	banner=""
	build()

func play():
	report=Meet.attempt(v.sim,school,selection)
	if report.is_empty(): return
	banner="练习结束    ·    可换装重试"
	if report.recorded: banner="本门会武题名" if mine else "已收到客卿邀书"
	AudioManager.play_sfx("tap")
	update_source()
	build()

func change_side(k):
	preview=k
	banner=""
	build()

func decisions():
	var side=preview
	var live=side==court.policy
	var plan=C.plan(school,side)
	var can=mine and d.rank>=4
	var restored="renew" in court.history
	painting(side,plan[0],"已实行" if live else "试看")
	for k in 2:
		button(C.plan(school,k)[0]+(" · 现行" if k==court.policy else ""),51+k*361,658,345,change_side.bind(k),side==k,21)
	guide(C.LAND[school],C.ISSUES[school])
	text("地方回音" if live else "若定此议",801,452,545,23,PINE)
	para(plan[3] if live and restored else (plan[2] if live else plan[1]),803,504,550,136,21,INK)
	if not can:
		var limit="只有本门长老可以定议。可先试看两种去处。"
		if not mine and court.has("seat"): limit="客卿旁听    ·    由本门长老主持，不扣贡献。"
		para(limit,803,657,541,78,20,TEA)
	elif live and restored:
		para("本门已修缮。改议免费，旧事仍可回看。",803,663,548,76,20,PINE)
	elif live:
		text("修缮只付一次",803,668,252,20,TEA)
		var b=button("修缮 · 12 贡献" if d.credit>=12 else "还差 %d 贡献"%(12-d.credit),1054,658,299,ask.bind("renew",null))
		b.disabled=d.credit<12
	else:
		text("免费    ·    可改议",803,667,270,20,BRONZE)
		button("改议" if court.policy!=-1 else "定议",1085,658,270,ask.bind("policy",side),true)

func succession():
	Art.portrait(v,paper,Art.SCHOOL_FACES[school],53,215,391,516,Rules.GUIDES[school],Rules.CRAFT[school])
	var head=court.has("head")
	var eligible=C.candidate(line,school)
	text("掌门在任" if head else ("掌教候选" if eligible else "山门传印"),486,224,511,34)
	Art.token(v,paper,3,1153,206,188)
	para(C.SEAL_WORDS[school],488,306,661,124,23,INK)
	v.ribbon(484,452,891,paper)
	text("本门长老    ·    门望 144    ·    炼虚一层",489,486,833,24,PINE)
	text("当前    "+old_role+"    ·    门望 %d    ·    "%d.merit+v.g.get_realm_text(),490,547,848,20,TEA)
	var note="达到条件后仍由你亲自接印。"
	if "entrust" in court.history: note="门人保管过掌门印，旧决议一直有效。"
	if head: note="请辞后保留长老身份和接印资格。"
	para(note,489,666,518,78,20,TEA)
	var label="请辞交印" if head else ("接掌山门" if eligible else "条件未齐")
	button(label,1053,663,294,ask.bind("head",not head),eligible and not head).disabled=not eligible and not head

func archive_title(k):
	if k in ["a","b"]: return C.plan(school,0 if k=="a" else 1)[0]
	return TITLES.get(k,"")

func archive():
	var side=maxi(0,court.policy)
	if mark in ["a","b"]: side=0 if mark=="a" else 1
	painting(side,archive_title(mark) if mark!="" else C.LAND[school],"师门长卷")
	var items=court.history.duplicate()
	items.reverse()
	var total=ceili(items.size()/6.)
	text("旧事    /    "+Rules.NAMES[school],799,216,431,26)
	if items.is_empty():
		para("来往、会武和议事之后，初次经历会留在这里。离门仍可回看。",803,302,541,166,22)
		return
	if total>1: button("翻页 %d/%d"%[book_page+1,total],1180,207,174,next_page)
	for j in mini(6,items.size()-book_page*6):
		var k=items[j+book_page*6]
		button(archive_title(k),802+(j%2)*282,299+int(j/2)*87,268,read_event.bind(k),k==mark)
	v.ribbon(801,561,550,paper)
	para("只收录每一件事的初次经历。重读不会改动当前决议、宗籍和修习。",803,598,542,112,20)
	var lines={"vip":C.VISITS[school],"offered":"「来去听凭心意，客席不必日日到场。」一封请你讲学的邀书，还压在案边。",
		"guest":"山门添过一把你的椅子。门内的长老议事时，曾请你坐在一旁。","resigned":"那日辞去客席，旧识把你送到山门外。别门的约定仍算数。",
		"honor":Meet.TITLES[school]+"    ·    "+Meet.COMMENTS[school][1],"renew":C.plan(school,side)[3],
		"seal":C.SEAL_WORDS[school],"retire":"掌印交还师门。席前的茶仍是热的，长老的位置一直为你留着。",
		"entrust":"门人接过印匣，代为看管山门。议事簿仍留在原处，等你回来翻读。"}
	var story=C.plan(school,side)[2] if mark in ["a","b"] else lines.get(mark,"")
	para(story,54,639,698,121,21,INK)

func next_page():
	book_page=(book_page+1)%ceili(court.history.size()/6.)
	mark=court.history[-1-book_page*6]
	build()

func read_event(k):
	mark=k
	build()

func ask(action,value):
	ticket=line.order(action,school,value)
	banner=""
	build()

func confirm():
	var act=ticket.action
	var value=ticket.value
	var target=preview if act=="policy" else maxi(0,court.policy)
	var plan=C.plan(school,target)
	var title=""
	var note=""
	var yes=""
	match act:
		"vip":
			title=C.INVITES[school]
			note="接受贵宾礼，留下一段地方见闻。原有来信和修习去处都会保留。"
			yes="确认赴约"
		"seat":
			title="受任客卿" if value else "辞去客席"
			note="可以旁听与试演，不会取得正式宗籍、核心传承或议事权。" if value else "本门贵宾待遇与其他宗门的席位不变。日后可凭邀书重新赴任。"
			yes="确认受任" if value else "确认辞任"
		"policy":
			title=plan[0]
			note=plan[1]+"\n只更改本门的地方风物。旧决定仍在长卷中，改议不扣贡献。"
			yes="确认改议" if court.policy!=-1 else "确认定议"
		"renew":
			title="修缮"+C.LAND[school]
			note="本门贡献  %d → %d。\n修缮完成后增加地方回音，改议保留修缮，不增加修行收益。"%[d.credit,d.credit-C.RENEW_COST]
			yes="确认修缮"
		"head":
			title="接掌"+Rules.NAMES[school] if value else "请辞交印"
			note="接任后称为掌门。离门即由门人代管，不额外积累门望。回门时自行决定是否再接印。" if value else "交还掌印，继续担任长老。接印资格、旧决议与产业修缮全部保留。"
			yes="确认接印" if value else "确认交印"
	painting(target,title,"待确认")
	guide(title,note)
	para("打坐或推层照常继续。",805,490,552,91,21,PINE)
	button("再想想",803,655,230,cancel)
	button(yes,1056,655,298,commit,true)

func cancel():
	ticket={}
	build()

func update_source():
	if is_instance_valid(v.hall): v.hall.render()
	if is_instance_valid(v.village): v.village.build()
	if source!="世界": v.hud_refresh()

func commit():
	if ticket.is_empty(): return
	var t=ticket
	ticket={}
	if v.sim.choose_lineage(t):
		banner="已记入"+Rules.NAMES[school]+"长卷"
		AudioManager.play_sfx("chest")
		update_source()
	else: banner="未变更，请核对当前条件"
	d=line.row(school)
	court=d.court
	build()
