extends RefCounted
## Three fixed problems with zero real-time, consumable or trial cost.
const Drill=preload("res://core/systems/school_drill.gd")
const Temper=preload("res://core/systems/artifact_temper.gd")
const HOME=2
const TITLES=["一 · 药车过桥","二 · 一击开关","三 · 守住雪夜"]
const STORIES=[
	"药车已经上桥。你有 790 气血，狼王会追击气血不足四成的人。选一种门法，活过第七回合。",
	"铁闸只在守势后露出缝隙。选择一枚零星法宝，第七回合一次主击至少打出 220 伤害。",
	"药车还差七步。狼王会追击气血不足四成的人。选一枚零星法宝，结束时至少留下 300 气血。"
]
const CHOICES=[["折枝","压阵","解理"],["镇岳印","蛇王印","赤羽印"],["银狼印","玄潮印","磐岩印"]]
const IDS=[ [0,2,5], ["artifact_trial_mountain","artifact_trial_forest","artifact_volcano"], ["artifact_ravine","artifact_abyss","artifact_mountain"] ]
const COMMENTS=[
	["出招再快，也挡不住狼王看到你露出的破绽。","第四回合还在四成以上，狼王就迟一拍。末了一口气也是一条命。","守桥先护住血线，破甲留给铁闸。"],
	["第五回合裂山。第六回合守势不消耗破甲，第七回合蓄势一击正好用上。","伏牙追伤落在第七回合，但对重甲，直接破开防御更合算。","借火要等火术，这次借装里没有法术。"],
	["听雪只拦一次。第六回合跌破四成，狼王随后就能追击。","循潮返还的气血差了一点。第七回合狼王出手前，再看一次血线。","第六回合守势后守岳回气。越过四成，便避开了最后一次追击。"]
]
const GOALS=[1,220,300]

static func ready(line):
	return line.river.school_known(HOME) and (line.row(HOME).has("exam") or line.row(HOME).rank>0 or line.Council.invited(line,HOME))

static func solve(sim,stage,choice):
	if sim==null or sim.r.trial!="" or not ready(sim.lineage): return {}
	if typeof(stage)!=TYPE_INT or typeof(choice)!=TYPE_INT or stage not in [0,1,2] or choice not in [0,1,2]: return {}
	var completed=sim.lineage.row(HOME).court.get("tower",-1)
	if completed<stage: return {}
	var dummy=Drill.clone(sim,true)
	var id=IDS[stage][choice]
	var m=Drill.encounter(dummy,id if stage==0 else -1,[144,55,158][stage],150 if stage==1 else 60)
	if stage!=1: m.special="realm_ravine"
	if stage==0: m.life=790.
	else:
		dummy.ability["artifact_1"]={"name":CHOICES[stage][choice],"template":id,"scale":1.,"stars":0}
		Temper.start(m,id)
	var rows=[]
	var measure=0
	for turn in 7:
		var r=Drill.do_round(dummy,m)
		var note=""
		if stage==0 and r.reply.contains("压阵"): note="压阵"
		if stage>0 and r.turn==5: note=Temper.title(id)
		if stage==1 and r.turn==7 and choice!=2: note=Temper.title(id)
		if r.reply.contains("追击"): note="追击"
		if r.turn==6 and stage==2 and choice==2: note="回气"
		rows.append([r.turn,"守势" if r.guard else str(r.damage),r.health,note])
		if not r.alive: break
		if turn==6: measure=r.damage if stage==1 else r.health
	return {"rows":rows,"score":measure,"won":measure>=GOALS[stage],"note":COMMENTS[stage][choice]}

static func play(sim,stage,choice):
	var item=solve(sim,stage,choice)
	if item.is_empty(): return {}
	var line=sim.lineage
	item.first=false
	if item.won and line.row(HOME).court.tower==stage:
		item.first=sim.choose_lineage(line.order("tower_win",HOME,[stage,choice]))
	return item
