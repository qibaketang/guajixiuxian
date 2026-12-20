extends RefCounted
const Outfit=preload("res://core/systems/outfit.gd")
## Preview and commit use the same slot rules. A uid of -1 removes the target.
## Moving an equipped item into another occupied slot swaps the two items.
static func plan(v,slot,uid) -> Dictionary:
	var eq = v.g.equipped_gear.duplicate()
	var old = int(eq.get(slot,-1))
	var source = v.equipped_slot(uid) if uid!=-1 else ""
	if source!="":
		if old==-1: eq.erase(source)
		else: eq[source]=old
	if uid==-1: eq.erase(slot)
	else: eq[slot]=uid
	return eq

static func commit(v,slot,uid) -> bool:
	var g = v.g
	if not g.has_save or slot not in g.SLOT_KEYS: return false
	if v.sim.r.trial!="":
		v.tell("挑战中暂不可调整穿戴")
		return false
	if not g.slot_unlocked(slot):
		v.tell(g.SLOT_NAMES[slot]+" · "+g.slot_requirement_text(slot)+"境开放")
		return false
	var old = int(g.equipped_gear.get(slot,-1))
	if old==uid:
		v.tell("此处尚未穿戴" if uid==-1 else "已穿戴在此处")
		return false
	var item = g.find_gear(old if uid==-1 else uid)
	if item.is_empty(): return false
	var d = DataDB.get_entry("gear",item.template)
	if d.get("type","")!=g.slot_base(slot):
		v.tell("该道具无法穿戴在"+g.SLOT_NAMES[slot])
		return false
	var next = plan(v,slot,uid)
	var delta = v.compare_loadout(next)
	var active = v.sim.forge.state.active
	if not Outfit.apply(v.sim,Outfit.with_gear(v.sim,next)):
		v.tell("未能保存，已恢复原有穿戴")
		return false
	AudioManager.play_sfx("equip")
	var result = ("已卸下 " if uid==-1 else "已穿戴 ")+d.name+"    战力 %+.1f"%delta.power
	if delta.combos!="": result+="    "+delta.combos.replace("失去 ","失去组合 ")
	if active!=v.sim.forge.state.active: result+="    器性已停用"
	v.tell(result)
	return true
