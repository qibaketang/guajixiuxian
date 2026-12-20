extends "res://tests/lineage.gd"

func run():
	if not OS.get_environment("APPDATA").ends_with("BridgeTest"):
		quit(2)
		return
	Journey=load("res://journey.gd")
	Schools=load("res://core/systems/lineage.gd")
	Exam=load("res://core/systems/school_drill.gd")
	Saves=load("res://core/utils/save_utils.gd")
	g=root.get_node("GameState")
	var tower=load("res://core/systems/bridge_tower.gd")
	create(2)
	assert(not act("tower",2) and not act("tower",0))
	assert(Exam.attempt(sim,2,true).promoted)
	assert(tower.solve(sim,0,0).is_empty() and act("tower",2) and not act("tower",2))
	sim.select(FOREST)
	sim.advance(10)
	var snap=summarize()
	var items=g.item_counts.duplicate()
	for stage in 3:
		assert(tower.solve(sim,stage+1,0).is_empty())
		var scores=[]
		for choice in 3:
			scores.append(tower.solve(sim,stage,choice).score)
		print("TOWER ",stage," scores ",scores)
		var right=[1,0,2][stage]
		for choice in 3:
			if choice==right: continue
			assert(not tower.play(sim,stage,choice).won)
			assert(not act("tower_win",2,[stage,choice]))
		assert(tower.play(sim,stage,right).first)
		assert(not tower.play(sim,stage,right).first and line.row(2).court.tower==stage+1)
		save_reload()
		assert(line.row(2).court.tower==stage+1 and same(items,g.item_counts))
		assert(same(snap,summarize()))
	assert(sim.select(FOREST,true))
	assert(tower.play(sim,1,0).is_empty())
	print("TOWER PASS fixed battle results, retries, only one success per floor, no loot, attempts, clock, RNG or inventory changes")
	await root.get_node("AudioManager").drain()
	quit()
