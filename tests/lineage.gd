extends SceneTree
## No live slots. All recorded time is driven by Journey.advance/resume_game.
var Journey
var Schools
var Exam
const World=preload("res://core/systems/tiannan.gd")
var Saves
const FOREST="realm_forest"
const RAVINE="realm_ravine"
var g
var sim
var line
var world

func _initialize():
	run.call_deferred()

func create(realm=3):
	g.reset_new_game()
	g.current_slot=1
	g.talent_id="talent_jingxin_common"
	g.auto_breakthrough=false
	g.set_realm(realm,1)
	g.recalculate_stats()
	g.journey={}
	sim=Journey.new()
	sim.init()
	sim.rng.seed=71713
	sim.r.seed=str(sim.rng.state)
	sim.r.root="金"
	sim.refresh()
	line=sim.lineage
	world=World.new()
	world.setup(g)
	if realm>=2: world.explore(1)
	if realm>=3: world.explore(2)
	assert(line.state.home==Schools.FREE and line.state.focus==Schools.FREE and line.state.method==-1)

func save_reload():
	assert(g.autosave())
	var stored=Saves.load_game(1)
	assert(not stored.is_empty())
	g.from_dict(stored)
	sim=Journey.new()
	sim.init()
	line=sim.lineage
	world=World.new()
	world.setup(g)

func act(action,i,value=null):
	return sim.choose_lineage(line.order(action,i,value))

func summarize():
	return {"coins":g.crystal,"earned":g.cultivation,"seed":sim.r.seed,"time":sim.r.seconds,
		"maps":sim.r.maps.duplicate(true),"boxes":sim.r.boxes.duplicate(),"item":g.gears.duplicate(true),
		"spent":sim.r.spent,"merit":line.row(line.state.focus).merit}

func equip(template,slot,stars=0):
	var gear={"uid":g.gear_seq,"template":template,"quality":1,"refine":stars,"copies":0,"nurture":0.,"spirit":0}
	g.gears.append(gear)
	g.gear_seq+=1
	g.equipped_gear[slot]=gear.uid
	g.recalculate_stats()
	sim.refresh()
	return gear

func annual():
	for i in [0,1]:
		create()
		assert(act("home",i))
		if i==0: sim.select(FOREST)
		sim.advance(1799)
		assert(line.row(i).merit==0 and line.row(i).seconds==1799)
		save_reload()
		sim.advance(1)
		assert(line.row(i).merit==1 and line.row(i).credit==1 and line.row(i).seconds==0)
		sim.advance(5399)
		var base=sim.sitting_rate
		assert(line.row(i).rank==1 and line.state.method==-1)
		sim.advance(1)
		assert(line.row(i).rank==2 and line.state.method==i)
		if i==1: assert(is_equal_approx(sim.sitting_rate,base*1.05))
		save_reload()
		assert(line.learned(i))
	create()
	assert(act("home",1))
	sim.advance(7199)
	var base=sim.sitting_rate
	var before=g.cultivation
	sim.resume_game(2)
	assert(is_equal_approx(g.cultivation-before,base*2.05))
	print("AF58 PASS 1799+1 and 7199+1, boundary-second rate, field and cave")

func duty():
	for mode in 3:
		create(2)
		assert(act("home",1))
		if mode>0: assert(act("role",1,2))
		if mode==2: assert(act("task",1,true))
		sim.resume_game(32400)
		var d=line.row(1)
		assert(d.merit==16 and d.credit==[16,20,23][mode] and d.rank==2 and line.can_promote(1))
		assert(sim.summary.school.credit==d.credit and sim.summary.school.duty==4*mini(mode,1))
		assert(sim.summary.seconds==28800)
		assert(is_equal_approx(g.cultivation,sim.gain*(7200+21600*1.05)))
		var before=d.duplicate(true)
		save_reload()
		assert(before==line.row(1))
		assert(act("purchase",1,"field") and line.row(1).credit==[10,14,17][mode])
		assert(not act("purchase",1,"field") and line.can_promote(1))
	create()
	assert(act("home",0) and act("role",0,1))
	sim.advance(7140)
	assert(act("role",0,2))
	sim.advance(60)
	sim.r.day="0000-00-00"
	save_reload()
	assert(act("role",0,1))
	sim.advance(60)
	var data=line.row(0)
	assert(g.crystal==20 and data.patrols==1 and data.patrol==0 and data.law==60 and data.seconds==60)
	assert(act("task",0,true))
	for i in 59: line.victory(FOREST,0)
	assert(data.progress==59 and data.credit==4)
	save_reload()
	line.victory(FOREST,0)
	line.victory(FOREST,0)
	assert(line.row(0).credit==6 and line.row(0).progress==60 and not act("task",0,true))
	assert(act("register",2))
	assert(Exam.attempt(sim,2,true).promoted)
	assert(act("home",2) and act("task",2,true))
	line.victory(RAVINE,0)
	assert(line.row(2).progress==0)
	line.victory(RAVINE,4)
	assert(act("task",2,false))
	line.victory(RAVINE,10)
	assert(line.row(2).progress==4)
	assert(act("task",2,true))
	line.victory(RAVINE,1)
	assert(line.row(2).credit==4 and line.row(2).has("paid"))
	print("AF59/80/81/82 PASS 16/20/23, duty carryover, 60 real credit events, no reissue")

