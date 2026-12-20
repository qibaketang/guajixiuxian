extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	if not OS.get_environment("APPDATA").ends_with("ChangshengAcceptance"):
		quit(2)
		return
	var g = root.get_node("GameState")
	for mode in ["cave","forest"]:
		g.reset_new_game()
		g.talent_id="talent_jingxin_common"
		g.gears.append({"uid":1,"template":"weapon_forest","quality":0,"copies":0,"refine":0,"nurture":0,"spirit":0})
		g.equipped_gear.weapon=1
		g.recalculate_stats()
		var sim=load("res://journey.gd").new()
		sim.init()
		sim.rng.seed=731
		sim.r.root="木"
		sim.refresh()
		if mode=="forest": sim.select("realm_forest")
		sim.offline=true
		var elapsed=0
		for target in [1800,28800,86400,604800,2592000]:
			sim.advance(target-elapsed)
			elapsed=target
			print(mode," ",target,"s ",g.get_realm_text()," power=",g.get_power()," max=",sim.track("realm_forest").best," wins=",sim.r.wins," coins=",g.crystal," boxes=",g.chests)
	print("PACING PASS")
	quit()
