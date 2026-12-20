extends "res://tests/reliquary.gd"
## Save refusal uses the normal serializer in a disposable environment. No
## real slot is set to a newer format and no files are deliberately corrupted.
func run():
	if not OS.get_environment("APPDATA").ends_with("OutfitRules"):
		quit(2)
		return
	db=root.get_node("DataDB")
	view=load("res://main.tscn").instantiate()
	root.add_child(view)
	view.set_process(false)
	await frames(2)
	view.start(2,true)
	g=view.g
	var sim=view.sim
	var rules=load("res://core/systems/outfit.gd")
	assert(not rules.pairing(sim,"rain").ready)
	g.set_realm(6,5)
	for place in ["forest","ravine","mountain","volcano","abyss"]: seed_items(place)
	for template in ["school_bamboo","school_spring"]:
		ids[template]=g.gear_seq
		g.gears.append({"uid":g.gear_seq,"template":template,"quality":0,"refine":0,"nurture":0,"copies":0,"spirit":0})
		g.gear_seq+=1
	g.recalculate_stats()
	sim.refresh()
	var snapshot=g.to_dict().duplicate(true)
	for id in db.get_all("combos"):
		var layout=rules.pairing(sim,id)
		assert(layout.ready and id in g.active_combos(layout.eq),id)
		assert(layout.eq.size()==2)
		assert(g.to_dict()==snapshot)
	var base=rules.pairing(sim,"tide")
	assert(rules.apply(sim,base) and sim.shield)
	assert(rules.pairing(sim,"tide").active)
	assert(not rules.pairing(sim,"tide").ready)
	g.equipped_gear.merge({"artifact_1":ids.artifact_volcano,"spell_1":ids.spell_forest,"spell_2":ids.spell_mountain,"spell_3":ids.spell_ravine,"weapon":ids.weapon_forest})
	sim.forge.state.visited=true
	sim.forge.state.active="artifact_volcano"
	g.recalculate_stats()
	sim.refresh()
	assert("shadow" in sim.combos)
	var safe=rules.pairing(sim,"burn")
	assert(safe.ready and "shadow" in g.active_combos(safe.eq))
	var forced=rules.pairing(sim,"burn",{"spell_volcano":"spell_3"})
	assert(forced.ready and "shadow" not in g.active_combos(forced.eq))
	assert(rules.store(sim,"推层"))
	var before=rules.current(sim)
	var empty=rules.with_gear(sim,{})
	assert(empty.temper=="" and rules.store(sim,"静修"))
	assert(sim.select("realm_forest"))
	var map=sim.battle()
	map.shield=43
	sim.tide_notice="回澜"
	sim.track("realm_ravine").shield=80
	g.hp=g.hp_max
	var before_hp=g.hp
	var manual=sim.lineage.state.manual
	g.current_slot=-1
	var snapshot_fail=g.to_dict().duplicate(true)
	empty.manual=true
	assert(not rules.apply(sim,empty))
	assert(g.to_dict()==snapshot_fail and sim.tide_notice=="回澜")
	assert(map.shield==43 and sim.r.maps.realm_ravine.shield==80)
	assert(sim.lineage.state.manual==manual and g.hp==before_hp)
	assert(not rules.store(sim,"挑战") and not sim.r.builds.has("挑战"))
	assert(not rules.store(sim,"推层") and rules.current(sim)==before)
	assert(not view.Change.commit(view,"mind",-1))
	assert(g.to_dict()==snapshot_fail and sim.shield and sim.forge.state.active=="artifact_volcano")
	print("ROLLBACK PASS refused saves restore gear, hp, temper, teaching, notice, 2 charges, preset fields")
	g.current_slot=2
	assert(rules.apply(sim,empty) and map.shield==0 and not sim.shield)
	assert(rules.store(sim,"挑战"))
	assert(rules.read_preset(sim,"挑战").saved and rules.read_preset(sim,"挑战").eq.is_empty())
	assert(rules.apply(sim,rules.read_preset(sim,"推层")))
	assert(rules.current(sim)==before and sim.shield)
	for bad in [{"spell_1":ids.spell_forest,"spell_2":ids.spell_forest},{"weapon":ids.armor_forest},{"ghost":1},{"mind":-888},{"mind":"not a uid"}]:
		sim.r.builds["静修"]=bad
		var legacy=rules.read_preset(sim,"静修")
		assert(legacy.error!="" and not rules.apply(sim,legacy))
		assert(rules.current(sim)==before)
	sim.r.builds["静修"]=before.eq.duplicate()
	sim.r.build_imprints.erase("静修")
	sim.forge.state.builds.erase("静修")
	sim.lineage.state.builds.erase("静修")
	assert(rules.read_preset(sim,"静修").kept.size()==3)
	assert(sim.select("realm_forest",true))
	var frozen=g.to_dict().duplicate(true)
	assert(not rules.apply(sim,empty) and not rules.store(sim,"静修"))
	assert(g.to_dict()==frozen)
	print("OUTFIT PASS 11 pairs, safe suggested slot, chosen loss, empty, legacy, mismatched, duplicate, trial lock")
	sim=null
	view.queue_free()
	await frames(3)
	await root.get_node("AudioManager").drain()
	quit()