func study():
	create(1)
	var idle=summarize()
	for i in 5:
		assert(Exam.lesson(sim,0)==Exam.lesson(sim,0))
		assert(Exam.lesson(sim,1)==Exam.lesson(sim,1))
	assert(idle==summarize() and line.state.home==6 and not line.eligible(2))
	assert(act("home",0) and not act("home",0))
	assert(line.state.letters==["bamboo"] and line.row(0).rank==1)
	save_reload()
	assert(act("home",6) and act("home",0) and line.state.letters==["bamboo"])
	create()
	assert(act("home",0))
	assert(act("register",2) and act("register",4) and line.state.focus==0)
	assert(not act("home",2) and not act("purchase",2,"pill"))
	assert(act("focus",2))
	sim.resume_game(7800)
	assert(line.row(0).merit==0 and line.row(2).rank==0 and line.row(2).merit==4 and line.row(2).seconds==600)
	assert(Exam.attempt(sim,2,true).promoted and line.eligible(2) and line.state.home==0)
	save_reload()
	assert(line.eligible(2) and line.state.home==0 and act("home",2))
	assert(line.row(2).rank==2 and line.state.method==2 and line.row(2).credit==4)
	sim.advance(1200)
	assert(line.row(2).merit==5 and line.row(2).seconds==0)
	assert(line.row(4).has("registered"))
	assert(act("home",6))
	sim.advance(7200)
	assert(line.row(6).merit==4 and act("method",6,6))
	assert(is_equal_approx(sim.sitting_rate,sim.gain*1.03))
	assert(act("method",6,7) and line.state.method==7)
	assert(act("home",0) and line.state.method==-1)
	sim.resume_game(28200)
	assert(line.row(0).merit==15 and line.row(0).seconds==1200)
	assert(line.state.method==-1 and act("method",0,0) and act("home",2))
	assert(line.state.method==0 and line.learned(2))
	assert(act("home",6))
	save_reload()
	assert(line.learned(0) and line.learned(2) and act("home",0))
	sim.advance(600)
	assert(line.row(0).merit==16 and line.row(0).seconds==0 and line.state.method==0)
	print("AF60/73/74 PASS direct, registered, return, choice, manual opt-out and self cultivation")

# JSON reload promotes exact integers to floats inside combat dictionaries.
# Compare nested numeric values exactly, including fractional cultivation.
func same(a,b,path=""):
	if a is Dictionary and b is Dictionary:
		if a.size()!=b.size(): print("SIZE ",path," ",a.keys()," ",b.keys()); return false
		for k in a:
			if not b.has(k) or not same(a[k],b[k],path+"."+str(k)): return false
		return true
	if a is Array and b is Array:
		if a.size()!=b.size(): return false
		for i in a.size():
			if not same(a[i],b[i],path+"."+str(i)): return false
		return true
	if a!=b:
		print("DIFF ",path," ",JSON.stringify(a,"",true,true)," ",JSON.stringify(b,"",true,true))
		return false
	return true

