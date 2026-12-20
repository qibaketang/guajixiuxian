extends RefCounted
## A practice uses a separate Journey and fixed dice. Only the turn functions
## are shared. No live enemy, clock, inventory, pity counter or reward is used.
const Rules=preload("res://core/systems/lineage.gd")
class Borrower:
	var hp_max=1000.
	var defense=30.
	var attack=200.

static func clone(sim,loan):
	var dummy=sim.get_script().new()
	dummy.g=Borrower.new() if loan else sim.g
	dummy.rng.seed=45911
	dummy.r={"active":"","trial":""}
	dummy.attributes=sim.attributes.duplicate(true)
	dummy.river.state={"cleanse":true,"peril":true}
	if loan:
		for stat in dummy.attributes: dummy.attributes[stat]=0.
		dummy.attributes["命中"]=120.
		dummy.attributes["暴击伤害"]=150.
	else:
		dummy.combos=sim.combos.duplicate()
		dummy.ability=sim.ability.duplicate(true)
		dummy.chase=sim.chase
		dummy.shield=sim.shield
	return dummy

static func encounter(dummy,method,force,armor=60):
	var m={"turn":0,"level":1,"life":dummy.g.hp_max,"hp":10000000000000.,
		"casts":0,"focus":0,"shield":0,"stun":false,"special":"","fracture":0,
		"foe":{"name":"木人","max":10000000000000.,"type":"演练","def":float(armor),
			"atk":force,"resist":100.,"speed":90,"element":"","combo":0,"counter":0}}
	dummy.prepare_school(m,method)
	return m

static func do_round(dummy,m):
	m.turn+=1
	var guard=int(m.turn)%3==0
	var full=m.hp
	var start=m.life
	var own=dummy.take_action(m,guard,true)
	var inflicted=int(full-m.hp)
	# The examiner can never die or skip their turn due to overkill.
	m.hp=full
	var before=m.life
	var reply=dummy.take_action(m,guard,false) if before>0 else ""
	if guard and m.get("pending","")=="守岳": dummy.Temper.guard(m,dummy.g.hp_max)
	var remaining=maxi(0,ceili(m.life))
	return {"turn":m.turn,"own":own,"reply":reply,"health":remaining,"start":int(start),
		"hurt":int(before-m.life),"damage":inflicted,"guard":guard,"alive":m.life>0}

static func count_rounds(dummy,m,target):
	var notes=[]
	var held=0
	for t in target:
		var result=do_round(dummy,m)
		notes.append(result)
		if not result.alive: break
		held+=1
	return {"target":target,"held":held,"hp":maxi(0,ceili(m.life)),"maximum":int(dummy.g.hp_max),
		"rounds":notes,"pass":held==target}

static func attempt(sim,i,entrance):
	var school=sim.lineage
	if sim.r.trial!="" or not school.river.school_known(i): return {}
	var d=school.row(i)
	var target=3 if i==2 else 6
	var force=385 if i==2 else 215
	if entrance:
		if i not in [2,4] or d.has("exam") or i==school.state.home: return {}
	else:
		if not school.can_promote(i): return {}
		target=5 if d.rank==2 else 7
		force=214 if d.rank==2 else 268
	var dummy=clone(sim,entrance)
	var m=encounter(dummy,-1 if entrance else school.state.method,force)
	var report=count_rounds(dummy,m,target)
	report.entrance=entrance
	report.promoted=false
	report.opponent=("桥头教习" if i==2 else "负石教习") if entrance else ("师兄" if d.rank==2 else "长老")
	if report.pass:
		var ticket=school.order("entrance" if entrance else "promote",i,true if entrance else d.rank+1)
		report.promoted=sim.choose_lineage(ticket)
	return report

static func lesson(sim,i):
	if i==1:
		var base=sim.gain*(1.20 if "moon" in sim.combos else 1.)
		var seal=sim.sitting_multiplier("still")
		return {"headline":"一小时吐纳","label":"固定当前境界和洞府，单独比较两种加成",
			"rows":[["洞府原速",base*3600],["只佩当前品阶松风印",base*seal*3600],
				["只用听息",base*Rules.cave_factor(1)*3600],["松风印与听息",base*seal*Rules.cave_factor(1)*3600]],
			"note":"松风印尚未领悟，暂按原速计算。" if seal==1. else "道印和传承分开佩戴，可同时生效。"}
	var report={"headline":["竹剑分光","","借甲守桥","压血逐月","背石登阶","玉中见隙"][i],
		"label":"借用同一套练功装与攻防次序","rows":[],"note":Rules.EFFECTS[i]}
	var compare=[]
	for enabled in [false,true]:
		var dummy=clone(sim,true)
		var m=encounter(dummy,i if enabled else -1,110)
		var stats=[]
		match i:
			0:
				dummy.chase=true
				for t in 3: stats.append(do_round(dummy,m).damage)
				m=encounter(dummy,i if enabled else -1,110)
				dummy.chase=false
				stats.append(do_round(dummy,m).damage)
			2:
				m.life=440.
				m.special="realm_ravine"
				for t in 3: stats.append(do_round(dummy,m).hurt)
			3:
				stats.append(do_round(dummy,m).damage)
				m.hp=m.foe.max*.39
				stats.append(do_round(dummy,m).damage)
				do_round(dummy,m)
				stats.append(do_round(dummy,m).damage)
			4,5:
				for t in 6:
					var turn=do_round(dummy,m)
					if t in [2,3,4,5]: stats.append(turn.hurt if i==4 else turn.damage)
		compare.append(stats)
	var labels={0:["首击含逐影","第二击","守势","首击无逐影"],2:["跌破四成","狼王追击","守势"],
		3:["开场","低于四成","下次蓄势"],4:["三回合守势","第四回合","第五回合","六回合守势"],5:["三回合守势","蓄势命中","普通命中","六回合守势"]}
	var unit="承伤" if i in [2,4] else "伤害"
	for k in compare[0].size():
		report.rows.append([labels[i][k]+" · "+unit,"%d  →  %d"%[compare[0][k],compare[1][k]]])
	return report

static func bamboo_combo(sim):
	var results=[]
	for enabled in [false,true]:
		var dummy=clone(sim,true)
		var m=encounter(dummy,-1,110)
		if enabled: dummy.combos.append("bamboo")
		var damage=[]
		for t in 7: damage.append(do_round(dummy,m).damage)
		results.append(damage)
	return results
