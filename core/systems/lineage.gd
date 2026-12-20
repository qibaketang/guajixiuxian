extends RefCounted
## A single destination earns each settled second. No wall clock, timers or RNG.
## The order serial only changes on a committed player decision, so an ordinary
## battle ending while the player reads a confirmation never invalidates it.
const Council=preload("res://core/systems/school_council.gd")
const FREE=6
const RANKS=["未入门","外门","内门","亲传","长老"]
const NAMES=["青篁剑门","听泉观","霜桥卫","抱月楼","负岳宗","琢玉院","散修"]
const GUIDES=["陆檐","许澄","裴霜","容晏","石远","钟素"]
const LETTERS=["bamboo","spring","guard","moon","peak","jade"]
const CRAFT=["剑修","静修","守御","追踪","炼体","阵法"]
const METHODS=["折枝","听息","压阵","逐月","背山","解理","自观 · 入静","自观 · 行路"]
const EFFECTS=[
	"每战首次命中，主击额外造成攻击的 18% 伤害。",
	"洞府静修速率提高 5%，秘境不变。",
	"每战首次将跌破四成气血时，这次伤害降低 20%。",
	"敌人气血低于四成后，下一次主击增伤 24%，每战一次。",
	"自动守势的下一回合，受到的伤害降低 8%。",
	"每次守势蓄力后，首次主击无视敌方 12% 防御。",
	"散修时，洞府静修速率提高 3%。",
	"散修时，普通秘境晶石获取加 3 个百分点。"
]
const CATEGORY=["普通宗门","普通宗门","借甲试阵","鹰羽邀帖","石甲试阵","普通宗门"]
const ROLES=["暂不任职","巡山","执法"]
const TASKS=[
	["替渡工清路","幽林普通胜利","场",60,2,"渡工拿新削的竹桨敲了三下船舷，托我向你道一声谢。"],
	["听一夜泉","洞府静修","秒",7200,3,"泉声渐慢，呼气也可以再长一些。你已经学会像水一样等候。"],
	["探明雪线","断魂涧新通关","层",5,4,"桥头巡记添了五行新墨。你走过的旧路，今天已能通车。"]
]
const BOOKS=["school_bamboo","school_spring"]
const TWINS=["weapon_forest","g_qingxin"]
const PRODUCTS={
	"pill":["回气丹",2,1,"本门外门可换。挑战中气血不足四成，回合开始自动服用。"],
	"stipend":["修行补贴",4,1,"收入 50 晶石。每门每卷仅可兑换一回，返宗保留记录。"],
	"field":["聚灵阵",6,2,"四小时有效静修再快 10%。推层、挑战、离门暂停，阵时用完即止。"],
	"school_bamboo":["分竹剑谱",16,2,"功法。与青梢剑同穿，首次蓄势主击增伤 15%。每战触发一次。"],
	"school_spring":["澄潭心经",20,2,"心法。与清心诀同穿，静修速率提高 20%。在穿法宝静修蕴养另加 8 个百分点。"]
}
const PERIOD=1800
const SHIFT=7200
const FIELD=14400
var g
var river
var state: Dictionary
var news=[]
var dirty=false

static func bounded(entry,key,limit=100000000):
	var x=entry.get(key)
	if typeof(x) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(x): return 0
	return clampi(int(x),0,limit)

static func index_of(x,limit,fallback=-1):
	if typeof(x) in [TYPE_INT,TYPE_FLOAT] and is_finite(x) and x>=0 and x<limit and int(x)==x: return int(x)
	return fallback

static func clean_row(raw,index):
	if not raw is Dictionary: raw={}
	var data={"seconds":bounded(raw,"seconds",PERIOD-1),"merit":bounded(raw,"merit"),
		"credit":bounded(raw,"credit"),"rank":bounded(raw,"rank",4),"role":bounded(raw,"role",2),
		"patrol":bounded(raw,"patrol",SHIFT-1),"law":bounded(raw,"law",SHIFT-1),
		"patrols":bounded(raw,"patrols"),"inspections":bounded(raw,"inspections"),
		"field":bounded(raw,"field",FIELD) if index==1 else 0,
		"progress":bounded(raw,"progress",TASKS[index][3]) if index<TASKS.size() else 0}
	for flag in ["registered","exam","task","paid","stipend","book","recommend"]:
		if raw.get(flag) is bool and raw[flag]: data[flag]=true
	if index not in [2,4]: data.erase("registered")
	if index>=TASKS.size() or data.has("paid"): data.erase("task")
	if data.rank>=3: data.recommend=true
	if index<FREE: data.court=Council.read(raw.get("court",{}))
	return data