func compare():
	var results=[]
	for mode in 4:
		create(4)
		# 四组按正式存档的自然晋升规则比较，含中途重载。
		g.auto_breakthrough=true
		equip("artifact_forest","artifact_1")
		assert(act("home",0))
		if mode>0:
			assert(act("register",2) and act("register",4))
			assert(Exam.attempt(sim,2,true).promoted and Exam.attempt(sim,4,true).promoted)
			for i in 6:
				var before=summarize()
				assert(Exam.lesson(sim,i)==Exam.lesson(sim,i))
				assert(summarize()==before)
		sim.select(FOREST)
		if mode==3:
			sim.advance(14400)
			save_reload()
			sim.resume_game(14400)
		elif mode==2: sim.advance(28800)
		else: sim.resume_game(32400 if mode==1 else 28800)
		results.append(summarize())
		assert(line.row(0).merit==16 and line.row(0).credit==16 and line.row(2).merit==0 and line.row(4).merit==0)
		assert(same(results[mode],results[0]),"different simulated clocks "+str(mode))
	print("AF57/76 PASS identical loot, RNG, nurture, progress, fights and 16 points on four 8h runs")
	create()
	assert(act("home",0) and act("role",0,1) and act("task",0,true))
	assert(act("register",2) and act("register",4))
	sim.advance(7200)
	assert(act("focus",2))
	sim.advance(21600)
	assert(line.row(0).merit==4 and line.row(2).merit==12 and g.crystal==20)
	assert(Exam.attempt(sim,2,true).promoted and Exam.attempt(sim,4,true).promoted)
	var held=line.order("home",4)
	assert(act("home",2) and not sim.choose_lineage(held))
	assert(line.row(4).has("registered") and line.eligible(4))
	assert(act("home",0) and line.row(0).has("task") and line.row(0).role==1)
	sim.advance(7200)
	assert(g.crystal==40)
	print("AF77/83 PASS 4+12, two eligible, stale confirmation rejected, resumed old duties")

func trials():
	create()
	assert(act("home",1) and act("role",1,2) and act("task",1,true))
	sim.resume_game(28800)
	var d=line.row(1)
	var before=summarize()
	g.hp_max=1
	var failure=Exam.attempt(sim,1,false)
	assert(not failure["pass"] and failure.held==0 and d.rank==2)
	g.recalculate_stats()
	var good=Exam.attempt(sim,1,false)
	assert(good.promoted and d.rank==3 and d.recommend and d.credit==23 and summarize()==before)
	assert(Exam.attempt(sim,1,false).is_empty())
	var ticket=line.order("purchase",1,"school_spring")
	assert(sim.choose_lineage(ticket) and not sim.choose_lineage(ticket))
	var count=g.item_counts.pill_heal_small
	assert(d.credit==3 and act("purchase",1,"pill") and not act("purchase",1,"pill"))
	assert(g.item_counts.pill_heal_small==count+1 and d.credit==1 and d.merit==16)
	assert(g.gears.size()==1 and g.equipped_gear.is_empty() and not act("purchase",0,"pill"))
	save_reload()
	assert(line.row(1).recommend and line.row(1).rank==3 and not sim.choose_lineage(ticket))
	for hp in [5,4]:
		var dummy=Exam.clone(sim,true)
		dummy.g.hp_max=hp
		var duel=Exam.encounter(dummy,-1,dummy.g.defense+1.)
		var final=Exam.count_rounds(dummy,duel,5)
		assert(final.held==(5 if hp==5 else 4) and final.hp==hp-4)
	var dummy=Exam.clone(sim,true)
	dummy.attributes["连击"]=100.
	dummy.attributes["反击"]=100.
	var duel=Exam.encounter(dummy,-1,60)
	var chained=Exam.count_rounds(dummy,duel,5)
	assert(chained.held==5 and chained.rounds.size()==5)
	print("AF85/86/90/92 PASS 23-20-2, trials fail and retry, 1 vs 0 hp, multiple hits count once")
	create(2)
	assert(act("home",1))
	sim.advance(10800)
	assert(act("purchase",1,"field"))
	var old=sim.gain*1.05
	var earned=g.cultivation
	sim.resume_game(5400)
	var start=g.cultivation-earned
	assert(line.row(1).field==9000 and is_equal_approx(start,old*5940))
	sim.select(FOREST)
	sim.resume_game(7200)
	assert(line.row(1).field==9000)
	sim.select("")
	earned=g.cultivation
	sim.resume_game(10800)
	assert(is_equal_approx(g.cultivation-earned+start,old*(16200+1440)) and line.row(1).field==0)
	assert(is_equal_approx(sim.sitting_rate,old))
	print("AF87 PASS 90+120+180, field lasted exactly 240 sitting minutes")

func locks():
	create(2)
	assert(act("home",1) and act("role",1,1))
	sim.select(FOREST)
	sim.advance(4)
	var battle=sim.battle().duplicate(true)
	assert(sim.select(FOREST,true))
	var school=line.state.duplicate(true)
	var fight=sim.battle().duplicate(true)
	sim.resume_game(99999)
	assert(sim.battle()==fight and line.state==school and not act("home",0) and not sim.river.read_old())
	save_reload()
	assert(sim.r.spent==1 and sim.r.trial==FOREST)
	for i in 121:
		if sim.r.trial=="": break
		sim.advance(1)
	assert(sim.r.trial=="" and same(sim.battle(),battle) and same(line.state,school))
	var spent=sim.r.spent
	var snapshot=sim.battle().duplicate(true)
	sim.select(RAVINE)
	sim.advance(10)
	sim.select(FOREST)
	assert(sim.battle()==snapshot and sim.r.spent==spent)
	print("AF56 PASS suspended trial, same combat, no passive time, ordinary map retained")

