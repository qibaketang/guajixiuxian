extends RefCounted
## A compact record of real battles. No item, reward, or simulation references
## escape into this dictionary. The normal and the offline clock use one path.
const TAIL=5
const FIELDS=["level","rounds","life","hp","limit","enemy_max","power","tries","closest","time","speed","enemy_speed"]
var state={}
var start={}
var first_layers={}
var victories={}
var defeats={}
var run_seconds={}
var recent=[]
var highlight={}
var last={}

func begin(sim):
	start=sim.progress_snapshot()
	start.seconds=sim.r.seconds
	start.still=sim.r.still_seconds
	first_layers={}
	victories={}
	defeats={}
	run_seconds={}
	recent=[]
	last={}
	highlight={}
	var raw=sim.r.get("encounters",{})
	if not raw is Dictionary: raw={}
	state={"loss":{},"gates":{},"tail":{},"trial":{}}
	for id in DataDB.get_all("secret_realms"):
		first_layers[id]=int(sim.r.maps.get(id,{}).get("best",0))
		for name in ["loss","gates"]:
			if not raw.get(name) is Dictionary: continue
			var record=restore(raw[name].get(id))
			if not record.is_empty() and record.id==id: state[name][id]=record
		if raw.get("tail") is Dictionary:
			var rows=restore_tail(raw.tail.get(id))
			if not rows.is_empty(): state.tail[id]=rows
	state.trial=restore(raw.get("trial"))
	if raw.get("tail") is Dictionary and sim.r.trial!="":
		state.tail.trial=restore_tail(raw.tail.get("trial"))
	sim.r.encounters=state

static func is_count(n):
	return typeof(n) in [TYPE_FLOAT,TYPE_INT] and is_finite(float(n)) and n>=0

# [turn, remaining player HP, remaining enemy HP, actual enemy HP lost,
#  net player HP change, pill used, enemy staggered]
static func restore_tail(rows):
	if not rows is Array: return []
	var checked=[]
	for row in rows.slice(maxi(0,rows.size()-TAIL)):
		if not row is Array or row.size()!=7: continue
		var valid=true
		for i in 7:
			if i==4:
				if typeof(row[i]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(row[i])): valid=false
			elif not is_count(row[i]): valid=false
		if valid and row[0]>=1 and row[0]<=120: checked.append(row.duplicate())
	return checked

static func restore(raw):
	if not raw is Dictionary or not raw.get("id") is String or not DataDB.has_entry("secret_realms",raw.id): return {}
	if not raw.get("win") is bool or not raw.get("trial") is bool: return {}
	var result={"id":raw.id,"win":raw.win,"trial":raw.trial,"rows":restore_tail(raw.get("rows"))}
	for key in FIELDS:
		if not is_count(raw.get(key)): return {}
		result[key]=raw[key]
	if result.enemy_max<=0 or result.limit<=0 or result.level<1 or result.rounds>120: return {}
	result.kind=raw.get("kind","普通") if raw.get("kind") in ["普通","精英","首领","挑战"] else "普通"
	return result

func turn(sim,id,m,hp_before,life_before,pill,msg):
	var trial=sim.r.trial!=""
	var key="trial" if trial else id
	run_seconds[id]=run_seconds.get(id,0)+1
	var tail=state.tail.get(key,[])
	if int(m.turn)==1 or (not tail.is_empty() and tail[-1][0]+1!=m.turn): tail=[]
	var left=maxf(0,m.hp)
	var life=maxf(0,m.life)
	tail.append([m.turn,life,left,maxf(0,hp_before-left),life-life_before,1 if pill else 0,1 if m.get("stun",false) else 0])
	if tail.size()>TAIL: tail.pop_front()
	state.tail[key]=tail
	var over=m.hp<=0 or m.life<=0 or m.turn>=120
	var won=m.hp<=0
	if not sim.offline:
		recent.push_front({"id":id,"level":m.level,"round":m.turn,"trial":trial,"line":msg,"life":life,"hp":left,
			"result":"得胜" if over and won else ("受挫" if over else "")})
		if recent.size()>10: recent.pop_back()
	if not over: return
	state.tail.erase(key)
	var counter=victories if won else defeats
	counter[id]=counter.get(id,0)+1
	var frontier=m.target==0 or m.target==m.level
	var passed=won and m.level>m.best
	var gate=passed and (m.target==m.level or int(m.level)%100==0 or m.level==1)
	if not trial and not gate and (won or not frontier): return
	var prev=state.loss.get(id,{})
	var related=not trial and m.level==prev.get("level",-1)
	var record={"id":id,"kind":m.foe.type,"level":int(m.level),"rounds":m.turn,"life":life,"hp":left,
		"limit":sim.g.hp_max,"enemy_max":m.foe.max,"win":won,"trial":trial,"rows":tail,
		"speed":sim.attributes["速度"],"enemy_speed":m.foe.get("speed",0),
		"power":sim.g.get_power(),"time":sim.r.seconds,"tries":1+(int(prev.tries) if related else 0),
		"closest":minf(left,prev.closest) if related else left}
	last=record
	if trial: state.trial=record
	elif won:
		state.gates[id]=record
		if not sim.offline: highlight=record
	else: state.loss[id]=record

func abandon():
	state.tail.erase("trial")
	state.trial={}

func latest(id):
	var loss=state.loss.get(id,{})
	var gate=state.gates.get(id,{})
	return gate if gate.get("time",-1)>loss.get("time",-1) else loss

func latest_site():
	var time=-1
	var selected=""
	for id in DataDB.get_all("secret_realms"):
		var record=latest(id)
		if record.get("time",-1)>time:
			selected=id
			time=record.time
	return selected

static func reason(record):
	if record.is_empty(): return "暂无记录"
	if record.win: return "挑战得胜" if record.trial else "首领已破" if record.kind=="首领" else "关隘已过"
	if record.rounds>=120 and record.life>0: return "回合耗尽"
	if record.rounds==1 and record.speed<record.enemy_speed: return "对方先手制胜"
	return "气血耗尽"

static func advice(record):
	if record.is_empty(): return "受挫后会保留最后五个回合，挂机仍会继续。"
	if record.win:
		if record.tries>1: return "第 %d 次尝试通过，已继续自动推层。"%record.tries
		return "本场得胜。可保存当前搭配，方便之后切换。"
	if record.rounds>=120 and record.life>0: return "回合达到上限。可尝试提高攻击或破甲，缩短战斗。"
	if record.rounds==1 and record.speed<record.enemy_speed: return "敌方速度 %d，我方 %d。可试试提升速度或气血。"%[record.enemy_speed,record.speed]
	if record.hp<record.enemy_max*.1: return "敌方只剩不到一成气血。继续挂机，或试试另一套搭配。"
	if record.kind in ["首领","挑战"]: return DataDB.get_entry("secret_realms",record.id).boss_guide
	return "可对照最后几回合的气血变化，试试补充气血或减伤。"
