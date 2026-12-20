extends "res://tests/interaction.gd"
const ORDER={"starter":1,"forest3":510,"trial_mountain2":140,"volcano4":216,"chest_wood":12,"chest_immortal":21}
var g
var loot
func prepare():
	if is_instance_valid(view) and g.has_save: view.leave()
	view.start(2,true)
	for id in ORDER: g.chests[id]=ORDER[id]
	seed(20261129)

func state():
	return [g.chests,g.gears,g.gear_seq,g.chest_pity].duplicate(true)

func run():
	if not OS.get_environment("APPDATA").ends_with("LedgerRules"):
		quit(2)
		return
	loot=load("res://core/systems/loot_system.gd")
	view=load("res://main.tscn").instantiate()
	root.add_child(view)
	view.set_process(false)
	await frames(2)
	g=view.g
	prepare()
	for id in ORDER: loot.open_many(id,ORDER[id])
	var manual=state()
	print("Sequential inventory hash ",hash(manual))
	assert(hash(manual)==853759398)
	prepare()
	view.open_batch(ORDER)
	assert(manual==state())
	assert(view.box_count==900)
	var elapsed=Time.get_ticks_usec()
	g.chests.forest4=12000
	view.open_batch({"forest4":12000})
	print("12000 chests merged to ",view.drops.size()," in ",snappedf((Time.get_ticks_usec()-elapsed)/1000.,.1)," ms")
	assert(g.chests.forest4==0 and view.drops.size()==10)
	g.chests.forest4=120
	g.chests.chest_wood=27
	g.chests.trial_ravine4=123
	var old=view.drops.duplicate(true)
	g.current_slot=-1
	var saved=g.to_dict().duplicate(true)
	view.open_batch({"forest4":120,"chest_wood":27,"trial_ravine4":123})
	assert(g.to_dict()==saved and view.drops==old and view.box_count==12000)
	assert("还原" in view.note.text and view.page=="宝匣")
	assert(not view.set_wish("rain") and view.sim.r.wish=="")
	g.current_slot=2
	var sim=view.sim
	sim.r.wish={"invalid":"goal"}
	sim.init()
	assert(sim.r.wish=="")
	assert(not sim.Wish.choose(sim,"not_in_tables"))
	assert(sim.Wish.choose(sim,"artifact_trial_ravine"))
	assert(sim.Wish.info(sim).count==123)
	var before=sim.r.seed
	view.open_batch({"trial_ravine4":123})
	assert(view.loot_note.wish.complete and view.loot_note.wish.id=="artifact_trial_ravine")
	assert(sim.r.seed==before and g.equipped_gear.is_empty())
	var items=state()
	view.show_page("宝匣")
	view.show_page("开箱收获")
	assert(state()==items)
	view.leave()
	view.start(2,false)
	assert(view.sim.r.wish=="artifact_trial_ravine" and view.sim.Wish.info(view.sim).complete)
	print("LEDGER PASS 900 deterministic, 12000 merged, failure rollback, wish reload, no gear swap or battle RNG change")
	sim=null
	view.queue_free()
	await frames(5)
	await root.get_node("AudioManager").drain()
	quit()