func effects():
	create(4)
	var combo=Exam.bamboo_combo(sim)
	assert(combo[0][3]==420 and combo[1][3]==483 and combo[0][6]==combo[1][6])
	var hit=Exam.lesson(sim,0)
	assert(hit.rows[0][1]=="340  →  376")
	assert(hit.rows[1][1]=="140  →  140")
	assert(hit.rows[3][1]=="140  →  176")
	assert(Exam.lesson(sim,2).rows[0][1]=="80  →  64")
	assert(Exam.lesson(sim,3).rows[1][1]=="140  →  173")
	assert(Exam.lesson(sim,4).rows[1][1]=="80  →  74")
	assert(Exam.lesson(sim,5).rows[1][1]=="420  →  441")
	assert(act("home",0))
	sim.advance(7200)
	assert(line.state.method==0)
	assert(sim.select(FOREST))
	var original=sim.battle()
	original.hp=9999999999
	sim.advance(1)
	assert(original.method==0)
	assert(act("method",0,-1))
	assert(original.method==0 and line.state.method==-1)
	assert(sim.select(RAVINE) and sim.battle().method==-1)
	assert(sim.select(FOREST) and sim.battle().method==0)
	save_reload()
	assert(sim.battle().method==0)
	assert(act("home",1))
	sim.select("")
	sim.advance(28800)
	sim.advance(7200)
	assert(act("purchase",1,"school_spring") and line.state.method==-1)
	var book=g.gears[0]
	var a=equip("artifact_forest","artifact_1")
	equip("g_qingxin","manual_1")
	equip("mind_ravine","mind")
	assert("rain" in sim.combos)
	var rain=sim.sitting_rate
	g.equipped_gear.mind=book.uid
	g.recalculate_stats()
	sim.refresh()
	assert("moon" in sim.combos and "rain" not in sim.combos)
	assert(is_equal_approx(sim.sitting_rate/rain,1.2/1.25))
	var own_rate=100.+sim.attributes["蕴养速度"]
	assert(is_equal_approx(own_rate,108.4))
	sim.advance(100)
	assert(is_equal_approx(a.nurture,own_rate+8.))
	sim.select(FOREST)
	sim.advance(100)
	assert(is_equal_approx(a.nurture,own_rate*2+8.))
	for key in root.get_node("DataDB").get_all("chests"):
		var pool=root.get_node("DataDB").get_entry("chests",key).get("pool",[])
		for manual in Schools.BOOKS: assert(manual not in pool)
	assert(act("home",6))
	save_reload()
	assert(g.wearing("school_spring") and "moon" in sim.combos and line.learned(1))
	print("AF88 PASS all teaching effects, first charged strike 420 -> 483, switched seals, 116.4+108.4 nurture, sources")

func preservation():
	create()
	assert(act("home",1))
	sim.advance(10800)
	assert(act("purchase",1,"field"))
	sim.advance(1285)
	var left=line.row(1).field
	assert(left==14400-1285)
	assert(act("home",6))
	sim.advance(7200)
	assert(left==line.row(1).field and not line.ticking_field())
	assert(act("home",1))
	var base=sim.gain*1.05
	var need=base*(1.10*left+60)
	assert(absi(sim.estimated_rest(need)-left-60)<=1)
	var saved=g.to_dict().duplicate(true)
	saved.journey.lineage={"home":"3","focus":-123,"rows":["oops",{"seconds":-1,"rank":"3"}],"method":99}
	saved.journey.river={"yard":true,"display":"bad","layout":{"cave_01":{"lamp":999}}}
	g.from_dict(saved)
	sim=Journey.new()
	sim.init()
	assert(sim.lineage.state.home==6 and sim.lineage.state.method==-1)
	assert(not sim.river.state.has("yard") and sim.river.layout().is_empty())
	print("SAVE PASS paused and resumed field, ETA and invalid optional state")

func run():
	if not OS.get_environment("APPDATA").ends_with("LineageTest"):
		quit(2)
		return
	Journey=load("res://journey.gd")
	Schools=load("res://core/systems/lineage.gd")
	Exam=load("res://core/systems/school_drill.gd")
	Saves=load("res://core/utils/save_utils.gd")
	g=root.get_node("GameState")
	annual()
	duty()
	study()
	compare()
	trials()
	locks()
	effects()
	preservation()
	print("LINEAGE CORE COMPLETE")
	await root.get_node("AudioManager").drain()
	quit()
