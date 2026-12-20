class_name LootSystem
## 新匣按秘境和档位选池。旧存档中五种通用匣走原有品质与保底规则。
## 同模板重复件保留较高品质，副本用于升星或功法修炼。

## 给玩家一个箱子
static func add_chest(chest_id: String, count: int = 1) -> void:
	if not DataDB.has_entry("chests", chest_id):
		return
	GameState.chests[chest_id] = int(GameState.chests.get(chest_id, 0)) + count
	EventBus.chest_changed.emit()


## 开一个箱子。返回这次开出的结果，界面拿它做展示：
##   { "quality": 品质编号, "gear": 道具实例或空字典, "duplicate": 是否重复,
##     "spirit_gain": 转成的灵蕴 }
static func open_chest(chest_id: String) -> Dictionary:
	var chest: Dictionary = DataDB.get_entry("chests", chest_id)
	if chest.is_empty():
		return {}

	var count: int = int(GameState.chests.get(chest_id, 0))
	if count <= 0:
		return {}

	GameState.chests[chest_id] = count - 1
	EventBus.chest_changed.emit()
	return _draw(chest_id,chest)

static func _draw(chest_id: String, chest: Dictionary, by_template=null) -> Dictionary:
	var template_id: String
	var quality: int
	if chest.has("pool"):
		var grade := int(chest.grade)
		var roll := randf()
		var rank := grade
		if roll < 0.03 + grade*0.025:
			rank += 1
		elif roll > 0.80:
			rank -= 1
		quality = clampi(rank*3+randi_range(0,2),0,14)
		template_id = chest.pool.pick_random()
	else:
		quality = _roll_quality(chest_id, chest)
		template_id = _roll_template(int(chest.get("tier", 1)))

	if template_id == "":
		return {"quality": quality, "gear": {}, "duplicate": false, "spirit_gain": 0}

	var existing={}
	if by_template!=null:
		existing=by_template.get(template_id,{})
	else:
		for found in GameState.gears:
			if found.template==template_id:
				existing=found
				break
	if not existing.is_empty():
		existing.quality = maxi(quality,int(existing.quality))
		existing.copies = int(existing.get("copies",0))+1
		var kind = DataDB.get_entry("gear",template_id).type
		if kind in ["manual","spell","mind"]:
			while existing.refine<9 and existing.copies>=existing.refine+1:
				existing.copies -= existing.refine+1
				existing.refine += 1
		return {"quality":quality,"gear":existing,"duplicate":true,"spirit_gain":0}

	# 新的：生成一件独立实例
	var inst: Dictionary = {
		"uid": GameState.gear_seq,
		"template": template_id,
		"quality": quality,
		"refine": 0, "copies":0, "nurture":0,
		"spirit": 0,
	}
	GameState.gear_seq += 1
	GameState.gears.append(inst)
	if by_template!=null: by_template[template_id]=inst
	else: EventBus.gear_changed.emit()

	return {"quality": quality, "gear": inst, "duplicate": false, "spirit_gain": 0}


## Stream a batch into a bounded summary instead of retaining one Dictionary
## per draw. No outside observer sees partial chest/gear notifications.
static func collect(sim,batch: Dictionary) -> Dictionary:
	var g=sim.g
	if not g.has_save or sim.r.trial!="" or batch.is_empty(): return {}
	var saved_chests=g.chests.duplicate()
	var saved_pity=g.chest_pity.duplicate()
	var seq=g.gear_seq
	var hp=g.hp
	var size=g.gears.size()
	var original={}
	var index={}
	for item in g.gears:
		original[item.uid]=[item.quality,item.refine,item.get("copies",null)]
		index[item.template]=item
	var result={"count":0,"records":{},"pairs":[],"wish":{},"power":g.get_power(),"rate":sim.sitting_rate}
	for id in batch:
		if not id is String or typeof(batch[id]) not in [TYPE_INT,TYPE_FLOAT]: continue
		var chest=DataDB.get_entry("chests",id)
		var n=mini(int(batch[id]),int(g.chests.get(id,0)))
		if n<=0 or chest.is_empty(): continue
		g.chests[id]-=n
		for i in n:
			var roll=_draw(id,chest,index)
			if roll.gear.is_empty(): continue
			result.count+=1
			var uid=roll.gear.uid
			if not result.records.has(uid):
				result.records[uid]={"count":0,"old":original[uid].slice(0,2) if uid in original else [-1,0],"best":-1,"chest":id}
			var entry=result.records[uid]
			entry.count+=1
			if roll.quality>entry.best:
				entry.best=roll.quality
				entry.chest=id
	if result.count==0:
		g.chests=saved_chests
		g.chest_pity=saved_pity
		return {}
	g.recalculate_stats()
	sim.refresh()
	if not g.autosave():
		g.chests=saved_chests
		g.chest_pity=saved_pity
		g.gear_seq=seq
		g.gears.resize(size)
		for item in g.gears:
			var prev=original[item.uid]
			item.quality=prev[0]
			item.refine=prev[1]
			if prev[2]==null: item.erase("copies")
			else: item.copies=prev[2]
		g.recalculate_stats()
		g.hp=hp
		sim.refresh()
		return {"error":"存档失败，宝匣与原有道具已还原"}
	var new_ids=[]
	for item in g.gears:
		if not original.has(item.uid): new_ids.append(item.template)
	for id in DataDB.get_all("combos"):
		var pair=DataDB.get_entry("combos",id)
		if not index.has_all(pair.needs): continue
		for template in pair.needs:
			if template in new_ids:
				result.pairs.append(id)
				break
	var wish=sim.Wish.info(sim)
	if not wish.is_empty():
		for template in wish.needs:
			if template in new_ids:
				result.wish=wish
				break
	result.power=g.get_power()-result.power
	result.rate=(sim.sitting_rate/result.rate-1.)*100. if result.rate>0 else 0.
	EventBus.chest_changed.emit()
	EventBus.gear_changed.emit()
	return result

