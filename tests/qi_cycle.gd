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
	var q=m.qi
	check(q.kind==q.Form.NONE and q.flash==0. and q.reveal<0. and q.sky_shade()==Vector2.ZERO,reason)
	var frames=q.frames
	check(frames.index==-1 and not frames.front.is_visible_in_tree() and not frames.back.is_visible_in_tree(),
			reason+" (both planes clear)")

func near_limit(layer: int):
	g.cultivation=0.
	g.set_realm(1,layer)
	sim.refresh()
	# Use the current layer's rate so the next tick overshoots the threshold.
	g.cultivation=g.get_cultivation_required()-sim.sitting_rate*.5
	g.recalculate_stats()
	game.refresh()

func promotion(layer: int):
	near_limit(layer)
	var income=sim.sitting_rate
	var total=g.total_cultivation()
	tick()
	check(g.realm==1 and g.sub_level==layer+1,"automatic minor promotion")
	check(is_equal_approx(g.cultivation,income*.5),"overflow carried immediately")
	var q=m.qi
	var start=m.time
	advance_fx(.45)
	check(q.kind==q.Form.GENTLE and q.gather>0. and q.reveal<=0.,"small promotion gathers on every layer")
	var frames=q.frames
	check(frames.front.is_visible_in_tree() and frames.back.is_visible_in_tree(),"both planes visible")
	check(frames.front.texture!=null and frames.front.texture==frames.back.texture,"one shared frame texture")
	check(frames.front.region_enabled and frames.back.region_enabled and
			not frames.front.region_rect.intersects(frames.back.region_rect),"separate front and back frame regions")
	advance_fx(.36)
	check(q.flash>.9 and frames.index==24,"single palm pulse at frame 24")
	advance_fx(.27)
	check(q.kind==q.Form.GENTLE and q.reveal>0. and q.radiance>.95,"soft release on both odd and even layers")
	# A generic notification during the release cannot replace or restart it.
	m.awaken()
	advance_fx(.25)
	check(q.kind==q.Form.GENTLE and q.reveal>0. and frames.index>38,"notification preserves release")
	advance_fx(start+1.99-m.time)
	check(frames.index==59,"last frame before cutoff")
	advance_fx(.02)
	idle("promotion expired after 2 s")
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
	advance_fx(.4)
	idle("discovery does not play a promotion")
	sim.r.still_seconds=sim.still_thresholds[1]-1
	promotion(1)
	check(sim.discoveries.has("still"),"discovery and promotion on one tick")
	promotion(2)

	near_limit(3)
	tick()
	advance_fx(1.15)
	check(m.qi.kind!=0,"promotion active before leaving retreat")
	game.enter("realm_forest",false)
	check(not m.is_visible_in_tree(),"battle hides retreat")
	game.enter("",false)
	check(m.is_visible_in_tree(),"return to retreat")
	idle("no stale release after changing scenes")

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
	advance_fx(.4)
	idle("motion on does not replay a skipped promotion")

	m.in_ritual=true
	m.promote(1)
	advance_fx(.4)
	idle("trial lighting is separate from minor promotions")
	m.in_ritual=false

	near_limit(9)
	tick()
	check(g.gate_ready() and m.waiting,"ninth layer waits for a manual trial")
	idle("gate ready")
	g.storm_charge=g.Storm.capacity(g)-sim.sitting_rate*.5
	tick()
	check(g.Storm.status(g).odds==1000,"full trial charge")
	advance_fx(.4)
	idle("full trial charge is not a minor promotion")

	game.queue_free()
	await process_frame
	await root.get_node("AudioManager").drain()
	if not failed: print("QI CYCLE PASS: online promotions, discoveries, scene switch, motion and tribulation")
	quit(1 if failed else 0)
