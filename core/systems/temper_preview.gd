extends RefCounted
## A transparent comparison fixture. Same real action functions, two fresh
## copies of the build. No live ticks, loot, damage or RNG are consumed.
const Drill=preload("res://core/systems/school_drill.gd")
const T=preload("res://core/systems/artifact_temper.gd")
const SLOTS=["artifact_1","artifact_2"]

static func slot_for(sim,key):
	for slot in SLOTS:
		if sim.ability.get(slot,{}).get("template","")==key: return slot
	return ""

static func carried(sim,key):
	for item in sim.g.gears:
		if item.template==key: return item
	return {}

static func play(sim,key,enabled):
	var dummy=Drill.clone(sim,false)
	var selected=slot_for(sim,key)
	var borrowed=selected==""
	if borrowed:
		selected="artifact_1"
		var item=carried(sim,key)
		var q=item.get("quality",0)
		var stars=int(item.get("refine",0))
		var scale=1.+q*.05+stars*.12+sim.g.nurture_level(item)*.02
		dummy.ability[selected]={"name":DataDB.get_entry("gear",key).name,"stars":stars,"scale":scale,"template":key}
		if dummy.ability.get("artifact_2",{}).get("template","")==key: dummy.ability.erase("artifact_2")
	var attack=maxi(1,int(sim.g.hp_max*.025))
	var m=Drill.encounter(dummy,sim.lineage.state.method,sim.g.defense+attack,mini(280,int(sim.g.attack*.5)))
	T.start(m,key if enabled else "")
	m.poison=0
	m.life=sim.g.hp_max*.76
	for stat in ["暴击率","闪避","反击","控制命中","连击"]: dummy.attributes[stat]=0.
	dummy.attributes["命中"]=120.
	var turns=[]
	var sum_damage=0
	var target_events=[]
	var windows=[[],[]]
	var proc=0
	var fire=0
	for j in 12:
		var t=j+1
		var guard=t%3==0
		var slots=[]
		var before=m.temper_notes.size()
		if key=="artifact_trial_ravine" and t>=5: m.hp=m.foe.max*.45
		if key=="artifact_forest" and t in [4,5] and not m.spent_power: m.poison=1
		if not guard:
			for s in 2:
				var relic=dummy.ability.get(SLOTS[s],{})
				if relic.is_empty() or t%T.interval(relic.stars)!=0: continue
				slots.append(s)
				windows[s].append(t)
		var cast=dummy.ability.get("spell_"+str(int(m.casts)%4+1),{})
		var has_fire=not guard and cast.get("element","")=="火"
		var row=Drill.do_round(dummy,m)
		var lines=[]
		for k in range(before,m.temper_notes.size()):
			lines.append(m.temper_notes[k])
			target_events.append([t,m.temper_notes[k]])
		if m.spent_power and proc==0: proc=t
		if has_fire and t>proc and proc>0 and not fire: fire=t
		sum_damage+=row.damage
		turns.append({"number":t,"guard":guard,"slots":slots,"lines":lines,"hit":row.damage,
			"fire":has_fire,"first":proc==t,"spell":cast.get("name","") if not guard else ""})
	return {"turns":turns,"events":target_events,"windows":windows,"damage":sum_damage,
		"hp":ceili(m.life),"proc":proc,"fire":fire,"pending":m.pending,"slot":selected,"borrowed":borrowed}

static func compare(sim,key):
	var old=play(sim,key,false)
	var new=play(sim,key,true)
	new.reference=old.damage
	new.health_change=new.hp-old.hp
	return new
