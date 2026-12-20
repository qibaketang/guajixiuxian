extends RefCounted
## Fixed initiative, practice equipment and dummy. Uses the same action and
## stance functions as ordinary combat but never advances the player's clock.
const Drill=preload("res://core/systems/school_drill.gd")
const Rules=preload("res://core/systems/lineage.gd")
const TITLES=["竹影先声","听泉一刻","桥头换防","月落之前","石阶七步","一隙破石"]
const GOALS=["首击伤害至少 330","一刻吐纳达到原速的 105%","第六回合余血至少 37%","五回合内击破 865 气血","第七回合余血至少 22%","第四回合伤害至少 200"]
const SETS=[["折枝","逐影"],["听息","行路"],["逐月","压阵"],["逐月","背山"],["背山","折枝"],["逐月","解理"]]
const COMMENTS=[
	["剑尖尚未过竹节。试试把追击放在第一剑上。","竹叶未落，第二剑已至。把力气放在开场，能省下一整回合。"],
	["行路长于寻财，静坐时还得听一听呼吸。","一呼一吸都稳了，泉边的日影才走过一刻。"],
	["最后一击跌破四成，试试在血线临界时接盾。","第六回合守势已起。盾牌晚举一瞬，身后的车也能过桥。"],
	["木人只剩最后一线。等它气血低于四成再追击。","月落前收招。你把最重的一剑留给了最虚的一刻。"],
	["石阶长，不妨把力气留给每次守势之后。","七步已尽，肩上的石头还稳稳当当。"],
	["等过守势再看，厚甲上也有一道窄缝。","蓄势之后那一点锋芒，正好入了石缝。"]
]
const LIMITS=[1,3,6,5,7,4]
const TARGETS=[330,105,37,865,22,200]
const GUIDES=["先手出剑","一刻等时","六轮守桥","五轮收势","七轮负重","蓄势一击"]

static func score(sim,i,choice):
	if sim==null or sim.r.trial!="" or i<0 or i>=Rules.FREE or choice not in [0,1,2] or not sim.river.school_known(i): return {}
	var loan=choice!=2
	var rows=[]
	var val=0
	var stopped=0
	var unit=""
	if i==1:
		var ratio=(Rules.cave_factor(1) if choice==0 else 1.) if loan else sim.sitting_rate/maxf(.000001,sim.gain)
		for elapsed in [5,10,15]:
			rows.append(["%d 分"%elapsed,"原速 %d"%(elapsed*60),"吐纳 %d"%roundi(elapsed*60*ratio)])
		val=ratio*100.
		unit="%"
	else:
		var dummy=Drill.clone(sim,loan)
		var method=sim.lineage.state.method
		if loan:
			var name_text=SETS[i][choice]
			method=Rules.METHODS.find(name_text)
			dummy.chase=name_text=="逐影"
		var force=[70,0,160,100,165,75][i]
		var m=Drill.encounter(dummy,method,force,150 if i==5 else 60)
		if not loan: dummy.Temper.start(m,sim.forge.state.active)
		if i==3:
			m.foe.max=865.
			m.hp=865.
		for t in LIMITS[i]:
			var round_=Drill.do_round(dummy,m)
			rows.append(["第 %d 回"%(t+1),("守势" if round_.guard else "出招 %d"%round_.damage),"余血 %d"%round_.health])
			if i==3: m.hp-=round_.damage
			if not round_.alive:
				stopped=t+1
				break
			match i:
				0,5: val=round_.damage
				2,4:
					val=m.life*100./dummy.g.hp_max
					unit="%"
				3: val=mini(865,roundi(865.-m.hp))
			if i==3 and m.hp<=0: break
	var won=not stopped and val+0.000001>=TARGETS[i]
	var message=COMMENTS[i][int(won)]
	if stopped: message="第 %d 回合气血耗尽。可换一套借装，或提高防御再试。"%stopped
	var display=("%.2f"%val).trim_suffix(".00")+unit
	return {"won":won,"rows":rows,"result":display,"advice":message,"choice":choice,"school":i,
		"name":SETS[i][choice] if loan else "当前搭配"}

static func attempt(sim,i,choice):
	var report=score(sim,i,choice)
	if report.is_empty(): return {}
	var line=sim.lineage
	var d=line.row(i)
	report.recorded=false
	if report.won and (i!=line.state.home or d.rank>=3):
		report.recorded=sim.choose_lineage(line.order("merit_trial",i,choice))
	return report
