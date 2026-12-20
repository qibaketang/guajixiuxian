extends RefCounted
## All outfit previews are read-only. Commit against the same set of slots, once.
const NAMES=["静修","推层","挑战"]

static func current(sim) -> Dictionary:
	return {"eq":sim.g.equipped_gear.duplicate(),"seal":sim.r.imprint,
		"method":sim.lineage.state.method,"temper":sim.forge.state.active}

static func valid(g,eq) -> bool:
	if not eq is Dictionary: return false
	var used={}
	for key in eq:
		if key not in g.SLOT_KEYS or not g.slot_unlocked(key): return false
		var raw=eq[key]
		if typeof(raw) not in [TYPE_INT,TYPE_FLOAT] or int(raw)!=raw or int(raw) in used: return false
		used[int(raw)]=true
		var item=g.find_gear(int(raw))
		if item.is_empty() or DataDB.get_entry("gear",item.template).get("type")!=g.slot_base(key): return false
	return true

static func usable(sim,eq,key) -> bool:
	if key=="": return true
	if not sim.forge.state.visited or key not in sim.Temper.EFFECTS: return false
	for slot in ["artifact_1","artifact_2"]:
		if slot in eq and sim.g.find_gear(int(eq[slot])).get("template")==key: return true
	return false

static func with_gear(sim,eq) -> Dictionary:
	var result=current(sim)
	result.eq=eq
	if not usable(sim,eq,result.temper): result.temper=""
	return result

static func read_preset(sim,title) -> Dictionary:
	var plan=current(sim)
	plan.saved=title in sim.r.builds
	plan.error=""
	plan.kept=[]
	plan.manual=false
	if not plan.saved: return plan
	var raw=sim.r.builds[title]
	if not valid(sim.g,raw):
		plan.error="有道具遗失或位置已锁定，请重新保存"
		return plan
	plan.eq={}
	for slot in raw: plan.eq[slot]=int(raw[slot])
	# A legacy preset may lack one or more of these choices. Missing data
	# must not silently unequip the seal or override auto-learning.
	var seal=sim.r.build_imprints.get(title)
	if seal=="" or (seal is String and sim.imprint_rank(seal)>0):
		plan.seal=seal
	else: plan.kept.append("道印")
	var method=sim.lineage.state.builds.get(title)
	if typeof(method) in [TYPE_INT,TYPE_FLOAT] and method==int(method) and sim.lineage.learned(int(method)):
		plan.method=int(method)
		plan.manual=true
	else: plan.kept.append("传承")
	var temper=sim.forge.state.builds.get(title)
	if usable(sim,plan.eq,temper):
		plan.temper=temper
	elif not usable(sim,plan.eq,plan.temper):
		plan.temper=""
	else: plan.kept.append("器性")
	return plan

static func store(sim,title) -> bool:
	if not sim.g.has_save or sim.r.trial!="" or title not in NAMES or not valid(sim.g,sim.g.equipped_gear): return false
	var fields=[sim.r.builds,sim.r.build_imprints,sim.lineage.state.builds,sim.forge.state.builds]
	var values=[sim.g.equipped_gear.duplicate(),sim.r.imprint,sim.lineage.state.method,sim.forge.state.active]
	var existed=[]
	var previous=[]
	for i in fields.size():
		existed.append(title in fields[i])
		previous.append(fields[i].get(title))
		fields[i][title]=values[i]
	if sim.g.autosave(): return true
	for i in fields.size():
		if existed[i]: fields[i][title]=previous[i]
		else: fields[i].erase(title)
	return false

static func apply(sim,plan) -> bool:
	var g=sim.g
	if not g.has_save or sim.r.trial!="" or not plan.get("error","").is_empty(): return false
	if not valid(g,plan.eq) or not usable(sim,plan.eq,plan.temper): return false
	if plan.seal!="" and sim.imprint_rank(plan.seal)==0: return false
	if not sim.lineage.learned(plan.method): return false
	var prev=current(sim)
	var manual=sim.lineage.state.manual
	var hp=g.hp
	# refresh() releases a stored 回澜 charge on every suspended map when
	# splitting the pair. Preserve those charges even on a failed disk write.
	var charges={}
	for id in sim.r.maps:
		if "shield" in sim.r.maps[id]: charges[id]=sim.r.maps[id].shield
	var notice=sim.tide_notice
	g.equipped_gear=plan.eq.duplicate()
	sim.r.imprint=plan.seal
	sim.lineage.state.method=plan.method
	if plan.get("manual",false): sim.lineage.state.manual=true
	sim.forge.state.active=plan.temper
	g.recalculate_stats()
	sim.refresh()
	if g.autosave():
		EventBus.gear_changed.emit()
		return true
	g.equipped_gear=prev.eq
	sim.r.imprint=prev.seal
	sim.lineage.state.method=prev.method
	sim.lineage.state.manual=manual
	sim.forge.state.active=prev.temper
	g.recalculate_stats()
	g.hp=hp
	sim.refresh()
	for id in charges: sim.r.maps[id].shield=charges[id]
	sim.tide_notice=notice
	return false

static func differences(sim,plan) -> Array:
	var result=[]
	var now=current(sim)
	for key in sim.g.SLOT_KEYS:
		if plan.eq.get(key,-1)!=now.eq.get(key,-1): result.append(key)
	for key in ["seal","method","temper"]:
		if plan[key]!=now[key]: result.append(key)
	return result

static func inventory(g) -> Dictionary:
	var owned={}
	for item in g.gears: owned[item.template]=int(item.uid)
	return owned

## Components already equipped stay in place. Suggest a free position before
## replacing anything. When every slot is busy, preserve active sets first.
static func pairing(sim,id,choices={},owned={}) -> Dictionary:
	var g=sim.g
	if owned.is_empty(): owned=inventory(g)
	var rule=DataDB.get_entry("combos",id)
	var plan=with_gear(sim,g.equipped_gear.duplicate())
	plan.parts=[]
	plan.missing=[]
	plan.locked=[]
	plan.active=id in sim.combos
	plan.ready=false
	plan.error=""
	if rule.is_empty():
		plan.error="未找到该组合"
		return plan
	for template in rule.needs:
		var kind=DataDB.get_entry("gear",template).type
		var uid=owned.get(template,-1)
		var options=[]
		var worn=""
		var preferred=""
		var best_score=-1000
		var first=""
		for key in g.SLOT_KEYS:
			if g.slot_base(key)!=kind: continue
			if first=="": first=key
			if not g.slot_unlocked(key): continue
			options.append(key)
			if uid==-1: continue
			if plan.eq.get(key)==uid: worn=key
			var test=plan.eq.duplicate()
			test[key]=uid
			var score=100 if key not in plan.eq else 0
			score+=g.active_combos(test).size()*10
			if not usable(sim,test,plan.temper): score-=5
			if score>best_score:
				best_score=score
				preferred=key
		if choices.get(template) in options: preferred=choices[template]
		if worn!="": preferred=worn
		if uid==-1: plan.missing.append(template)
		if options.is_empty() and first!="": plan.locked.append(first)
		if preferred!="" and uid!=-1: plan.eq[preferred]=uid
		plan.parts.append({"id":template,"uid":uid,"options":options,"slot":preferred,"worn":worn,"first":first})
	plan.ready=not plan.active and plan.missing.is_empty() and plan.locked.is_empty() and id in g.active_combos(plan.eq) and valid(g,plan.eq)
	if not plan.ready: plan.eq=g.equipped_gear.duplicate()
	if not usable(sim,plan.eq,plan.temper): plan.temper=""
	return plan
