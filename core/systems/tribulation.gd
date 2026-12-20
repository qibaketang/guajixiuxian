extends RefCounted
## 八次大境界雷劫。进度只由实际修为收入驱动，天气、演出和战斗的随机流相互独立。
static func rules() -> Dictionary:
	return DataDB.get_entry("progression","tribulation")

static func capacity(g) -> float:
	return g.get_cultivation_required()*rules().extra_percent[g.realm-1]/100.0

# 从原始修为中分出蓄势与封存两段。返回折损量，用于修行记录。
static func split(g) -> float:
	if not g.gate_ready(): return 0.
	var limit=g.get_cultivation_required()
	var extra=maxf(0.,g.cultivation-limit)
	g.cultivation=limit
	var cap=capacity(g)
	var total=g.storm_charge+extra
	g.storm_charge=minf(total,cap)
	if cap-g.storm_charge<cap*1e-11: g.storm_charge=cap
	var overflow=maxf(0.,total-cap)
	var income=overflow*rules().bank_factor
	g.storm_bank+=income
	return overflow-income

# 精确到千分之一，界面和判定使用同一个整数，未蓄满时绝不显示十成。
static func status(g) -> Dictionary:
	if not g.gate_ready(): return {}
	var cfg=rules()
	var index=g.realm-1
	var start=int(cfg.base_chance[index])*10
	var cap=capacity(g)
	var odds=1000 if g.storm_charge>=cap else mini(999,start+floori((1000-start)*g.storm_charge/cap+1e-8))
	var title=Enums.realm_name(g.realm+1)
	var positions=[]
	for i in g.SLOT_KEYS.size():
		if g.OPEN_AT[i]==g.realm+1: positions.append(g.SLOT_NAMES[g.SLOT_KEYS[i]])
	return {"target":title,"name":"九重天劫" if index==7 else title+"雷劫","odds":odds,"label":("%d%%"%(odds/10) if odds%10==0 else "%.1f%%"%(odds/10.)),
		"bolts":int(cfg.bolts[index]),"cap":cap,"bank":g.storm_bank,"remaining":maxf(0,cap-g.storm_charge),
		"loss":int(cfg.lose_levels),"opens":positions,"factor":float(cfg.bank_factor)}

static func attempt(sim) -> Dictionary:
	var g=sim.g
	if not g.has_save or sim.r.trial!="" or not g.gate_ready(): return {}
	var state=status(g)
	var dice=RandomNumberGenerator.new()
	dice.randomize()
	return _settle(sim,state,dice.randi_range(1,1000))

# Roll once and persist before any visual effect, including when skipping or exiting.
static func _settle(sim,state,roll:int) -> Dictionary:
	var g=sim.g
	if not g.has_save or sim.r.trial!="" or state.is_empty() or not g.gate_ready(): return {}
	var old=[g.realm,g.sub_level,g.cultivation,g.storm_charge,g.storm_bank,g.hp]
	var old_life={}
	var result=state.duplicate(true)
	result.before=g.get_realm_text()+"层"
	result.power=g.get_power()
	result.hp=g.hp_max
	result.won=roll<=state.odds
	g.storm_charge=0.
	g.storm_bank=0.
	if result.won:
		g.cultivation=state.bank
		g.set_realm(g.realm+1,1)
		g.try_auto_breakthrough()
	else:
		g.cultivation=0.
		g.set_realm(g.realm,maxi(1,g.sub_level-state.loss))
	g.recalculate_stats()
	sim.refresh()
	for key in sim.r.maps:
		var map=sim.r.maps[key]
		if map.get("life",0)>g.hp_max:
			old_life[key]=map.life
			map.life=g.hp_max
	if not g.autosave():
		g.cultivation=old[2]
		g.set_realm(old[0],old[1])
		g.storm_charge=old[3]
		g.storm_bank=old[4]
		g.recalculate_stats()
		g.hp=old[5]
		for key in old_life: sim.r.maps[key].life=old_life[key]
		sim.refresh()
		return {}
	result.after=g.get_realm_text()+"层"
	result.new_power=g.get_power()
	result.new_hp=g.hp_max
	return result
