extends "res://tests/lineage.gd"
## Isolated, deterministic tests of the real Journey action order and the comparison UI.
var T
var Play
const FIRE="artifact_volcano"
const MOUNTAIN="artifact_trial_mountain"
const LEAF="artifact_forest"

func schedule():
	create(1)
	var before=summarize()
	assert(not sim.forge.visit() and not sim.forge.choose(FIRE))
	var sample=Play.compare(sim,FIRE)
	assert(sample.borrowed and sample.proc==5 and sample.fire==0 and sample.pending=="借火")
	assert(sample.damage<sample.reference and before==summarize())
	create(6)
	var a=equip(FIRE,"artifact_1",3)
	a.nurture=1850.
	var b=equip(MOUNTAIN,"artifact_2")
	equip("spell_volcano","spell_1")
	assert(not sim.forge.choose(FIRE) and sim.forge.visit() and not sim.forge.choose(LEAF))
	assert(sim.forge.choose(FIRE) and not sim.forge.choose(FIRE))
	var state=sim.r.duplicate(true)
	var rng=sim.rng.state
	var snap=summarize()
	var report=Play.compare(sim,FIRE)
	assert(not report.borrowed and report.proc==4 and report.fire==7 and report.pending=="")
	assert(report.windows==[[4,8],[5,10]] and report.turns[11].guard and report.events.size()==2)
	assert(report.windows[0]==T.schedule(a) and report.windows[1]==T.schedule(b))
	assert(report.events[0][0]==4 and report.events[1][0]==7)
	var stone=Play.compare(sim,MOUNTAIN)
	assert(stone.proc==5 and stone.events[1][0]==7)
	var leaf=Play.compare(sim,LEAF)
	assert(leaf.events[0][1].contains("解毒"))
	assert(snap==summarize() and state==sim.r and rng==sim.rng.state)
	var dummy=Exam.clone(sim,false)
	var m=Exam.encounter(dummy,-1,1)
	T.start(m,FIRE)
	dummy.attributes["命中"]=120.
	dummy.ability.artifact_2.stars=3
	for i in 12:
		dummy.attributes["命中"]=0. if i==3 else 120.
		var row=Exam.do_round(dummy,m)
		if i<7: assert(not m.spent_power)
		if i==7:
			assert(row.own.find("赤羽印")>=0 and row.own.find("镇岳印")>row.own.find("赤羽印"))
			assert(m.spent_power and m.pending=="借火" and m.temper_notes.size()==1)
		if i==11: assert(row.guard and not row.own.contains("赤羽印"))
	print("AF64 PASS two slots 4/8 and 5/10, same-round order, turn 12 guard, skipped miss, loan, no side effects")

func effects_check():
	create(6)
	var dummy=Exam.clone(sim,true)
	var m=Exam.encounter(dummy,-1,130)
	for key in T.EFFECTS:
		var report=Play.compare(sim,key)
		assert(report.proc==5 and not report.events.is_empty(),key)
		assert(report.events[0][1].contains(T.title(key)),key)
		assert(report.pending==("借火" if key==FIRE else ""),key)
		T.start(m,key)
		m.turn=5
		m.life=500.
		m.poison=0
		m.hp=m.foe.max*.5
		assert(T.release(m,key,200,dummy.g)==160)
		assert(T.release(m,key,200,dummy.g)==200 and m.temper_notes.size()==1)
		match T.title(key):
			"借火":
				assert(T.spell(m,"木",100)==100 and T.spell(m,"火",100)==125 and T.spell(m,"火",100)==100)
			"裂山":
				assert(is_equal_approx(T.penetrate(m,.7),.8) and T.penetrate(m,.3)==.3)
			"蜕鳞":
				assert(m.life==530.)
				T.start(m,key)
				m.life=999.
				T.release(m,key,200,dummy.g)
				assert(m.life==1000.)
			"余烬":
				assert(T.strike(m,dummy,false)==28 and T.strike(m,dummy,true)==28 and T.strike(m,dummy,false)==0)
			"伏牙":
				assert(T.strike(m,dummy,false)==50 and T.strike(m,dummy,true)==0)
			"满潮":
				assert(T.strike(m,dummy,false)==0 and T.strike(m,dummy,true)==60 and T.strike(m,dummy,true)==0)
			"缺月":
				m.hp-=1
				T.start(m,key)
				assert(T.release(m,key,200,dummy.g)==224)
			"听雪":
				assert(T.mitigate(m,0)==0 and T.mitigate(m,100)==86 and T.mitigate(m,100)==100)
			"循潮":
				T.refund(m,1000,170)
				assert(m.life==534.)
				m.life=0
				m.pending="循潮"
				T.refund(m,1000,170)
				assert(m.life==0)
			"守岳":
				var turn=Exam.do_round(dummy,m)
				assert(turn.guard and m.life==500-45+int(545*.12) and m.pending=="")
				m.life=0
				m.pending="守岳"
				assert(T.guard(m,1000)=="" and m.life==0)
		T.start(m,key)
		m.life=0
		assert(T.release(m,key,200,dummy.g)==200 and not m.spent_power)
	print("TEMPER PASS all ten powers, one 80% relic hit, follow-ups and defensive endpoints")

