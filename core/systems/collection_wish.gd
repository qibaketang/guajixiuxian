extends RefCounted
## One optional acquisition goal per campaign. Only the key is saved.
## All counts and destinations are derived from the current inventory.
const Rules=preload("res://core/systems/outfit.gd")
const Line=preload("res://core/systems/lineage.gd")

static func valid(id):
	if not id is String or id=="": return false
	if DataDB.has_entry("combos",id): return true
	var d=DataDB.get_entry("gear",id)
	return id in Line.BOOKS or DataDB.has_entry("secret_realms",d.get("source",""))

static func choose(sim,id) -> bool:
	if not sim.g.has_save or sim.r.trial!="" or (id!="" and not valid(id)): return false
	var old=sim.r.get("wish","")
	sim.r.wish=id
	if sim.g.autosave(): return true
	sim.r.wish=old
	return false

static func source(id):
	var d=DataDB.get_entry("gear",id)
	if d.has("school"): return Line.NAMES[int(d.school)]+" · 内门兑换"
	var region=DataDB.get_entry("secret_realms",d.get("source",""))
	if region.is_empty(): return "修士旧藏"
	return region.name+(" · 挑战秘藏" if "_trial_" in id else " · 普通匣")

static func contains(chest,id):
	return id in DataDB.get_entry("chests",chest).get("pool",[])

static func info(sim,id=""):
	if id=="": id=sim.r.get("wish","")
	if not valid(id): return {}
	var pairing=DataDB.has_entry("combos",id)
	var d=DataDB.get_entry("combos" if pairing else "gear",id)
	var needs=d.needs if pairing else [id]
	var owned=Rules.inventory(sim.g)
	var missing=[]
	var locations=[]
	var chests=[]
	var count=0
	for key in needs:
		if key in owned: continue
		missing.append(key)
		var loc=DataDB.get_entry("gear",key).source
		if loc not in locations: locations.append(loc)
		for chest in sim.g.chests:
			if chest in chests or sim.g.chests[chest]<=0 or not contains(chest,key): continue
			chests.append(chest)
			count+=int(sim.g.chests[chest])
	var have=needs.size()-missing.size()
	var worn=id in sim.combos if pairing else sim.g.wearing(id)
	var result={"id":id,"title":d.name,"pair":pairing,"needs":needs,"have":have,"total":needs.size(),
		"missing":missing,"chests":chests,"count":count,"locations":locations,"worn":worn,
		"complete":missing.is_empty(),"label":"","hint":"","next":""}
	if result.complete:
		result.label="已激活" if pairing else "已穿戴"
		if not worn: result.label="已集齐" if pairing else "已获得"
		result.hint="查看组合" if pairing else "查看道具"
	else:
		result.next=missing[0]
		result.label="%d / %d"%[have,needs.size()] if pairing else "未获得"
		result.hint=source(result.next)
		if count>0: result.hint="有 %d 只相关宝匣可开"%count
	return result
