extends "res://tests/outfit_ui.gd"
const PLACE="realm_forest"
var Drill
var Outfit

func check_exact(place,trial):
	var start=g.to_dict().duplicate(true)
	var dice=sim.rng.state
	var samples=Drill.target(sim,place,trial)
	assert(not samples.is_empty())
	var estimates=Drill.compare(sim,samples)
	assert(estimates==Drill.compare(sim,samples))
	assert(g.to_dict()==start and sim.rng.state==dice)
	assert(estimates.size()==3)
	assert(estimates["当前"].samples==estimates["挑战"].samples)
	for i in Drill.SAMPLES:
		var plan=estimates["当前"]
		var check=plan.samples[i]
		g.from_dict(start.duplicate(true))
		sim=load("res://journey.gd").new()
		view.sim=sim
		sim.init()
		assert(sim.select(place,trial))
		if not trial:
			var m=sim.battle()
			m.level=samples.level
			m.target=m.level
			m.best=m.level-1
			m.retry=0
			sim.spawn(place,m)
		sim.rng.seed=Drill.SEEDS[i]
		var pills=g.item_counts.get("pill_heal_small",0)
		for j in check.rounds:
			sim.step()
			if j+1<check.rounds: assert(sim.battle().turn==j+1)
		var done=sim.journal.last
		assert(not done.is_empty() and done.win==check.won and done.rounds==check.rounds,str(place," ",i))
		assert(done.life==check.hero and done.hp==check.foe,str(done," ",check))
		assert(pills-g.item_counts.get("pill_heal_small",0)==check.pills)
		assert(done.rows.size()==mini(5,done.rounds))
	g.from_dict(start.duplicate(true))
	sim=load("res://journey.gd").new()
	view.sim=sim
	sim.init()

func endurance():
	var saved=g.to_dict().duplicate(true)
	var slot=saved.current_slot
	var original=sim.r.seed
	sim.select(PLACE)
	sim.resume_game(28800)
	var expectation=sim.r.encounters.duplicate(true)
	var economy=[g.crystal,g.cultivation,sim.r.maps,sim.r.boxes,sim.r.seed,g.gears].duplicate(true)
	var byte_count=JSON.stringify(expectation).to_utf8_buffer().size()
	assert(byte_count<10000)
	var old_seed=sim.r.seed
	g.from_dict(saved.duplicate(true))
	g.current_slot=slot
	sim=load("res://journey.gd").new()
	view.sim=sim
	sim.init()
	assert(sim.r.seed==original)
	sim.select(PLACE)
	sim.advance(14400)
	assert(g.autosave())
	var util=load("res://core/utils/save_utils.gd")
	g.from_dict(util.load_game(slot))
	sim=load("res://journey.gd").new()
	view.sim=sim
	sim.init()
	sim.advance(14400)
	assert(old_seed==sim.r.seed)
	var actual=[g.crystal,g.cultivation,sim.r.maps,sim.r.boxes,sim.r.seed,g.gears]
	assert(same(actual,economy))
	assert(same(sim.r.encounters,expectation))
	sim.r.encounters={"loss":{PLACE:{"win":false}},"gates":{},"trial":[],"tail":{PLACE:[true,[1],{},null]}}
	sim.init()
	assert(sim.journal.state.loss.is_empty() and sim.journal.state.tail.is_empty() and sim.journal.state.trial.is_empty())
	print("MEMORY PASS capped offline vs 2x4h with reload, RNG, equipment, loot, pending turns identical, damaged notes ignored. bytes ",byte_count)

func run():
	if not OS.get_environment("APPDATA").ends_with("EncounterRules"):
		quit(2)
		return
	prefs=root.get_node("SettingsManager")
	prefs.interface_motion=false
	db=root.get_node("DataDB")
	Drill=load("res://core/systems/encounter_preview.gd")
	Outfit=load("res://core/systems/outfit.gd")
	view=load("res://main.tscn").instantiate()
	root.add_child(view)
	view.set_process(false)
	await frames(2)
	view.start(2,true)
	g=view.g
	sim=view.sim
	var maps_before=sim.r.maps.duplicate(true)
	assert(Drill.target(sim,"realm_volcano",true).is_empty())
	sim.challenge_preview(PLACE)
	assert(sim.r.maps==maps_before)
	stock()
	g.auto_breakthrough=false
	g.item_counts.pill_heal_small=4
	sim.r.root="木"
	sim.rng.seed=925711
	sim.r.seed=str(sim.rng.state)
	sim.refresh()
	assert(Outfit.store(sim,"挑战"))
	assert(Outfit.apply(sim,Outfit.pairing(sim,"rain")))
	assert(Outfit.store(sim,"静修"))
	assert(Outfit.apply(sim,Outfit.read_preset(sim,"挑战")))
	var start=g.to_dict().duplicate(true)
	for id in db.get_all("secret_realms"):
		var m=sim.track(id)
		m.level=1000
		m.best=999
		m.target=1000
		m.retry=83
		sim.spawn(id,m)
		check_exact(id,false)
		check_exact(id,true)
	print("FORECAST PASS 5 realms x normal boss / trial x 12 seeds match live victory, rounds, HP, pills. All three outfits stable")
	g.from_dict(start)
	sim=load("res://journey.gd").new()
	view.sim=sim
	sim.init()
	endurance()
	print("FORECAST COMPLETE")
	sim=null
	view.queue_free()
	await frames(4)
	await root.get_node("AudioManager").drain()
	quit()

func same(left,right,path=""):
	if left is Dictionary and right is Dictionary:
		if left.size()!=right.size():
			print("SIZE ",path," ",left.keys()," vs ",right.keys())
			return false
		for k in left:
			if not right.has(k) or not same(left[k],right[k],path+"."+str(k)): return false
		return true
	if left is Array and right is Array:
		if left.size()!=right.size(): return false
		for i in left.size():
			if not same(left[i],right[i],path+"."+str(i)): return false
		return true
	if left!=right:
		print("DIFF ",path," ",left," vs ",right)
		return false
	return true
