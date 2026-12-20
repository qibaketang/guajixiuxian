extends RefCounted
## A multi-star upgrade is exactly the sum of the normal steps. Only the
## final state is published, and only after the save has succeeded.
static func eligible(item):
	if item.is_empty() or int(item.refine)<0 or int(item.refine)>=5: return false
	var category=DataDB.get_entry("gear",item.template).get("type","")
	return category in ["weapon","armor","hat","ring","boots","neck","artifact"]

static func cost(from,to):
	return (1<<int(to))-(1<<int(from))

static func highest(item):
	if not eligible(item): return int(item.get("refine",0))
	var rank=int(item.refine)
	while rank<5 and cost(item.refine,rank+1)<=int(item.get("copies",0)): rank+=1
	return rank

static func quote(g,item,to):
	if not eligible(item) or to<=item.refine or to>highest(item): return {}
	return {"uid":int(item.uid),"template":item.template,"quality":int(item.quality),
		"rank":int(item.refine),"copies":int(item.copies),"level":g.nurture_level(item),
		"target":to,"cost":cost(item.refine,to)}

static func commit(sim,proposal):
	if not sim.g.has_save or sim.r.trial!="" or proposal.is_empty(): return false
	var g=sim.g
	var item=g.find_gear(proposal.uid)
	if quote(g,item,proposal.target)!=proposal: return false
	var hp=g.hp
	var ok=true
	for level in range(proposal.rank,proposal.target):
		if not g.promote(item.uid,level,false):
			ok=false
			break
	if ok:
		sim.refresh()
		if g.autosave():
			EventBus.gear_changed.emit()
			return true
	item.refine=proposal.rank
	item.copies=proposal.copies
	g.recalculate_stats()
	g.hp=hp
	sim.refresh()
	return false