## 连开。返回每次的结果数组
static func open_many(chest_id: String, count: int) -> Array:
	var results: Array = []
	var have: int = int(GameState.chests.get(chest_id, 0))
	var times: int = mini(count, have)
	for i in range(times):
		var r: Dictionary = open_chest(chest_id)
		if r.is_empty():
			break
		results.append(r)
	return results


## 抽品质：以箱子上限为锚，越接近上限越难。
## 保底逻辑也在这里：连开 10 个没出上限，第 10 个强制给上限
static func _roll_quality(chest_id: String, chest: Dictionary) -> int:
	var cap: int = ItemQuality.clamp_q(int(chest.get("cap", 0)))

	var pity: int = int(GameState.chest_pity.get(chest_id, 0)) + 1
	if pity >= 10:
		GameState.chest_pity[chest_id] = 0
		return cap
	GameState.chest_pity[chest_id] = pity

	var w_top: float = float(chest.get("weight_top", 7))
	var w_near: float = float(chest.get("weight_near", 25))
	var w_far: float = float(chest.get("weight_far", 68))

	# 远档再平分成 3 份：cap-2、cap-3、cap-4
	var roll: float = randf() * (w_top + w_near + w_far)
	if roll < w_top:
		return cap
	roll -= w_top
	if roll < w_near:
		return ItemQuality.clamp_q(cap - 1)

	var third: float = w_far / 3.0
	if roll < third:
		return ItemQuality.clamp_q(cap - 2)
	if roll < third * 2.0:
		return ItemQuality.clamp_q(cap - 3)
	return ItemQuality.clamp_q(cap - 4)


## 抽一件具体道具：按箱子阶级选模板。
## 规则：本阶模板权重 3，低一阶模板权重 1——所以打高阶秘境会明显多出高阶货
static func _roll_template(chest_tier: int) -> String:
	var candidates: Array[String] = []
	var weights: Array[float] = []
	var total: float = 0.0

	for id in DataDB.get_all("gear"):
		var tpl: Dictionary = DataDB.get_entry("gear", str(id))
		if tpl.has("school"): continue
		var t: int = int(tpl.get("tier", 1))
		if t > chest_tier:
			continue
		var w: float = 3.0 if t == chest_tier else 1.0
		candidates.append(str(id))
		weights.append(w)
		total += w

	if candidates.is_empty():
		return ""

	var roll: float = randf() * total
	for i in range(candidates.size()):
		roll -= weights[i]
		if roll <= 0.0:
			return candidates[i]
	return candidates[candidates.size() - 1]


## 按秘境阶级决定掉哪个箱子。返回箱子编号，空字符串表示这次没掉
static func roll_chest_drop(secret_realm_id: String) -> String:
	var realm: Dictionary = DataDB.get_entry("secret_realms", secret_realm_id)
	var tier: int = int(realm.get("tier", 1))

	# 每个秘境阶级一张掉率表：越高级的秘境，越容易给好箱子
	var table: Dictionary = {}
	match tier:
		1:
			table = {"chest_wood": 70.0, "chest_iron": 25.0, "chest_jade": 5.0}
		2:
			table = {"chest_iron": 55.0, "chest_jade": 35.0, "chest_gold": 10.0}
		_:
			table = {"chest_jade": 45.0, "chest_gold": 40.0, "chest_immortal": 15.0}

	var roll: float = randf() * 100.0
	var acc: float = 0.0
	for id in table:
		acc += float(table[id])
		if roll <= acc:
			return str(id)
	return ""
