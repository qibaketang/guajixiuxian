extends SceneTree
## Only a disposable save root may run these checks.
var Storm
var Save
var Journey
const FOREST="realm_forest"
var g
var sim

func _initialize():
	run.call_deferred()

func fresh(realm,layer=9):
	g.current_slot=0
	g.reset_new_game()
	g.talent_id="talent_jingxin_common"
	g.set_realm(realm,layer)
	g.recalculate_stats()
	sim=Journey.new()
	sim.init()
	sim.rng.seed=8846
	sim.r.seed=str(sim.rng.state)

func run():
	if not OS.get_environment("APPDATA").ends_with("StormCore"):
		quit(2)
		return
	g=root.get_node("GameState")
	Storm=g.Storm
	Save=load("res://core/utils/save_utils.gd")
	Journey=load("res://journey.gd")
	for tier in range(1,9):
		fresh(tier,8)
		var start=[500,400,350,300,250,200,150,100][tier-1]
		var need=g.get_cultivation_required()
		sim.cultivate(need)
		assert(g.realm==tier and g.sub_level==9 and not g.gate_ready())
		assert(Storm.attempt(sim).is_empty())
		need=g.get_cultivation_required()
		var cap=Storm.capacity(g)
		sim.cultivate(need)
		assert(g.gate_ready() and Storm.status(g).odds==start)
		assert(g.try_auto_breakthrough()==0 and not g.try_breakthrough())
		var baseline=g.to_dict().duplicate(true)
		var total=g.total_cultivation()
		sim.cultivate(cap*.5)
		assert(g.total_cultivation()==total)
		var in_between=Storm.status(g)
		assert(in_between.odds==(start+1000)/2 and is_equal_approx(g.cultivation,need))
		var rng=sim.rng.state
		var success=Storm._settle(sim,in_between,in_between.odds)
		assert(success.won and g.realm==tier+1 and g.sub_level==1 and g.cultivation==0.)
		assert(is_equal_approx(g.total_cultivation(),total))
		assert(g.hp_max>success.hp and g.get_power()>success.power and rng==sim.rng.state)
		assert(Storm.attempt(sim).is_empty())
		g.from_dict(baseline)
		sim=Journey.new()
		sim.init()
		sim.cultivate(cap*.99999)
		var almost=Storm.status(g)
		assert(almost.odds==999 and almost.label=="99.9%")
		var loss=Storm._settle(sim,almost,1000)
		assert(not loss.won and g.realm==tier and g.sub_level==7)
		assert(g.total_cultivation()<total and g.total_cultivation()==g.total_at((tier-1)*9+6,0.))
		assert(g.hp_max<loss.hp and g.get_power()<loss.power)
		assert(g.storm_bank==0 and g.storm_charge==0 and g.cultivation==0)
		assert(Storm.attempt(sim).is_empty())
		fresh(tier)
		var bank=need*.18
		sim.cultivate(need+cap+2.*bank)
		assert(Storm.status(g).odds==1000 and is_equal_approx(g.storm_bank,bank))
		assert(g.total_cultivation()==total)
		var won=Storm.attempt(sim)
		assert(is_equal_approx(g.total_cultivation(),total+bank))
		assert(won.won and g.realm==tier+1 and g.sub_level==1)
		assert(is_equal_approx(g.cultivation,bank) and g.storm_bank==0. and g.storm_charge==0.)
		print("PASS ",tier," -> ",g.realm," | ",start/10,"% to 100%, force 99.9% miss, half overflow carried, one roll")
	fresh(9)
	assert(sim.cultivate(120.)==0 and Storm.status(g).is_empty())
	fresh(1,8)
	g.auto_breakthrough=false
	sim.cultivate(g.get_cultivation_required()*4.)
	assert(g.sub_level==8 and not g.gate_ready() and g.try_breakthrough() and g.gate_ready())
	assert(g.sub_level==9 and is_equal_approx(g.cultivation,g.get_cultivation_required()))
	assert(Storm.attempt(sim).won and g.realm==2 and not g.auto_breakthrough)
	fresh(1)
	sim.cultivate(2e12)
	assert(Storm.attempt(sim).won and g.realm==2 and g.sub_level==9 and g.gate_ready())
	assert(g.storm_bank>0)
	print("PASS manual layers, max realm and large bank stops before next major realm")
	fresh(1)
	sim.cultivate(g.get_cultivation_required())
	assert(sim.select(FOREST,true))
	assert(Storm.attempt(sim).is_empty() and g.gate_ready() and sim.r.spent==1)
	fresh(2)
	sim.cultivate(g.get_cultivation_required())
	assert(sim.select(FOREST))
	var m=sim.battle()
	m.level=45
	m.best=44
	m.life=g.hp_max
	var hp=g.hp_max
	var foe=m.foe.duplicate(true)
	g.current_slot=-1
	assert(Storm._settle(sim,Storm.status(g),1000).is_empty())
	assert(g.sub_level==9 and g.gate_ready() and g.hp_max==hp and m.life==hp)
	g.current_slot=0
	assert(not Storm._settle(sim,Storm.status(g),1000).won)
	assert(m.life==g.hp_max and m.life<hp and m.foe==foe and m.best==44 and m.level==45 and sim.current()==FOREST)
	print("PASS limited trial interlock, failed write rollback, battle continuity, HP cap")
	fresh(2)
	var sword=load("res://ui/visit_scroll.gd").gear(g,"weapon_forest","weapon",1)
	g.crystal=377
	g.chests={"forest1":3}
	g.current_slot=3
	g.recalculate_stats()
	sim.refresh()
	assert(sim.select(FOREST))
	sim.cultivate(g.get_cultivation_required()+Storm.capacity(g)*.45)
	var gate_before=Storm.status(g)
	assert(g.autosave())
	g.from_dict(Save.load_game(3))
	sim=Journey.new()
	sim.init()
	assert(gate_before.odds==Storm.status(g).odds)
	assert(not Storm._settle(sim,Storm.status(g),1000).won)
	var saved_miss=Save.load_game(3)
	assert(saved_miss.realm==2 and saved_miss.sub_level==7 and saved_miss.cultivation==0.)
	assert(saved_miss.storm_charge==0. and saved_miss.storm_bank==0.)
	assert(saved_miss.crystal==377 and saved_miss.chests.forest1==3)
	assert(saved_miss.equipped_gear.weapon==sword and saved_miss.gears[0].refine==1)
	assert(saved_miss.journey.active==FOREST and g.slot_unlocked("mind"))
	g.from_dict(saved_miss)
	sim=Journey.new()
	sim.init()
	assert(Storm.attempt(sim).is_empty() and g.get_realm_text()=="筑基七")
	sim.resume_game(8*3600)
	assert(g.gate_ready() and g.realm==2 and g.sub_level==9)
	print("PASS reloaded odds, persisted failure at 7, gear, chests, crystal, map unchanged, 8h retrain")
	for battle in [false,true]:
		fresh(1)
		if battle: assert(sim.select(FOREST))
		sim.cultivate(g.get_cultivation_required())
		var start=g.to_dict().duplicate(true)
		sim.advance(3600)
		var total=g.storm_bank
		var score=sim.r.wins
		assert(g.realm==1 and g.gate_ready() and total>0.)
		g.from_dict(start)
		sim=Journey.new()
		sim.init()
		sim.resume_game(3600)
		assert(g.realm==1 and g.gate_ready() and is_equal_approx(total,g.storm_bank))
		assert(sim.summary.after.storm.odds==1000 and sim.r.wins==score)
		g.current_slot=1
		assert(g.autosave())
		var data=Save.load_game(1)
		assert(data.format_version==3)
		g.from_dict(data)
		assert(Storm.status(g).odds==1000 and is_equal_approx(g.storm_bank,total))
		print("PASS offline=live, save=reload, battle ",battle," | ",score," wins, bank ",total)
	fresh(1)
	var old=g.to_dict()
	old.current_slot=2
	old.format_version=2
	old.erase("storm_bank")
	old.erase("storm_charge")
	old.cultivation=g.get_cultivation_required()+Storm.capacity(g)+180
	old.last_save_time=Time.get_unix_time_from_system()+60. # Clamp wall-clock elapsed to zero even on a slow machine.
	assert(Save.save_game(2,old))
	var main=load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.start(2,false)
	assert(g.gate_ready() and is_equal_approx(g.storm_bank,90.) and Save.load_game(2).format_version==3)
	assert(Save._read_valid(Save._slot_path(2)+".before_storm").format_version==2)
	main.queue_free()
	await process_frame
	await root.get_node("AudioManager").drain()
	print("STORM CORE PASS | 2->3 migration with original backup")
	quit()