func init(game,book):
	g=game
	river=book
	var old=g.journey.get("lineage",{})
	if not old is Dictionary: old={}
	state={"version":1,"serial":bounded(old,"serial"),"home":FREE,"focus":FREE,
		"method":-1,"manual":old.get("manual") is bool and old.manual,"rows":[],"letters":[],"builds":{}}
	var rows=old.get("rows",[])
	for i in FREE+1:
		var record=clean_row(rows[i] if rows is Array and i<rows.size() else {},i)
		state.rows.append(record)
		if i<FREE and record.rank>0: state.letters.append(LETTERS[i])
	var h=index_of(old.get("home"),FREE,FREE)
	if h!=FREE and row(h).rank>0:
		state.home=h
		row(h).erase("registered")
	for i in FREE:
		if not Council.candidate(self,i): row(i).court.erase("head")
	var k=index_of(old.get("focus"),FREE+1,state.home)
	state.focus=k if k==state.home or row(k).has("registered") else state.home
	var selected=index_of(old.get("method"),METHODS.size())
	if learned(selected): state.method=selected
	if old.get("builds") is Dictionary:
		for name_text in ["静修","推层","挑战"]:
			var chosen=old.builds.get(name_text)
			if chosen!=null and typeof(chosen) in [TYPE_INT,TYPE_FLOAT] and (chosen==-1 or index_of(chosen,METHODS.size())>=0):
				state.builds[name_text]=int(chosen)
	g.journey.lineage=state
	# No retroactive payment, skill acquisition or promotion on loading an old save.
	news.clear()
	dirty=false

func row(i):
	return state.rows[i]

func rank_name(i):
	if i==FREE: return "行历"
	var data=row(i)
	if i==state.home: return "掌门" if data.court.has("head") else RANKS[data.rank]
	if data.court.has("seat"): return "客卿"
	if "vip" in data.court.history: return "贵宾"
	if data.has("registered"): return "记名"
	return "旧门" if data.rank>0 else "未入门"

func learned(id):
	if id==-1: return true
	if id in [FREE,FREE+1]: return state.home==FREE and row(FREE).merit>=4
	return id>=0 and id<FREE and row(id).rank>=2

static func method_name(id):
	return METHODS[id] if id>=0 and id<METHODS.size() else "未启用"

func usable(id):
	return id==state.home or (id>=0 and id<FREE and row(id).has("registered"))

func eligible(i):
	if not river.school_known(i): return false
	if i==2: return g.realm>=2 and row(i).has("exam")
	if i==4: return g.realm>=3 and row(i).has("exam")
	return true

func can_promote(i):
	if i!=state.home or i==FREE: return false
	var d=row(i)
	return (d.rank==2 and d.merit>=16 and g.realm>=2) or (d.rank==3 and d.merit>=48 and g.realm>=3)

func next_goal(i):
	var d=row(i)
	if i==FREE:
		if d.merit<4: return "行历 %d / 4    ·    可悟自观"%d.merit
		return "已悟自观    ·    可选入静或行路"
	if d.rank<2:
		if d.merit>=4 and i!=state.home: return "正式入门后可升内门"
		return "门望 %d / 4    ·    正式弟子自动升内门"%d.merit
	if d.rank==2: return "门望 %d / 16    ·    筑基可考亲传"%d.merit
	if d.rank==3: return "门望 %d / 48    ·    金丹可考长老"%d.merit
	if d.court.has("head"): return "掌门在任    ·    议事厅可交印"
	if Council.candidate(self,i): return "掌教候选    ·    议事厅可接印"
	return "门望 %d / 144    ·    炼虚可接印"%d.merit

func commission_ok(i):
	if i<0 or i>=TASKS.size() or i!=state.home or row(i).has("paid"): return false
	return i!=2 or g.realm>=2

