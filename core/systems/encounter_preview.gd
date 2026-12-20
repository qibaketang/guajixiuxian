extends RefCounted
## Matched, fixed samples for comparing actual owned loadouts. Never reads the
## campaign RNG and never calls select, advance, resolve, use_item or reward.
const Outfits=preload("res://core/systems/outfit.gd")
const SAMPLES=12
const CURRENT="当前"
const SEEDS=[10141,99277,43009,13597,22579,35621,54547,80017,17011,87869,63487,72053]
class Fighter:
	var hp_max=0.
	var defense=0.
	var attack=0.
	var item_counts={}

static func target(sim,id,trial=false):
	if sim.r.trial!="" or not DataDB.has_entry("secret_realms",id): return {}
	var region=DataDB.get_entry("secret_realms",id)
	if sim.g.realm<int(region.min_realm): return {}
	var progress=sim.r.maps.get(id,{})
	var frontier=int(progress.get("target",0))
	var level=int(progress.get("level",1))
	if trial: level=sim.challenge_level(id)
	elif frontier>0: level=frontier
	return {"id":id,"level":level,"trial":trial,"foe":sim.enemy(id,{"level":level},trial),
		"pills":int(sim.g.item_counts.get("pill_heal_small",0)) if trial else 0}

static func roster(sim):
	var options={CURRENT:Outfits.current(sim)}
	for title in Outfits.NAMES:
		var plan=Outfits.read_preset(sim,title)
		if not plan.saved or plan.error!="": continue
		options[title]=plan
	return options

static func fighter(sim,plan,encounter):
	var dummy=sim.get_script().new()
	dummy.g=Fighter.new()
	dummy.r={"trial":encounter.id if encounter.trial else "","active":encounter.id}
	dummy.river.state={"peril":true,"cleanse":true}
	dummy.lineage.state={"method":plan.method}
	dummy.forge.state={"active":plan.temper}
	var stats=sim.g.stats_with(plan.eq)
	dummy.g.attack=stats.attack
	dummy.g.defense=stats.defense
	dummy.g.hp_max=stats.hp_max
	var items={}
	for k in plan.eq: items[k]=sim.g.find_gear(plan.eq[k])
	dummy.use_profile(sim.combat_profile(items,plan.eq,plan.seal))
	return dummy

static func run_one(dummy,encounter,dice,detailed=false):
	dummy.rng.seed=dice
	dummy.g.item_counts["pill_heal_small"]=encounter.pills
	var m={"level":encounter.level}
	dummy.spawn(encounter.id,m)
	var trace=[]
	while m.turn<120 and m.hp>0 and m.life>0:
		var healing=dummy.needs_heal(m)
		if healing:
			m.life=minf(dummy.g.hp_max,m.life+dummy.g.hp_max*.3)
			dummy.g.item_counts.pill_heal_small-=1
		var msg=dummy.play_round(m)
		if detailed:
			trace.append({"turn":m.turn,"hero":maxf(0,m.life),"foe":maxf(0,m.hp),"line":("服丹   " if healing else "")+msg})
	return {"won":m.hp<=0,"rounds":m.turn,"hero":maxf(0,m.life),"foe":maxf(0,m.hp),"trace":trace,
		"pills":encounter.pills-dummy.g.item_counts.pill_heal_small,
		"timeout":m.turn>=120 and m.life>0 and m.hp>0}

static func compare(sim,encounter,detailed=false):
	if encounter.is_empty() or sim.r.trial!="": return {}
	var reports={}
	var options=roster(sim)
	for title in options:
		var plan=options[title]
		var bot=fighter(sim,plan,encounter)
		var total=0
		var wins=0
		var remain=0.
		var pills=0
		var timeouts=0
		var trials=[]
		for i in SAMPLES:
			var result=run_one(bot,encounter,SEEDS[i],detailed)
			if result.won: wins+=1
			if result.timeout: timeouts+=1
			total+=result.rounds
			pills+=result.pills
			remain+=result.hero/bot.g.hp_max if result.won else -result.foe/encounter.foe.max
			trials.append(result)
		reports[title]={"wins":wins,"turns":float(total)/SAMPLES,"pills":float(pills)/SAMPLES,"timeouts":timeouts,
			"hp":bot.g.hp_max,"attack":bot.g.attack,"defense":bot.g.defense,"speed":bot.attributes["速度"],
			"samples":trials,"margin":100.*remain/SAMPLES,"pairs":bot.combos,"plan":plan}
	return reports
