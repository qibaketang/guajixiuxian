extends SceneTree
## T12. Compare equal equipment, fixed realm and random streams. No changes to player saves.
var g
var db
var journey

func _initialize():
	run.call_deferred()

func profile(realm,level,geared=false):
	g.reset_new_game()
	g.set_realm(realm,level)
	g.auto_breakthrough = false
	g.talent_id = "talent_jingxin_common"
	g.gears.append({"uid":1,"template":"weapon_forest","quality":0,"copies":0,"refine":0,"nurture":0,"spirit":0})
	g.equipped_gear.weapon = 1
	if geared: g.upgrades = {"rune_attack":4,"rune_defense":4,"rune_vitality":4}
	g.recalculate_stats()

func simulation(seed_value):
	var s=journey.new()
	s.init()
	s.rng.seed = seed_value
	s.r.root = "木"
	s.refresh()
	return s

func trial(id,progress):
	var wins = 0
	var rounds = 0
	var potions = 0
	for seq in 96:
		g.journey = {}
		g.item_counts.pill_heal_small = 3
		var s=simulation(147393+seq)
		s.track(id).best = progress
		assert(s.select(id,true))
		while s.r.trial!="": s.advance(1)
		wins += int(s.r.last_trial.won)
		rounds += s.r.last_trial.rounds
		potions += 3-g.item_counts.pill_heal_small
	return "%.1f%%/%.1fr/%.1fp"%[100.0*wins/96,rounds/96.0,potions/96.0]

func run():
	if not OS.get_environment("APPDATA").ends_with("BixiaoBalance"):
		quit(2)
		return
	g = root.get_node("GameState")
	db = root.get_node("DataDB")
	journey = load("res://journey.gd")
	var sea = db.get_entry("secret_realms","realm_abyss")
	var original = sea.scale
	var scales = [original] if not "--sweep" in OS.get_cmdline_user_args() else [.105,.108,.11,.112,.115,.12]
	for factor in scales:
		sea.scale = factor
		print("ABYSS scale=",factor)
		run_profiles()
	sea.scale = original
	print("ROUTE BALANCE PASS per scale 1920 trials + 40 continuous hours")
	quit()

func run_profiles():
	for profile_id in [[5,1,false],[5,1,true],[6,1,false],[7,1,false],[9,9,false]]:
		var lines = []
		for id in ["realm_volcano","realm_abyss"]:
			profile.callv(profile_id)
			var first = trial(id,0)
			var next = trial(id,100)
			var floors = []
			var wins = 0
			var coins = 0
			for n in 4:
				profile.callv(profile_id)
				var sim = simulation(2631+n)
				sim.select(id)
				sim.resume_game(3600)
				floors.append(sim.battle().best)
				wins += sim.session_wins
				coins += sim.session_coins
			assert(floors.min()>0 and wins>0 and coins>0)
			lines.append("%s %s  first=%s  after100=%s  1h best=%s avg.wins=%.1f avg.crystal=%.1f"%[g.get_realm_text()+("纹4" if profile_id[2] else ""),db.get_entry("secret_realms",id).name,first,next,str(floors),wins/4.0,coins/4.0])
		for line in lines: print(line)
