extends SceneTree
## D50. Isolated save directory only. Check the actual formulas, clock and credited payouts.
const FOREST = "realm_forest"
const REF_HOURS = [0.675, 188.0/60.0, 12., 36., 96., 216., 384., 624., 960.]
const MULT = [1.,1.,1.5,3.,6.,10.,14.,18.,22.]
var g
var sim
var journey
var saves

func _initialize():
	run.call_deferred()

func fresh(realm=1, layer=1):
	g.current_slot=0
	g.reset_new_game()
	g.talent_id="talent_fuyuan_yellow"
	g.set_realm(realm,layer)
	g.recalculate_stats()
	restart()
	sim.rng.seed=1173
	sim.r.seed=str(sim.rng.state)

func restart():
	sim=journey.new()
	sim.init()
	sim.offline=true

func run():
	if not OS.get_environment("APPDATA").ends_with("GrowthTest"):
		quit(2)
		return
	g=root.get_node("GameState")
	journey=load("res://journey.gd")
	saves=load("res://core/utils/save_utils.gd")
	if not tables() or not beginner() or not equipment() or not dungeon() or not attributes():
		quit(1)
		return
	g.has_save=false
	sim=null
	await root.get_node("AudioManager").drain()
	print("GROWTH PASS | 80 steps, 8 gates, shared rates, checkpoints, combat and save")
	quit()

func tables():
	fresh()
	var total=0.
	var days=0.
	var boosted=0.
	var last=0.
	var count=0
	for i in 9:
		var hours=0.
		for j in (8 if i==8 else 9):
			g.set_realm(i+1,j+1)
			sim.refresh()
			assert(g.get_step()==count and not g.at_limit())
			var cost=g.get_cultivation_required()
			assert(is_equal_approx(cost,60.*pow(1.5,count)))
			var base=sim.sitting_rate
			assert(base>=last-1e-8)
			last=base
			var ref=base*MULT[i]
			var minutes=cost/ref/60.
			assert(is_equal_approx(minutes,g.reference_seconds()/60.))
			assert(is_equal_approx(g.trial_cultivation(),minf(.25*cost,ref*1800.)))
			assert(is_equal_approx(sim.dungeon_gain(60,true),base*60*.68))
			assert(is_equal_approx(sim.dungeon_gain(60,false),base*60*.35))
			var charge=g.Storm.capacity(g) if j==8 else 0.
			var step_hours=(cost+charge)/ref/3600.
			hours+=step_hours
			var per_day=16.*(.5+.5*(.8*sim.dungeon_gain(1,true)+.2*sim.dungeon_gain(1,false))/base)
			days+=step_hours/per_day
			boosted+=step_hours/(per_day+(3.*g.trial_cultivation()/ref/3600. if i>=4 else 0.))
			count+=1
		total+=hours
		assert(absf(hours-REF_HOURS[i])<1e-7)
		print("stage ",i+1," hours=",hours," mixed days=",days," +trials=",boosted)
	assert(count==80 and absf(total-2331.8083333333)<1e-6)
	assert(absf(days-180.5923430401)<1e-6 and absf(boosted-162.21391614055)<1e-6)
	return true

func beginner():
	fresh()
	var state=g.to_dict().duplicate(true)
	var cumulative=[60,135,240,390,600,870,1200,1620,2160,2430]
	var time=0
	for i in cumulative.size():
		sim.advance(cumulative[i]-time-1)
		if i<8: assert(g.sub_level==i+1)
		if i==8: assert(not g.gate_ready())
		if i==9: assert(g.Storm.status(g).odds<1000)
		sim.advance(1)
		time=cumulative[i]
		if i<8: assert(g.sub_level==i+2 and g.cultivation<1e-6)
		if i==8: assert(g.gate_ready() and g.Storm.status(g).odds==500)
		if i==9: assert(g.gate_ready() and g.Storm.status(g).odds==1000)
	assert(g.realm==1 and g.storm_bank<1e-6)
	g.from_dict(state)
	restart()
	sim.resume_game(2430.)
	assert(g.sub_level==9 and g.Storm.status(g).odds==1000 and g.storm_bank<1e-6)
	assert(g.Storm.attempt(sim).won and g.realm==2 and g.sub_level==1)
	sim.advance(188*60)
	assert(g.gate_ready() and g.Storm.status(g).odds==1000 and g.realm==2)
	print("PASS first layer 60s, gate 2160s, ready 2430s, live=offline, second gate 188min")
	return true

func equipment():
	fresh()
	for raw in [1.,2.,4.,8.,16.,32.]:
		var target=raw if raw<=2. else 2.+.25*log(raw/2.)/log(2.)
		assert(absf(g.effective_multiplier(raw)-target)<1e-9)
	var original=sim.gain
	g.cave_id="cave_04"
	sim.refresh()
	assert(is_equal_approx(sim.gain,original*2.25))
	sim.r.still_seconds=30000
	var won=sim.dungeon_gain(60,true)
	assert(sim.activate_imprint("still") and sim.sitting_rate>sim.gain)
	assert(sim.dungeon_gain(60,true)==won)
	var days=0.
	for i in range(4,9):
		fresh(i+1)
		g.cave_id="cave_04"
		g.talent_id="talent_tuna_mystic"
		g.gears.assign([{"uid":1,"template":"manual_trial_abyss","quality":14,"refine":9},{"uid":2,"template":"neck_trial_abyss","quality":14,"refine":5}])
		g.equipped_gear={"manual_1":1,"neck":2}
		sim.refresh()
		var relative=sim.gain*g.reference_seconds()/g.get_cultivation_required()
		days+=REF_HOURS[i]/(.807*16.*relative)
	days+=(REF_HOURS[0]+REF_HOURS[1]+12.+36.)/(.807*16.)
	assert(absf(days-68.0018864446)<.0001,str(days))
	print("PASS real high-end gear days=",days," | 4x cave shared, seal stays exclusive")
	return true