func task_plan(i):
	if i==1: return g.journey.active==""
	return g.journey.active==("realm_forest" if i==0 else "realm_ravine")

func promotion(i):
	var data=row(i)
	if i!=state.home or data.rank!=1 or data.merit<4: return false
	data.rank=2
	if state.method<0 and not state.manual: state.method=i
	news.append("升为内门，习得「"+METHODS[i]+"」")
	dirty=true
	return true

func settle_task(i,amount):
	var d=row(i)
	if amount<=0 or not d.has("task") or d.has("paid"): return
	var t=TASKS[i]
	d.progress=mini(t[3],d.progress+amount)
	if d.progress<t[3]: return
	d.erase("task")
	d.paid=true
	d.credit+=t[4]
	news.append("「"+t[0]+"」完成，贡献 +%d"%t[4])
	dirty=true

func victory(location,new_layers):
	var i=state.home
	if i!=state.focus or i not in [0,2] or not row(i).has("task"): return
	if i==0 and location=="realm_forest": settle_task(i,1)
	elif i==2 and location=="realm_ravine": settle_task(i,new_layers)

func ticking_field():
	return state.home==1 and row(1).field>0

static func cave_factor(method):
	return 1.05 if method==1 else (1.03 if method==FREE else 1.)

func sitting(method):
	return cave_factor(method)*(1.10 if ticking_field() else 1.)

# Called once AFTER an eligible second was simulated. The second completing
# a threshold uses the previous rate. The following second uses the new one.
func tick(cave):
	var changed=false
	var i=state.focus
	var d=state.rows[i]
	d.seconds+=1
	if d.seconds>=PERIOD:
		d.seconds-=PERIOD
		d.merit+=1
		dirty=true
		if i==FREE:
			if d.merit==4: news.append("行历已满四点，可选「自观」")
		else:
			d.credit+=1
			if promotion(i): changed=true
			if d.merit in [16,48] and can_promote(i): news.append("可考"+RANKS[d.rank+1])
	if cave and ticking_field():
		var home=row(1)
		home.field-=1
		if home.field==0:
			news.append("聚灵阵已尽，恢复原速")
			changed=true
			dirty=true
	if i!=FREE and i==state.home:
		if d.role!=0:
			var key="patrol" if d.role==1 else "law"
			d[key]+=1
			if d[key]>=SHIFT:
				d[key]-=SHIFT
				if d.role==1:
					g.add_crystal(20)
					d.patrols+=1
				else:
					d.credit+=1
					d.inspections+=1
				dirty=true
		if i==1 and cave and d.has("task"): settle_task(i,1)
	return changed

func snapshot():
	var i=state.focus
	var d=row(i)
	return {"focus":i,"credit":d.credit,"merit":d.merit,"rank":d.rank,"patrols":d.patrols,
		"extra":d.inspections,"paid":d.has("paid"),"field":row(1).field,"promotion":can_promote(i)}

func receipt(before):
	var after=snapshot()
	var i=after.focus
	var earned=after.merit-before.merit
	var coins=(after.patrols-before.patrols)*20
	var duty=after.extra-before.extra
	var task=after.paid and not before.paid
	var bonus=TASKS[i][4] if i<TASKS.size() and task else 0
	var advances=after.rank>before.rank
	var ready=after.promotion and not before.promotion
	var used=before.field-after.field
	var lines=[]
	if earned or after.credit>before.credit:
		if i==FREE: lines.append("散修行历 +%d"%earned)
		else: lines.append("%s  门望 +%d  贡献 +%d"%[NAMES[i],earned,after.credit-before.credit])
	if advances: lines.append("升内门，悟"+METHODS[i])
	if ready: lines.append("可考"+RANKS[after.rank+1])
	if coins: lines.append("巡山 +%d 晶石"%coins)
	if duty or bonus:
		var source=[]
		if duty: source.append("执法 %d"%duty)
		if bonus: source.append("悬赏 %d"%bonus)
		lines[0]+="（含"+"、".join(source)+"）"
	if used: lines.append("阵时消耗 %d 分 %d 秒"%[int(used/60),used%60])
	if i==FREE and before.merit<4 and after.merit>=4: lines.append("可选自观")
	return {"line":"  ·  ".join(lines),"coins":coins,"duty":duty,"task":bonus,"field":used,
		"merit":earned,"credit":after.credit-before.credit,"rank":after.rank,"focus":i}

