extends "res://tests/river.gd"
## Materialise representative version 1 saves in a disposable sandbox.
## No copy of a player's personal save is ever required.
const FOREST="realm_forest"
var saves
var g

func upgrade(slot,from_world):
	view.start(slot,true)
	var sim=view.sim
	g.set_realm(4,1)
	g.recalculate_stats()
	sim.refresh()
	assert(sim.select(FOREST))
	var m=sim.battle()
	m.level=200
	m.best=199
	m.target=201
	m.retry=99
	sim.spawn(FOREST,m)
	sim.advance(2)
	g.crystal=1175
	if from_world:
		assert(sim.river.decide("w01","lamp"))
		assert(sim.river.market(0) and sim.river.buy(0) and sim.river.exhibit(0))
		var model=World.new()
		model.setup(g)
		model.explore(1)
		assert(model.teleport(4))
	view.leave()
	var old=saves.load_game(slot)
	old.format_version=1
	old.journey.erase("lineage")
	if not from_world: old.journey.erase("river")
	for key in ["method","martial","ward_used","moon_used","bamboo_used"]:
		old.journey.maps[FOREST].erase(key)
	old.last_save_time=Time.get_unix_time_from_system()
	assert(saves.save_game(slot,old))
	var path=saves._slot_path(slot)
	var check=path+(".before_lineage" if from_world else ".before_world")
	var new_test=not FileAccess.file_exists(check)
	var file_before=FileAccess.get_file_as_bytes(path if new_test else check)
	view.start(slot,false)
	await frames(3)
	assert(FileAccess.file_exists(check))
	assert(FileAccess.get_file_as_bytes(check)==file_before)
	assert(saves.load_game(slot).format_version>=2)
	assert(g.journey.has("lineage") and view.sim.lineage.state.home==6)
	assert(view.sim.battle().turn==old.journey.maps[FOREST].turn)
	for key in ["life","hp","target","retry","casts","level","best","focus"]:
		assert(view.sim.battle()[key]==old.journey.maps[FOREST][key],key)
	assert(view.sim.r.seed==old.journey.seed and g.crystal==old.crystal)
	if from_world:
		assert(view.sim.river.state.w01=="lamp" and view.sim.river.placed(0))
		assert(view.sim.river.knows(1))
		assert(view.sim.r.atlas.x==World.SITES[4][1].x)
	else: assert(not view.sim.river.state.has("letter"))
	view.sim.advance(1.)
	view.leave()
	view.start(slot,false)
	assert(FileAccess.get_file_as_bytes(check)==file_before)
	print("MIGRATION PASS ",check,"   saved combat, map, inventory, RNG, nonrotating backup")
	view.leave()

func route_parity():
	view.start(3,true)
	var sim=view.sim
	g.set_realm(4,1)
	g.recalculate_stats()
	sim.refresh()
	var line=sim.lineage
	assert(sim.select(FOREST))
	var m=sim.battle()
	m.level=200
	m.best=199
	sim.spawn(FOREST,m)
	sim.advance(1)
	var ref_state=g.to_dict().duplicate(true)
	sim.resume_game(28800)
	var control=[sim.r.maps.duplicate(true),sim.r.boxes.duplicate(true),sim.r.seed,g.crystal,g.cultivation,sim.r.wins]
	g.from_dict(ref_state)
	sim=load("res://journey.gd").new()
	sim.init()
	view.sim=sim
	view.show_page("世界")
	var model=view.atlas.model
	assert(model.explore(1) and model.teleport(4))
	assert(sim.river.visit("bridge",model) and sim.river.market(1))
	view.enter_market(1)
	assert(sim.river.decide("w02","cart"))
	sim.resume_game(28800)
	var observed=[sim.r.maps,sim.r.boxes,sim.r.seed,g.crystal,g.cultivation,sim.r.wins]
	assert(control==observed)
	print("WORLD PARITY PASS map visit, stall and letter vs no input over 28800s")
	view.show_page("搭配")
	line=sim.lineage
	assert(sim.choose_lineage(line.order("home",0)))
	sim.advance(7200)
	assert(line.state.method==0)
	view.build("推层",true)
	assert(sim.choose_lineage(line.order("method",0,-1)))
	view.build("推层",false)
	assert(line.state.method==0)
	view.sim.r.builds["静修"]={}
	assert(not line.state.builds.has("静修"))
	view.build("静修",false)
	assert(line.state.method==0)
	assert(sim.select(FOREST,true))
	var before=line.state.duplicate(true)
	view.build("挑战",true)
	assert(not sim.r.builds.has("挑战") and not sim.choose_lineage(line.order("home",1)))
	assert(before==line.state)
	print("LOADOUT PASS saved, pre-lineage preset, active trial locked")
	view.leave()

func run():
	if not OS.get_environment("APPDATA").ends_with("UpgradeRiverTest"): quit(2); return
	saves=load("res://core/utils/save_utils.gd")
	await isolated()
	g=view.g
	view.leave()
	await upgrade(1,false)
	await upgrade(2,true)
	route_parity()
	view.queue_free()
	await frames(5)
	await root.get_node("AudioManager").drain()
	quit()