func dungeon():
	fresh()
	assert(sim.select(FOREST,true))
	var challenge=sim.battle()
	sim.resolve(FOREST,challenge,true,true)
	assert(g.cultivation==15. and sim.r.last_trial.cultivation==15.)
	fresh(9,8)
	g.cave_id="cave_04"
	sim.refresh()
	assert(sim.select(FOREST))
	var start=g.to_dict().duplicate(true)
	var chance=g.trial_cultivation()
	assert(is_equal_approx(chance,g.get_cultivation_required()/300.))
	for won in [true,false,true]:
		assert(sim.select(FOREST,true))
		var old=g.cultivation
		sim.resolve(FOREST,sim.battle(),won,true)
		assert(g.cultivation-old==(chance if won else 0.))
		assert(sim.current()==FOREST and sim.r.trial=="")
	assert(sim.r.spent==3 and not sim.select(FOREST,true))
	g.from_dict(start)
	restart()
	var m=sim.battle()
	var rate=sim.gain
	m.time=60
	sim.resolve(FOREST,m,true,false)
	assert(is_equal_approx(g.cultivation,rate*60*.68))
	m.time=60
	sim.resolve(FOREST,m,false,false)
	assert(is_equal_approx(g.cultivation,rate*60*1.03))
	fresh()
	assert(sim.select(FOREST))
	sim.advance(13)
	start=g.to_dict().duplicate(true)
	sim.advance(3600)
	var end=[g.get_step(),g.cultivation,g.get_power(),g.hp_max,sim.r.wins,sim.r.maps,sim.r.seed].duplicate(true)
	g.from_dict(start)
	restart()
	sim.resume_game(3600)
	assert(end==[g.get_step(),g.cultivation,g.get_power(),g.hp_max,sim.r.wins,sim.r.maps,sim.r.seed])
	assert(g.get_step()>1)
	print("PASS victories, defeats, challenges 25% / 30m, 3 charges, 1h live=offline, step=",g.get_step())
	return true

func attributes():
	fresh()
	var start=g.get_power()
	sim.advance(5)
	assert(g.hp_max==300. and g.growth_ticks()==0)
	sim.advance(1)
	assert(g.growth_ticks()==1 and g.hp_max==302. and g.get_power()>start)
	sim.advance(48)
	assert(g.growth_ticks()==9 and g.sub_level==1 and g.hp_max==318.)
	assert(g.total_cultivation()==54.)
	sim.advance(6)
	assert(g.sub_level==2 and g.growth_ticks()==0 and g.hp_max==360.)
	assert(g.cultivation==0. and g.total_cultivation()==60.)
	sim.cultivate(103.)
	assert(g.sub_level==3 and g.cultivation==13. and g.total_cultivation()==163.)
	var legacy=g.to_dict()
	legacy.auto_breakthrough=false
	legacy.auto_stop_realm=0
	legacy.cultivation=g.get_cultivation_required()+5.
	g.from_dict(legacy)
	assert(g.sub_level==4 and g.cultivation==5. and g.total_cultivation()==290.)
	assert(g._can_auto_break() and not g.to_dict().has("auto_stop_realm"))
	assert(MathUtils.grouped_total(10528.99)=="10,528")
	assert(MathUtils.grouped_total(g.total_at(g.LAST_STEP,0.)).count(",")==5)
	fresh(5)
	var hp=g.hp_max
	sim.cultivate(.63*g.get_cultivation_required())
	assert(g.growth_ticks()==6 and is_equal_approx(g.hp_max,hp*1.01))
	var after=g.get_power()
	g.current_slot=1
	assert(g.autosave())
	g.from_dict(saves.load_game(1))
	restart()
	assert(g.growth_ticks()==6 and after==g.get_power())
	sim.cultivate(g.get_cultivation_required()-g.cultivation)
	assert(g.growth_ticks()==0 and is_equal_approx(g.hp_max,hp*1.05))
	fresh(5,9)
	hp=g.hp_max
	sim.cultivate(g.get_cultivation_required()+g.Storm.capacity(g))
	assert(g.growth_ticks()==0 and hp==g.hp_max)
	assert(g.Storm.attempt(sim).won and is_equal_approx(g.hp_max,hp*1.2))
	fresh(9,8)
	sim.cultivate(g.get_cultivation_required())
	assert(g.at_limit() and g.trial_cultivation()==0.)
	assert(is_equal_approx(g.hp_max,2460.*pow(1.05,40)*pow(1.2,4)))
	sim.advance(500)
	assert(g.cultivation==0. and g.growth_ticks()==0)
	print("PASS total, 30/70 growth, legacy saves, HP +5% / +20%, gate and cap")
	return true
