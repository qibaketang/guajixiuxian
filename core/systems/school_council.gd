extends RefCounted
## Decisions and invitations live in each school's existing serialised row.
## This service is never ticked. No external office earns a second clock.
const SEAL_MERIT=144
const SEAL_REALM=6
const RENEW_COST=12
const LAND=["白芦渡竹场","山腰泉眼","碎雪桥关舍","北峰鹰道","石笈关石场","星刻旧址"]
const ISSUES=[
	"今年的新竹足够扎两条渡筏。若放它再长一季，林下便能传剑。渡工与教习都在等一句话。",
	"石壁凿开了，第一股活水往哪儿去？山脚药田等着引水，老观主也想在泉边留个静坐的地方。",
	"旧关舍的雪清干净了。纪禾想留间暖屋给赶路人，守关的校尉则来借一处练兵场。",
	"雪后，山鹰又飞回了旧巢。要为它留一座安静的山头，还是点亮隔峰的信楼？",
	"山中开出一批坚石。走商想把最后一段栈道接通，外门教习想重铺登山的长阶。",
	"拓下最后一道星纹，才知道这原是观星台的残图。是先收好旧碑，还是依图复建玉阵？"
]
# Title, local change, reply after approval, and detail after restoration.
const PLANS=[
	["新筏渡乡","扎筏通航，清早多开一班药船。","天才蒙蒙亮，渡工就拿竹篙敲起了岸。头一班船上没坐人，只有两篓还沾着露水的药。","筏上添了挡雨的篷。温芦把船票压在灯座下，送药的人不用买票。"],
	["留林练剑","竹林保留，林间辟出练剑坪。","新竹长到一人高那天，陆檐教的第一剑只削去了一片黄叶。","林中换上软草剑靶。一个孩子练了半日，终于让草尖上的露珠留在原处。"],
	["引泉入田","泉水入渠，山脚药圃全天有水。","最末一畦也听得到水声了。药农将第一束新叶搁在观门外，连门都没有敲。","水车换过轮轴。夜里关掉上渠，泉水会自动分到下田。"],
	["临水听泉","池边添席，路过的人也能坐一坐。","许澄把蒲团搬到水边。一个背药篓的老人坐了许久，说这是他头一回听清这道泉。","檐下挂起避雨的帘子。雨点落在帘外，屋里仍能听见泉声。"],
	["灯下药棚","守桥人轮流照看炉火，为旅人煎药。","纪禾把你的名字写在药箱底。旅人领完最后一包药，便知道该向谁道一声谢。","新砌的双眼灶一边熬药，另一边温着给夜哨的粥。"],
	["雪关练兵","新兵在关舍前练习持盾换防。","雪停前，最后一个新兵也学会了接盾。裴霜准他们头一次独自去桥上换哨。","短枪各按身高截过一回。最矮的少年再也不用垫脚够兵器。"],
	["护鹰旧巢","撤下近峰哨铃，将松枝留给山鹰。","松枝重新压弯了。鹰羽落在旧巢边上，容晏示意你把脚步再放轻些。","巡山的小径绕远了半里。远望台的竹筒里，藏着一根刚褪下的尾羽。"],
	["月下传书","启用隔峰信楼，雪夜也能递送家书。","山腰第一盏灯亮起时，一封压了整冬的家书终于越过了雪岭。","楼顶添了琉璃风罩。风大的夜里，山那一面也看得见回信的灯。"],
	["石栈通行","补齐断栈，让商队少绕一座山。","一只空箩筐被留在栈道尽头。挑山的老人说，终于不必再背两天的干粮。","险处又添一道石栏，扶手上刻着背石人各自的记号。"],
	["背石登阶","重铺长阶，给外门弟子留一段试脚力的路。","石远没让人把长阶凿平。有人在最陡的一级坐下，他便也坐下来等。","两侧放了轻重不同的石锁。这一回，人人都能挑一副合身的担子。"],
	["古碑入廊","将旧碑移至廊下，留拓本供人传阅。","长廊里最矮的一块石头前挤满了人。那行原本模糊的小字，是造船匠的姓名。","新装的窗扇能引斜光。钟素笑道，笔画浅的人也有了出头之日。"],
	["玉阵观星","依星纹复建玉阵，夜间照见归航的路。","浑仪转了半周，星光落在玉盘上，恰好照出百年前的船路。","旧镜重新磨亮。山下船夫记住最亮的两颗星，阴云散去就能认出方向。"]
]
const INVITES=["观竹帖","听泉帖","暖炉帖","鹰羽帖","入关帖","观碑帖"]
const VISITS=[
	"渡工领你看竹筏腹下的绳结。每一道接缝，都留了一指宽的活扣。",
	"许澄移开泉边一块小石。两道泉水在此相遇，却要到山脚才听见第二声回响。",
	"裴霜递来一碗热汤。最后一班车过桥的时辰，仍写在她的旧巡册上。",
	"容晏摊开一幅鹰道图。雪峰以北那一点墨，是山鹰替人找到的避风处。",
	"石远指着旧栈道尽头的一个凹槽。那是当年最后一位背石人歇脚的地方。",
	"钟素翻开还没示人的造船师名录，最末一栏写着一个学徒的乳名。他最后造的船比师父的还大。"
]
const SEAL_WORDS=[
	"「你第一回握剑时，手比这根青竹还紧。今日试试，能否握得再轻些？」",
	"「接过这方印，闲时仍要去听泉。观里再大的事，也别盖过那点水声。」",
	"「你的盾替谁挡过雪，谁就会记得你。往后守桥的名字，由你落笔。」",
	"「楼里的旧信，记得留给迟归的人。这一方印，管不到山鹰的去留。」",
	"「当年我在长阶上等过你。往后在石阶上歇脚的人，就由你来等了。」",
	"「记得给末行的小字留一寸光。拿了这方印，也别只看碑头。」"
]
const EVENTS=["vip","offered","guest","resigned","honor","a","b","renew","seal","retire","entrust"]

