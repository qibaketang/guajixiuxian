extends SceneTree
# 12,000 equivalent hours per sample. Condition on 192,000 base drops and simulate
# both subsequent independent rolls. Check the time-based chance separately.
func _initialize():
	run.call_deferred()

func run():
	if not OS.get_environment("APPDATA").ends_with("ChangshengAcceptance"):
		quit(2)
		return
	var rules=load("res://journey.gd")
	var hours=12000.0
	for duration in [1,6,20,60,120]:
		assert(is_equal_approx(3600.0/duration*rules.base_drop_chance(duration,0),16.0))
	var gen=RandomNumberGenerator.new()
	for level in [1,1001,5001,10001,20001]:
		var odds=rules.weights(level)
		var more=rules.extra_chance(level)
		var trials=int(hours*16)
		var expected4=trials*(1+more)*odds[3]
		var expected5=trials*(1+more)*odds[4]
		print("Level ",level," expected %.2f / %.2f. Mean interval %.2f h / %.2f h."%[expected4,expected5,hours/expected4,hours/expected5])
		for n in [191,853,2026]:
			gen.seed=n
			var tiers=[0,0,0,0,0]
			for i in trials:
				var total=2 if gen.randf()<more else 1
				for j in total: tiers[rules.pick_grade(gen.randf(),level)]+=1
			print(n," => ",tiers)
			assert(abs(tiers[3]-expected4)<6*sqrt(expected4) and abs(tiers[4]-expected5)<6*sqrt(expected5))
	print("DROP SIMULATION PASS")
	quit()