func product_list(i):
	var products=["pill","stipend"]
	if i<BOOKS.size() and i>=0: products.append(BOOKS[i])
	if i==1: products.append("field")
	return products

func has_book(i):
	if i<0 or i>=BOOKS.size(): return false
	if row(i).has("book"): return true
	for item in g.gears:
		if item.template==BOOKS[i]: return true
	return false

func restriction(i,key):
	if i<0 or i>=FREE or key not in product_list(i): return "本门没有此物"
	if i!=state.home: return "须为本门正式弟子"
	var p=PRODUCTS[key]
	var d=row(i)
	if d.rank<p[2]: return "须为本门"+RANKS[p[2]]
	if key=="field" and d.field>0: return "阵法生效中"
	if key=="stipend" and d.has("stipend"): return "已领过补贴"
	if key in BOOKS and has_book(i): return "已收入行囊"
	if d.credit<p[1]: return "还差 %d 贡献"%(p[1]-d.credit)
	return ""

func obtain(i,key):
	if restriction(i,key)!="": return false
	var d=row(i)
	d.credit-=PRODUCTS[key][1]
	match key:
		"pill": g.add_item("pill_heal_small")
		"stipend":
			g.add_crystal(50)
			d.stipend=true
		"field": d.field=FIELD
		_:
			d.book=true
			g.gears.append({"uid":g.gear_seq,"template":key,"quality":2,"refine":0,"copies":0,"nurture":0,"spirit":0})
			g.gear_seq+=1
	return true

func order(action,id,value=null):
	return {"serial":state.serial,"action":action,"id":id,"value":value}

func take_order(ticket,sim=null):
	if not g.has_save or g.journey.trial!="" or not ticket is Dictionary or ticket.get("serial")!=state.serial: return false
	var i=index_of(ticket.get("id"),FREE+1)
	if i<0 or (i!=FREE and not river.school_known(i)): return false
	var before=state.duplicate(true)
	var coins=g.crystal
	var bag=g.item_counts.duplicate()
	var seq=g.gear_seq
	var count=g.gears.size()
	if not change(ticket.get("action"),i,ticket.get("value"),sim): return false
	state.serial+=1
	if g.autosave():
		if g.gears.size()!=count: EventBus.gear_changed.emit()
		dirty=true
		return true
	state.clear()
	state.merge(before)
	g.crystal=coins
	g.item_counts.clear()
	g.item_counts.merge(bag)
	g.gear_seq=seq
	g.gears.resize(count)
	return false

func change(action,i,value,sim=null):
	var d=row(i)
	var h=state.home
	match action:
		"home":
			if i==h or (i!=FREE and not eligible(i)): return false
			Council.leave(self,h)
			state.home=i
			state.focus=i
			if i!=FREE:
				if state.method>=FREE: state.method=-1
				d.erase("registered")
				d.rank=maxi(1,d.rank)
				if LETTERS[i] not in state.letters: state.letters.append(LETTERS[i])
				promotion(i)
		"register":
			if i not in [2,4] or i==h or d.has("registered"): return false
			d.registered=true
		"withdraw":
			if not d.has("registered"): return false
			d.erase("registered")
			if state.focus==i: state.focus=h
		"entrance":
			if i not in [2,4] or d.has("exam") or i==h or not value is bool or not value: return false
			d.exam=true
		"promote":
			if not can_promote(i) or value!=d.rank+1: return false
			d.rank+=1
			if d.rank==3: d.recommend=true
		"focus":
			if not usable(i) or i==state.focus: return false
			state.focus=i
		"method":
			if typeof(value)!=TYPE_INT or not learned(value) or (value==state.method and state.manual): return false
			state.method=value
			state.manual=true
		"role":
			if i!=h or h==FREE or value not in [0,1,2] or d.role==value: return false
			d.role=value
		"task":
			if not commission_ok(i) or not value is bool or d.has("task")==value: return false
			if value: d.task=true
			else: d.erase("task")
		"purchase":
			if not obtain(i,value): return false
		_: return Council.change(self,action,i,value,sim)
	return true