static func read(raw):
	if not raw is Dictionary: raw={}
	var out={"policy":-1,"history":[]}
	var tower=raw.get("tower")
	if typeof(tower) in [TYPE_INT,TYPE_FLOAT] and tower>=0 and tower<=3 and tower==int(tower): out.tower=int(tower)
	var route=raw.get("policy")
	if typeof(route) in [TYPE_INT,TYPE_FLOAT] and (route==0 or route==1): out.policy=int(route)
	var log=raw.get("history",[])
	if log is Array:
		for e in log.slice(0,EVENTS.size()):
			if e in EVENTS and e not in out.history: out.history.append(e)
	if out.policy!=-1:
		var id="a" if out.policy==0 else "b"
		if id not in out.history: out.history.append(id)
	else: out.history.erase("renew")
	if raw.get("seat")==true and "guest" in out.history: out.seat=true
	if raw.get("head")==true and "seal" in out.history: out.head=true
	return out

static func plan(i,side):
	return PLANS[i*2+side]

static func story(i):
	return ["w01","w02","w03"][i/2]

static func candidate(line,i):
	if i!=line.state.home or i==line.FREE: return false
	var d=line.row(i)
	return d.rank==4 and d.merit>=SEAL_MERIT and line.g.realm>=SEAL_REALM

static func invited(line,i):
	var d=line.row(i)
	return "offered" in d.court.history or d.has("exam") or d.rank>=3 or (i==2 and line.river.state.has("peril"))

static func can_visit(line,i):
	return line.river.state.has(story(i))

static func record(c,key):
	if key not in c.history: c.history.append(key)

static func leave(line,i):
	if i==line.FREE: return
	var c=line.row(i).court
	if c.has("head"):
		c.erase("head")
		record(c,"entrust")

static func change(line,action,i,value,sim):
	if i==line.FREE: return false
	var d=line.row(i)
	var c=d.court
	var native=i==line.state.home
	match action:
		"vip":
			if native or not can_visit(line,i) or "vip" in c.history: return false
			record(c,"vip")
		"seat":
			if native or not value is bool or c.has("seat")==value: return false
			if value:
				if not invited(line,i): return false
				c.seat=true
				record(c,"guest")
			else:
				c.erase("seat")
				record(c,"resigned")
		"policy":
			if not native or d.rank<4 or typeof(value)!=TYPE_INT or value not in [0,1] or c.policy==value: return false
			c.policy=value
			record(c,"a" if value==0 else "b")
		"renew":
			if not native or d.rank<4 or c.policy<0 or d.credit<RENEW_COST or "renew" in c.history: return false
			d.credit-=RENEW_COST
			record(c,"renew")
		"head":
			if not native or not value is bool or c.has("head")==value: return false
			if value:
				if not candidate(line,i): return false
				c.head=true
				record(c,"seal")
			else:
				c.erase("head")
				record(c,"retire")
		"tower","tower_win":
			if i!=2 or sim==null or sim.lineage!=line: return false
			var tower=load("res://core/systems/bridge_tower.gd")
			if not tower.ready(line): return false
			if action=="tower":
				if c.has("tower"): return false
				c.tower=0
			else:
				if not value is Array or value.size()!=2 or c.get("tower",-1)!=value[0]: return false
				var result=tower.solve(sim,value[0],value[1])
				if not result.get("won",false): return false
				c.tower+=1
		"merit_trial":
			# Validate the saved result against a deterministic replay before entry.
			if sim==null or sim.lineage!=line or typeof(value)!=TYPE_INT or value not in [0,1,2]: return false
			var target="honor" if native else "offered"
			if native and d.rank<3: return false
			if not native and invited(line,i): return false
			if target in c.history: return false
			var report=load("res://core/systems/school_meet.gd").score(sim,i,value)
			if not report.get("won",false): return false
			record(c,target)
		_: return false
	return true