func restart():
	create(6)
	equip(FIRE,"artifact_1",3)
	equip(MOUNTAIN,"artifact_2")
	equip("spell_volcano","spell_1")
	equip("school_bamboo","manual_1")
	assert(sim.forge.visit() and sim.forge.choose(FIRE))
	assert(act("home",0))
	sim.advance(100)
	var items=g.gears.duplicate(true)
	assert(act("home",1) and items==g.gears and sim.forge.state.active==FIRE)
	sim.forge.state.builds["推层"]=FIRE
	assert(sim.select(FOREST))
	sim.attributes["命中"]=120.
	var m=sim.battle()
	m.hp=99999999
	m.foe.max=m.hp
	sim.advance(4)
	assert(m.pending=="借火" and m.spent_power)
	assert(sim.forge.choose(MOUNTAIN))
	save_reload()
	m=sim.battle()
	assert(m.temper==FIRE and m.pending=="借火" and sim.forge.state.active==MOUNTAIN)
	sim.attributes["命中"]=120.
	sim.advance(4)
	assert(m.pending=="" and m.temper_notes.size()==2)
	m.hp=1
	sim.advance(2)
	assert(sim.forge.state.last[FIRE].size()==2 and sim.battle().temper==MOUNTAIN)
	sim.forge.select_build("挑战")
	assert(sim.forge.state.active==MOUNTAIN)
	sim.forge.select_build("推层")
	assert(sim.forge.state.active==FIRE)
	assert(sim.select(FOREST,true))
	assert(not sim.forge.choose("") and sim.battle().temper==FIRE)
	var duel=sim.battle().duplicate(true)
	sim.resume_game(1800)
	assert(sim.battle()==duel)
	save_reload()
	assert(sim.battle().temper==FIRE and not sim.forge.choose(MOUNTAIN))
	g.equipped_gear.erase("artifact_1")
	sim.refresh()
	assert(sim.forge.state.active=="")
	print("AF65 PASS loadout, older preset, transfer, live snapshot, mid-power save, trial lock, removal")

func parity():
	var results=[]
	for kind in 3:
		create(6)
		equip(FIRE,"artifact_1",3)
		equip(MOUNTAIN,"artifact_2")
		equip("spell_volcano","spell_1")
		assert(sim.forge.visit() and sim.forge.choose(FIRE))
		assert(sim.select(FOREST))
		if kind==0: sim.advance(28800)
		elif kind==1: sim.resume_game(28800)
		else:
			sim.advance(13997)
			save_reload()
			sim.resume_game(14803)
		assert(sim.forge.state.last.has(FIRE))
		results.append([summarize(),sim.forge.state.duplicate(true)])
	assert(same(results[0],results[1]) and same(results[0],results[2]))
	print("TEMPER PASS 8 hours online, offline, split save and reload")

func run():
	if not OS.get_environment("APPDATA").ends_with("TemperTest"):
		quit(2)
		return
	Journey=load("res://journey.gd")
	Schools=load("res://core/systems/lineage.gd")
	Exam=load("res://core/systems/school_drill.gd")
	Saves=load("res://core/utils/save_utils.gd")
	T=load("res://core/systems/artifact_temper.gd")
	Play=load("res://core/systems/temper_preview.gd")
	g=root.get_node("GameState")
	schedule()
	effects_check()
	restart()
	parity()
	print("TEMPER COMPLETE")
	await root.get_node("AudioManager").drain()
	quit()
