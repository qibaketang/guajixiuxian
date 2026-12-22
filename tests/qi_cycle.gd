extends SceneTree
## Isolate APPDATA under QiReview. Run --headless --script res://tests/qi_cycle.gd.
## Drive the actual settlement tick separately from the presentation clock.

var game
var sim
var g
var m
var failed := false

func _initialize():
	run.call_deferred()

func check(ok: bool, message: String):
	if not ok:
		failed=true
		push_error("QI CYCLE: "+message)

func tick():
	var before=sim.r.seconds
	game.previous_tick=Time.get_ticks_msec()
	game._process(1.0)
	check(sim.r.seconds==before+1,"one online settlement tick")

func advance_fx(seconds: float):
	m.time+=seconds
	m.set_sky(sim.r.seconds)
	var q=m.qi
	check(q.gather>=0. and q.gather<=1. and q.flash>=0. and q.flash<=1.,"light intensity range")
	check(q.reveal==-1. or (q.reveal>=0. and q.reveal<=1.),"reveal range")

func idle(reason: String):
	advance_fx(0.)
	check(m.qi.kind==0 and m.qi.flash==0. and m.qi.reveal<0.,reason)

func near_limit(layer: int):
	g.cultivation=0.
	g.set_realm(1,layer)
	sim.refresh()
	# Use the current layer's rate so the next tick overshoots the threshold.
	g.cultivation=g.get_cultivation_required()-sim.sitting_rate*.5
	g.recalculate_stats()
	game.refresh()

func promotion(layer: int,kind: int):
	near_limit(layer)
	var income=sim.sitting_rate
	var total=g.total_cultivation()
	tick()
	check(g.realm==1 and g.sub_level==layer+1,"automatic minor promotion")
	check(is_equal_approx(g.cultivation,income*.5),"overflow carried immediately")
	advance_fx(.85)
	check(m.qi.kind==kind and m.qi.gather>0. and m.qi.reveal<=0.,"gather before reveal")
	advance_fx(.80)
	check(m.qi.flash>0.,"palm flash during release")
	advance_fx(1.1)
	check(m.qi.kind==kind and m.qi.reveal>0.,"expected moon or lotus")
	# A generic notification during the reveal cannot replace or restart it.
	m.awaken()
	advance_fx(.25)
	check(m.qi.kind==kind and m.qi.reveal>0.,"notification preserves reveal")
	advance_fx(2.2)
	idle("promotion expired after 5.1 s")
	check(is_equal_approx(g.total_cultivation(),total+income),"visual clock does not advance cultivation")

func run():
	if not OS.get_environment("APPDATA").ends_with("QiReview"):
		quit(2)
		return
	var settings=root.get_node("SettingsManager")
	settings.interface_motion=true
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.start(2,true)
	g=game.g
	sim=game.sim
	m=game.meditation
	m.set_process(false)
	g.talent_id="talent_fuyuan_yellow"
	sim.r.fraction=0.
	sim.refresh()
	check(game.page=="静修" and m.is_visible_in_tree(),"retreat is visible")
	idle("new save")

	# Exercise the discovery path in main._process, first alone and then on a promotion tick.
	sim.r.still_seconds=sim.still_thresholds[0]-1
	tick()
	check(sim.discoveries.has("still") and g.sub_level==1,"ordinary stillness discovery")
	advance_fx(2.6)
	idle("discovery does not play a promotion")
	sim.r.still_seconds=sim.still_thresholds[1]-1
	promotion(1,1)
	check(sim.discoveries.has("still"),"discovery and promotion on one tick")
	promotion(2,2)

	near_limit(3)
	tick()
	advance_fx(2.3)
	check(m.qi.kind!=0,"promotion active before leaving retreat")
	game.enter("realm_forest",false)
	check(not m.is_visible_in_tree(),"battle hides retreat")
	game.enter("",false)
	check(m.is_visible_in_tree(),"return to retreat")
	idle("no stale reveal after changing scenes")

	near_limit(4)
	tick()
	advance_fx(.6)
	check(m.qi.kind!=0,"promotion active before switching motion off")
	settings.interface_motion=false
	idle("motion off cancels gathering")
	near_limit(5)
	tick()
	check(g.sub_level==6,"motion off does not block progression")
	idle("no promotion while motion is off")
	settings.interface_motion=true
	advance_fx(2.4)
	idle("motion on does not replay a skipped promotion")

	m.in_ritual=true
	m.promote(1)
	advance_fx(2.6)
	idle("trial lighting is separate from minor promotions")
	m.in_ritual=false

	near_limit(9)
	tick()
	check(g.gate_ready() and m.waiting,"ninth layer waits for a manual trial")
	idle("gate ready")
	g.storm_charge=g.Storm.capacity(g)-sim.sitting_rate*.5
	tick()
	check(g.Storm.status(g).odds==1000,"full trial charge")
	advance_fx(2.6)
	idle("full trial charge is not a minor promotion")

	game.queue_free()
	await process_frame
	await root.get_node("AudioManager").drain()
	if not failed: print("QI CYCLE PASS: online promotions, discoveries, scene switch, motion and tribulation")
	quit(1 if failed else 0)
