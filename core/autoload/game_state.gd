extends Node
## 【全局状态】当前这一局游戏的全部数据，只存在这一份。
##
## 一句话理解：这是游戏的“账本”。
##   - 界面想显示修为，来这里查；
##   - 想扣晶石，调用这里的 spend_crystal()，而不是自己偷偷改。
## 所有数字只有一本账，就不会出现“界面显示 100、实际只有 80”的问题。
##
## 改动数据的规矩：本文件里的函数改完数值后，会通过 EventBus 广播一次，
## 关心的界面收到消息自动刷新。


# ==================== 玩家成长数据 ====================

## 当前大境界（Enums.Realm 的值）
var realm: int = Enums.Realm.QI_REFINING

## 当前小境界层数（1 到 9）
var sub_level: int = 1

## 当前修为
var cultivation: float = 0.0
# 九层圆满后，额外修为先积累把握，十成之后按比例封存。
var storm_charge := 0.0
var storm_bank := 0.0
const Storm = preload("res://core/systems/tribulation.gd")

## 晶石：游戏里的通用货币，用来买洞府、法宝
var crystal: int = 0

## 令牌：进入副本型秘境的门票
var journey: Dictionary = {}
var token_clock := 0.0
var token: int = 3

## 精力：在秘境里战斗会消耗，离线时缓慢恢复
var energy: float = 720.0

## 精力上限
var energy_max: float = 720.0

## 当前天赋的编号（在配置表 talents 里的键名），空字符串表示还没有天赋
var talent_id: String = ""

## 当前居住的洞府编号（在配置表 caves 里的键名）。开局住在不要钱的破窑
var cave_id: String = "cave_01"

## 已经买下的洞府编号列表
var owned_caves: Array[String] = ["cave_01"]

## 战斗属性：攻击、防御、气血上限
var attack: float = 42.0
var defense: float = 8.0
var hp_max: float = 300.0

## 玩家当前没有受伤时的气血（进战斗时以此为初始值）
var hp: float = 300.0

## 已拥有的法宝编号列表
var owned_items: Array[String] = []

## 当前装备的法宝编号列表（最多 4 个）
var equipped_items: Array[String] = []

## 消耗品的持有数量。结构：{ 物品编号: 数量 }，例如 { "pill_heal_small": 3 }
var item_counts: Dictionary = {}

## 在坊市买过的永久加成。结构：{ 物品编号: 已买次数 }，例如 { "rune_attack": 3 }
var upgrades: Dictionary = {}


# ==================== 进度标记 ====================

## 上次存档时的时间戳（秒）。下次打开游戏时用来计算离线了多久
var last_save_time: float = 0.0

## 是否已经开过档。主菜单用它决定“继续游戏”按钮能不能点
var has_save: bool = false


# ==================== 挂机设置 ====================

## 小境界修满后自动突破，默认开启。
var auto_breakthrough: bool = true

## 保留旧存档的停靠设置。无论是否停靠，大境界都只允许手动渡劫。
var auto_stop_realm: int = -1

## 是否正在挂机秘境。true 时战斗界面会自动出招、打完自动进下一轮
var idle_active: bool = false

## 正在挂机的秘境编号，空字符串表示没在挂机
var idle_realm_id: String = ""

## 这一趟挂机已经打完多少轮（退出挂机清零）
var idle_rounds: int = 0

## 当前使用的存档位（1~3）。自动存档要存回同一个位置，不能存到别的号上
var current_slot: int = 1


# ==================== 装备与宝箱 ====================

## 已获得的道具实例（武器、护甲、功法、法宝、阵法）。
## 每一条都是独立的一件东西，结构：
##   { "uid": 编号, "template": 模板编号, "quality": 0~14, "refine": 精炼等级, "spirit": 灵蕴 }
## 为什么用实例而不是“拥有几个”：同一把青锋剑，玄品和天品是完全不同的两件东西，
## 必须各自带自己的品质和精炼等级
var gears: Array[Dictionary] = []

## 已装备的东西。结构：{ 槽位名: uid }，例如 { "weapon": 3, "armor": 7 }
var equipped_gear: Dictionary = {}

## 尚未开启的宝箱。结构：{ 箱子编号: 数量 }，例如 { "chest_wood": 12 }
var chests: Dictionary = {}

## 开箱保底计数。结构：{ 箱子编号: 已经连开几个没出上限品质 }
var chest_pity: Dictionary = {}

## 装备实例的自增编号，保证每件东西都有唯一身份
var gear_seq: int = 1


# ==================== 对外方法：修改数据 ====================

## 新开一局时调用，把所有数据恢复成开局状态
func reset_new_game() -> void:
	journey = {}
	auto_stop_realm = -1
	auto_breakthrough = true
	realm = Enums.Realm.QI_REFINING
	sub_level = 1
	cultivation = 0.0
	storm_charge = 0.0
	storm_bank = 0.0
	crystal = 0
	token = 3
	token_clock = 0.0
	energy = energy_max
	_roll_talent()
	cave_id = "cave_01"
	owned_caves.clear()
	owned_caves.append("cave_01")
	defense = 8.0
	hp = 300.0
	owned_items.clear()
	equipped_items.clear()
	item_counts.clear()
	item_counts["pill_heal_small"] = 3
	upgrades.clear()
	gears.clear()
	equipped_gear.clear()
	chests.clear()
	chest_pity.clear()
	gear_seq = 1
	recalculate_stats()
	last_save_time = Time.get_unix_time_from_system()
	has_save = true
	_notify_all()


## 开局抽天赋。品阶越高的天赋越难抽到。
## 只在已有天赋的品阶中抽取，权重按比例归一。
func _roll_talent() -> void:
	var quality_weights: Dictionary = {
		Enums.Quality.COMMON: 50.0,
		Enums.Quality.YELLOW: 35.0,
		Enums.Quality.MYSTIC: 12.0,

	}
	var quality: int = MathUtils.pick_weighted(quality_weights)

	# 找出该品阶的所有天赋，再从中随机抽一个
	var candidates: Array[String] = []
	for id in DataDB.get_all("talents"):
		if int(DataDB.get_entry("talents", id).get("quality", 0)) == quality:
			candidates.append(id)

	if candidates.is_empty():
		talent_id = "talent_jingxin_common"
		return
	talent_id = candidates[randi() % candidates.size()]


## 增加修为。参数：增加多少
func add_cultivation(amount: float) -> void:
	credit(amount)
	EventBus.cultivation_changed.emit(cultivation, get_cultivation_required())


func gate_ready() -> bool:
	return sub_level==9 and realm<Enums.Realm.TRIBULATION and cultivation>=get_cultivation_required()

func credit(amount: float) -> float:
	if amount<=0 or at_limit(): return 0.
	var required := get_cultivation_required()
	var previous := growth_ticks(required)
	cultivation+=amount
	# 消除逐秒累加在整层边界留下的浮点尾差。
	if cultivation < required and required - cultivation <= required * 1e-10:
		cultivation = required
	var credited := amount - Storm.split(self)
	if previous != growth_ticks(required):
		recalculate_stats()
	return credited
## 存档仍用境界和层数，回归记录和实时结算共用同一进度终点。
const LAST_STEP := Enums.Realm.TRIBULATION * 9 - 1

func at_limit(step: int = -1) -> bool:
	return (get_step() if step < 0 else step) >= LAST_STEP

## 只从当前进度推导，不保存已发放次数。最后一份在正式突破时计入。
func growth_ticks(required: float = 0.0) -> int:
	if sub_level >= 9: return 0
	if required <= 0.0: required = get_cultivation_required()
	return clampi(floori(cultivation / required * 10.0 + 1e-9), 0, 9)


## 设置境界。参数：大境界，小境界层数
func set_realm(new_realm: int, new_sub_level: int) -> void:
	if realm!=new_realm or sub_level!=new_sub_level:
		storm_charge=0.
		storm_bank=0.
	realm = new_realm
	sub_level = new_sub_level
	Storm.split(self)
	EventBus.realm_changed.emit(realm, sub_level)
	EventBus.cultivation_changed.emit(cultivation, get_cultivation_required())


## 花费晶石。够扣就扣掉并返回 true；不够就不动并返回 false。
## 调用方根据返回值决定要不要真的把东西给玩家
func spend_crystal(amount: int) -> bool:
	if crystal < amount:
		return false
	crystal -= amount
	EventBus.crystal_changed.emit(crystal)
	return true


## 增加晶石
func add_crystal(amount: int) -> void:
	crystal += amount
	EventBus.crystal_changed.emit(crystal)


## 花费一枚令牌。成功返回 true
func spend_token() -> bool:
	if token <= 0:
		return false
	token -= 1
	EventBus.token_changed.emit(token)
	return true


## 增加令牌（不超过上限 6）
func add_token(amount: int = 1) -> void:
	token = mini(token + amount, 6)
	EventBus.token_changed.emit(token)


## 消耗精力。够扣返回 true
func spend_energy(amount: float) -> bool:
	if energy < amount:
		return false
	energy -= amount
	EventBus.energy_changed.emit(energy)
	return true


## 恢复精力（不超过上限）
func add_energy(amount: float) -> void:
	energy = minf(energy + amount, energy_max)
	EventBus.energy_changed.emit(energy)


## 取得当前境界名，例如“炼气三层”
func get_realm_text() -> String:
	return realm_text_at(sub_level)

func realm_text_at(layer: int) -> String:
	var cn: Array[String] = ["一", "二", "三", "四", "五", "六", "七", "八", "九"]
	var sub_text: String = cn[clampi(layer - 1, 0, 8)] if realm != Enums.Realm.MORTAL else ""
	return Enums.realm_name(realm) + sub_text


## 取得“已经走了多少小步”。炼气一层 = 0，炼气九层 = 8，筑基一层 = 9，依此类推。
## 【要注意】境界枚举里“凡人”是 0，炼气是 1，所以要先减 1 才是真正的第几大境界，
## 否则开局会被当成“已经修到第 9 步”，突破需求会直接变成 2307 而不是 60
func get_step() -> int:
	var realm_index: int = maxi(realm - 1, 0)
	return realm_index * 9 + (sub_level - 1)


## 取得突破当前小境界需要多少修为。
## 公式：基础值 60 × 1.5 的(已走步数)次方。
## 每层修为按原公式保留。实际基础时长由 progression.json 控制。
func get_cultivation_required() -> float:
	return 60.0 * pow(1.5, get_step())


## 取得洞府带来的打坐倍率
func get_cave_mult() -> float:
	if cave_id == "" or not DataDB.has_entry("caves", cave_id):
		return 1.0
	return float(DataDB.get_entry("caves", cave_id).get("cultivation_mult", 1.0))


## 取得天赋带来的打坐倍率
func get_talent_mult() -> float:
	if talent_id == "":
		return 1.0
	return float(DataDB.get_entry("talents", talent_id).get("cultivation_mult", 1.0))


## 表内分钟是参考配装耗时。固定基准与玩家实际穿戴分开，换装不会改变需求量。
func reference_seconds() -> float:
	var stages: Array = DataDB.get_entry("progression","cultivation").reference_minutes
	if realm<1 or realm>stages.size(): return GameConst.MEDITATE_SECONDS_PER_LEVEL
	var levels: Array = stages[realm-1]
	# 最后九层仅保留上一次进阶的理论速率，便于比较装备。结算在 at_limit 截止。
	return 60.0 * float(levels[mini(sub_level, levels.size())-1])

func reference_multiplier() -> float:
	var factors: Array = DataDB.get_entry("progression","cultivation").reference_multiplier
	return float(factors[clampi(realm-1, 0, factors.size()-1)])

func base_seconds() -> float:
	return reference_seconds() * reference_multiplier()

func raw_multiplier(gear_bonus: float, rain: bool, cave: float = -1.0) -> float:
	if cave < 0.0: cave = get_cave_mult()
	return cave * get_talent_mult() * (1.0 + gear_bonus) * (1.25 if rain else 1.0)

## 仅修为的通用倍率递减。道印、宗门与静修专属组合在 Journey 单独结算。
func effective_multiplier(raw: float) -> float:
	var cfg := DataDB.get_entry("progression","cultivation")
	var reference := reference_multiplier()
	var threshold: float = reference * cfg.linear_until
	if raw <= threshold: return raw
	return threshold + reference * cfg.bonus_per_double * log(raw / threshold) / log(2.0)

func cultivation_multiplier(gear_bonus: float, rain: bool, cave: float = -1.0) -> float:
	return effective_multiplier(raw_multiplier(gear_bonus, rain, cave))

func trial_cultivation() -> float:
	if at_limit(): return 0.0
	var cfg := DataDB.get_entry("progression","cultivation")
	return get_cultivation_required() * minf(cfg.trial_fraction, 60.0 * cfg.trial_reference_minutes / reference_seconds())

func active_combos(eq: Dictionary) -> Array:
	var templates = {}
	for uid in eq.values():
		templates[find_gear(int(uid)).get("template","")] = true
	var matches = []
	var rules = DataDB.get_all("combos")
	for key in rules:
		if templates.has_all(rules[key].needs): matches.append(key)
	return matches

func get_cultivation_rate() -> float:
	var gain := cultivation_multiplier(gear_totals().cult_pct, "rain" in active_combos(equipped_gear))
	return get_cultivation_required() / base_seconds() * gain

## 炼气至化神一层保留每层 +18、+2、+60。此后每八个小境界接一次大境界突破。
## 每一成修为按本层起始基础值发放，装备和灵纹不参与这次插值。
func realm_stats() -> Dictionary:
	var cfg := DataDB.get_entry("progression","combat_growth")
	var origin := (int(cfg.compound_from_realm) - 1) * 9
	var step := get_step()
	var progress := growth_ticks() / 10.0
	var level := minf(step + progress, origin)
	var factor := 1.0
	if step >= origin:
		var majors := floori((step - origin) / 9.0)
		var minors := step - origin - majors
		factor = pow(cfg.major_factor, majors) * pow(cfg.minor_factor, minors)
		factor *= 1.0 + (cfg.minor_factor - 1.0) * progress
	return {"attack":(42.0 + 18.0 * level) * factor, "defense":(8.0 + 2.0 * level) * factor,
		"hp":(300.0 + 60.0 * level) * factor}


func recalculate_stats() -> void:
	var s: Dictionary = stats_with(equipped_gear)
	attack = float(s["attack"])
	defense = float(s["defense"])
	hp_max = float(s["hp_max"])
	hp = clampf(hp, 0.0, hp_max)


## 取得某个永久加成当前的价格（买得越多越贵）。参数：物品编号
func get_upgrade_price(id: String) -> int:
	var item: Dictionary = DataDB.get_entry("items", id)
	var base: float = float(item.get("price", 100))
	var growth: float = float(item.get("price_growth", 1.6))
	return int(roundf(base * pow(growth, float(upgrades.get(id, 0)))))


## 仅推进小境界。跨越大境界必须由玩家主动引雷。
func try_breakthrough() -> bool:
	if sub_level>=9 or cultivation<get_cultivation_required(): return false
	cultivation-=get_cultivation_required()
	set_realm(realm,sub_level+1)
	recalculate_stats()
	return true

## 是否还能继续自动突破。判断两条：功能是开的、还没到玩家设的停靠境界
func _can_auto_break() -> bool:
	if not auto_breakthrough or sub_level>=9:
		return false
	return auto_stop_realm < 0 or realm <= auto_stop_realm


## 修为够了就一路自动往上突破，直到修为不够或碰到停靠境界。
## 返回这次一共突破了几层，界面可以用它来播“突破”提示
func try_auto_breakthrough() -> int:
	var count: int = 0
	# 加个保险上限，防止某些异常数据导致死循环
	while count < 100:
		if not _can_auto_break():
			break
		if cultivation < get_cultivation_required():
			break
		if not try_breakthrough():
			break
		count += 1
	return count


## 结算离线收益。返回一个字典，给界面弹“闭关收获”用：
##   seconds  ：实际结算了多少秒（已被 8 小时上限截断）
##   gain     ：这段时间一共涨了多少修为
##   breakthroughs：期间自动突破了几层
##   capped   ：是否撞到了 8 小时上限
## 按当前层的实际速度分段结算。主场景的离线模拟走 Journey.resume_game。
func settle_offline() -> Dictionary:
	var now: float = Time.get_unix_time_from_system()
	var result: Dictionary = {"seconds": 0.0, "gain": 0.0, "breakthroughs": 0, "capped": false}

	if last_save_time <= 0.0:
		last_save_time = now
		return result

	var seconds: float = maxf(now - last_save_time, 0.0)
	var cap: float = GameConst.OFFLINE_CAP_HOURS * 3600.0
	if seconds > cap:
		seconds = cap
		result["capped"] = true

	# 不足 1 分钟就当没离线，免得每次读档都弹窗
	if seconds < 60.0:
		last_save_time = now
		return result

	var remaining: float = seconds
	var gain: float = 0.0
	var breaks: int = 0
	while remaining>0 and not at_limit():
		var rate=get_cultivation_rate()
		if rate<=0: break
		if not _can_auto_break():
			gain+=credit(remaining*rate)
			break
		var need=maxf(0,get_cultivation_required()-cultivation)
		if need>remaining*rate:
			gain+=credit(remaining*rate)
			break
		gain+=credit(need)
		remaining-=need/rate
		if not try_breakthrough(): break
		breaks+=1

	last_save_time = now
	result["seconds"] = seconds
	result["gain"] = gain
	result["breakthroughs"] = breaks

	EventBus.cultivation_changed.emit(cultivation, get_cultivation_required())
	EventBus.realm_changed.emit(realm, sub_level)
	return result


## 增加一个消耗品。参数：物品编号，数量
func add_item(id: String, count: int = 1) -> void:
	item_counts[id] = int(item_counts.get(id, 0)) + count


## 用掉一个消耗品。有就扣掉并返回 true，没有返回 false
func use_item(id: String) -> bool:
	if int(item_counts.get(id, 0)) <= 0:
		return false
	item_counts[id] = int(item_counts[id]) - 1
	return true


## 购买一个坊市物品。成功返回 true。
## 消耗品（丹药）会增加持有数量；永久加成（灵纹）会增加已买次数并重新计算属性
func buy_item(id: String) -> bool:
	var item: Dictionary = DataDB.get_entry("items", id)
	if item.is_empty():
		return false

	var is_permanent: bool = str(item.get("type", "")) == "permanent"
	var price: int = get_upgrade_price(id) if is_permanent else int(item.get("price", 0))

	# 永久加成有购买上限，买满了就不能再买
	if is_permanent:
		var max_level: int = int(item.get("max_level", 99))
		if int(upgrades.get(id, 0)) >= max_level:
			return false

	if not spend_crystal(price):
		return false

	if is_permanent:
		upgrades[id] = int(upgrades.get(id, 0)) + 1
		recalculate_stats()
	else:
		add_item(id, 1)
	return true


# ==================== 装备：槽位与属性 ====================

const SLOT_KEYS = ["weapon","armor","manual_1","spell_1","mind","hat","boots","spell_2","ring_1","neck","artifact_1","ring_2","spell_3","artifact_2"]
const SLOT_NAMES = {"weapon":"武器","armor":"衣袍","manual_1":"功法","spell_1":"法术一","mind":"心法","hat":"头饰","boots":"靴子","spell_2":"法术二","ring_1":"左戒","neck":"项链","artifact_1":"法宝一","ring_2":"右戒","spell_3":"法术三","artifact_2":"法宝二"}
const OPEN_AT = [1,1,1,1,2,2,2,3,3,3,4,4,5,6]

func slot_base(slot: String) -> String:
	return slot.split("_")[0]

func slot_unlocked(slot: String) -> bool:
	var idx = SLOT_KEYS.find(slot)
	return idx>=0 and realm>=OPEN_AT[idx]

func slot_requirement_text(slot: String) -> String:
	for key in SLOT_KEYS:
		if key==slot or slot_base(key)==slot:
			return Enums.realm_name(OPEN_AT[SLOT_KEYS.find(key)])
	return ""

func wearing(id: String) -> bool:
	for uid in equipped_gear.values():
		if find_gear(int(uid)).get("template","")==id:
			return true
	return false

func nurture_level(item: Dictionary) -> int:
	return mini(50,int(item.get("nurture",0)/1800.0))

func can_wear_quality(q: int) -> bool:
	return ItemQuality.tier_of(q) + 1 <= realm


## 按编号找一件道具实例。找不到返回空字典
func find_gear(uid: int) -> Dictionary:
	for g in gears:
		if int(g.get("uid", -1)) == uid:
			return g
	return {}


## 算一件道具的实际加成（已经把品质倍率和精炼算进去了）。
## 这是全游戏唯一一处“道具数值公式”，界面和战斗都从这里取，绝不再各算一套
func modifier_scale(inst: Dictionary) -> float:
	return 1.0+inst.quality*0.05+inst.refine*0.12+nurture_level(inst)*0.02

func gear_stats(inst: Dictionary) -> Dictionary:
	if inst.is_empty():
		return {"attack": 0.0, "defense": 0.0, "hp": 0.0, "cult_pct": 0.0, "atk_pct": 0.0}

	var tpl: Dictionary = DataDB.get_entry("gear", str(inst.get("template", "")))
	var q: int = int(inst.get("quality", 0))
	var refine: int = int(inst.get("refine", 0))

	# 总倍率 = 品质倍率 × 精炼倍率（每级 +8%）
	var scale: float = ItemQuality.mult(q) * (1.0 + 0.18 * float(refine) + 0.02 * nurture_level(inst))

	return {
		"attack": float(tpl.get("attack", 0)) * scale,
		"defense": float(tpl.get("defense", 0)) * scale,
		"hp": float(tpl.get("hp", 0)) * scale,
		"cult_pct": float(tpl.get("cult_pct", 0.0)) * scale,
		"atk_pct": float(tpl.get("atk_pct", 0.0)) * scale,
	}


## 把所有已装备的道具加成汇总起来
func gear_totals() -> Dictionary:
	var total: Dictionary = {"attack": 0.0, "defense": 0.0, "hp": 0.0, "cult_pct": 0.0, "atk_pct": 0.0}
	# JSON sorts keys. Sum in stable order before and after a save round-trip.
	for slot in SLOT_KEYS:
		if not equipped_gear.has(slot): continue
		var inst: Dictionary = find_gear(int(equipped_gear[slot]))
		if inst.is_empty():
			continue
		# 槽位和道具大类不匹配的（存档异常）直接忽略，不让它污染数值
		if slot_base(str(slot)) != str(DataDB.get_entry("gear", str(inst.get("template", ""))).get("type", "")):
			continue
		var s: Dictionary = gear_stats(inst)
		for key in total:
			total[key] = float(total[key]) + float(s.get(key, 0.0))
	return total


## 把“一套装备”算成完整的战斗属性。传空字典就是“什么都没穿”的情况。
## 抽成独立函数，是为了能回答“如果换上这件，我会变多强”
func stats_with(eq: Dictionary, breakdown=null, substitute=null) -> Dictionary:
	var base := realm_stats()
	var talent: Dictionary = DataDB.get_entry("talents", talent_id) if talent_id != "" else {}

	var bonus_attack: float = 0.0
	var bonus_defense: float = 0.0
	var bonus_hp: float = 0.0
	var upgrade_keys=upgrades.keys()
	upgrade_keys.sort()
	for id in upgrade_keys:
		var item: Dictionary = DataDB.get_entry("items", str(id))
		var count: float = float(upgrades[id])
		bonus_attack += float(item.get("atk_add", 0)) * count
		bonus_defense += float(item.get("def_add", 0)) * count
		bonus_hp += float(item.get("hp_add", 0)) * count

	# 装备加成
	var g_atk: float = 0.0
	var g_def: float = 0.0
	var g_hp: float = 0.0
	var g_atk_pct: float = 0.0
	var g_cult_pct: float = 0.0
	for slot in SLOT_KEYS:
		if not eq.has(slot): continue
		var inst: Dictionary = find_gear(int(eq[slot]))
		if substitute!=null and int(eq[slot])==int(substitute.get("uid",-1)): inst=substitute
		if inst.is_empty():
			continue
		var tpl: Dictionary = DataDB.get_entry("gear", str(inst.get("template", "")))
		if slot_base(str(slot)) != str(tpl.get("type", "")):
			continue
		var s: Dictionary = gear_stats(inst)
		g_atk += float(s["attack"])
		g_def += float(s["defense"])
		g_hp += float(s["hp"])
		g_atk_pct += float(s["atk_pct"])
		g_cult_pct += float(s["cult_pct"])

	var attack_value: float = (base.attack + bonus_attack + g_atk) * (1.0 + g_atk_pct) * float(talent.get("attack_mult", 1.0))
	var defense_value: float = base.defense + bonus_defense + g_def
	var hp_value: float = base.hp + bonus_hp + g_hp
	if talent_id=="talent_leigu_common": hp_value *= 1.1
	if breakdown is Dictionary:
		breakdown["攻击"]=[base.attack,bonus_attack,g_atk_pct,float(talent.get("attack_mult",1.0))]
		breakdown["防御"]=[base.defense,bonus_defense,0.,1.]
		breakdown["气血"]=[base.hp,bonus_hp,0.,1.1 if talent_id=="talent_leigu_common" else 1.]

	return {
		"attack": attack_value,
		"defense": defense_value,
		"hp_max": hp_value,
		"cult_pct": g_cult_pct,
	}


## 战力：把攻、防、血揉成一个玩家能一眼比较的数字。
## 权重取 攻 1、防 1.2、血 0.25——防御和气血在回合制里更“扛”，所以给得略高
func power_of(stats: Dictionary) -> float:
	return float(stats.get("attack", 0.0)) + float(stats.get("defense", 0.0)) * 1.2 + float(stats.get("hp_max", 0.0)) * 0.25


## 当前战力
func get_power() -> float:
	return power_of(stats_with(equipped_gear))


## 假如把某件道具穿上（替换掉该槽位原有的），战力会变成多少。
## 界面用这个算“↑ +123”的差值，玩家不用自己比
func preview_power(uid: int) -> float:
	var inst: Dictionary = find_gear(uid)
	if inst.is_empty():
		return get_power()
	var tpl: Dictionary = DataDB.get_entry("gear", str(inst.get("template", "")))
	var slot: String = str(tpl.get("slot", "weapon"))
	var eq: Dictionary = equipped_gear.duplicate()
	eq[slot] = uid
	return power_of(stats_with(eq))


## 把装备穿到它该去的格子。成功返回 true
func equip_gear(uid: int) -> bool:
	var inst: Dictionary = find_gear(uid)
	if inst.is_empty():
		return false
	var tpl: Dictionary = DataDB.get_entry("gear", str(inst.get("template", "")))
	var base: String = str(tpl.get("type", ""))
	if not can_wear_quality(int(inst.get("quality", 0))):
		return false

	# 同类格子有多个时，优先穿到空着的那个
	var target: String = ""
	for candidate in SLOT_KEYS:
		if slot_base(candidate) != base:
			continue
		if not slot_unlocked(candidate):
			continue
		if not equipped_gear.has(candidate) or int(equipped_gear[candidate]) == uid:
			target = candidate
			break
	if target == "":
		# 全满，就替换第一个格子
		for candidate in SLOT_KEYS:
			if slot_base(candidate) == base and slot_unlocked(candidate):
				target = candidate
				break
	if target == "":
		return false

	equipped_gear[target] = uid
	recalculate_stats()
	EventBus.gear_changed.emit()
	return true


## 卸下某个槽位
func unequip_slot(slot: String) -> void:
	equipped_gear.erase(slot)
	recalculate_stats()
	EventBus.gear_changed.emit()


## 精炼这件道具需要多少灵蕴
func promote(uid: int, expected_stars: int,notify_change=true) -> bool:
	var item = find_gear(uid)
	if item.is_empty() or expected_stars!=int(item.refine) or expected_stars<0 or expected_stars>=5: return false
	var kind = DataDB.get_entry("gear",item.template).get("type","")
	if kind not in ["weapon","armor","hat","ring","boots","neck","artifact"]: return false
	var cost = 1 << expected_stars
	if int(item.get("copies",0))<cost: return false
	item.copies -= cost
	item.refine += 1
	recalculate_stats()
	if notify_change: EventBus.gear_changed.emit()
	return true

func refine_cost(inst: Dictionary) -> int:
	return 10 * (int(inst.get("refine", 0)) + 1)


## 用灵蕴精炼。成功返回 true
func refine_gear(uid: int) -> bool:
	var inst: Dictionary = find_gear(uid)
	if inst.is_empty():
		return false
	var level: int = int(inst.get("refine", 0))
	if level >= 9:
		return false
	var cost: int = refine_cost(inst)
	if int(inst.get("spirit", 0)) < cost:
		return false
	inst["spirit"] = int(inst["spirit"]) - cost
	inst["refine"] = level + 1
	recalculate_stats()
	EventBus.gear_changed.emit()
	return true


## 把一件多余的装备熔成晶石。返回获得多少晶石
func salvage_gear(uid: int) -> int:
	for i in range(gears.size()):
		var inst: Dictionary = gears[i]
		if int(inst.get("uid", -1)) != uid:
			continue
		# 身上正穿着的不许熔，避免玩家误操作把自己脱光
		for slot in equipped_gear:
			if int(equipped_gear[slot]) == uid:
				return 0
		var q: int = int(inst.get("quality", 0))
		var value: int = int(roundf(20.0 * ItemQuality.mult(q)))
		gears.remove_at(i)
		add_crystal(value)
		EventBus.gear_changed.emit()
		return value
	return 0


# ==================== 存档 ====================

## 启动时挂一个自动存档定时器。
## 为什么放在这里而不是主场景：战斗是独立场景，主场景会被销毁，
## 挂在这里（常驻单例）才能保证挂机打怪时也在按时存档
func _ready() -> void:
	var timer: Timer = Timer.new()
	timer.wait_time = GameConst.AUTOSAVE_INTERVAL
	timer.autostart = true
	timer.timeout.connect(autosave)
	add_child(timer)


## 自动存档：静默存回当前存档位，不弹提示、不打断玩家
signal save_failed

func autosave() -> bool:
	if not has_save:
		return false
	# Slot zero is the temporary title-screen tour. Transactions can commit
	# in memory but must not open, rotate or write any files.
	if current_slot==0: return true
	var previous_time = last_save_time
	last_save_time = Time.get_unix_time_from_system()
	if SaveUtils.save_game(current_slot, to_dict()):
		return true
	last_save_time = previous_time
	save_failed.emit()
	return false


## 把全部数据整理成一个字典。字典就是“带名字的清单”，方便存成文字
func to_dict() -> Dictionary:
	return {
		"format_version":SaveUtils.FORMAT_VERSION,
		"version": GameConst.SAVE_VERSION,
		"journey": journey,
		"realm": realm,
		"sub_level": sub_level,
		"cultivation": cultivation,
		"storm_charge": storm_charge,
		"storm_bank": storm_bank,
		"crystal": crystal,
		"token_clock": token_clock,
		"token": token,
		"energy": energy,
		"talent_id": talent_id,
		"cave_id": cave_id,
		"owned_caves": owned_caves,
		"attack": attack,
		"defense": defense,
		"hp_max": hp_max,
		"hp": hp,
		"owned_items": owned_items,
		"equipped_items": equipped_items,
		"item_counts": item_counts,
		"upgrades": upgrades,
		"last_save_time": last_save_time,
		"auto_breakthrough": auto_breakthrough,
		"auto_stop_realm": auto_stop_realm,
		"idle_realm_id": idle_realm_id,
		"current_slot": current_slot,
		"gears": gears,
		"equipped_gear": equipped_gear,
		"chests": chests,
		"chest_pity": chest_pity,
		"gear_seq": gear_seq,
	}


## 从字典恢复全部数据。to_dict 的反向操作
func from_dict(d: Dictionary) -> void:
	journey = d.get("journey",{}).duplicate(true)
	token_clock = float(d.get("token_clock",0))
	realm = int(d.get("realm", Enums.Realm.QI_REFINING))
	sub_level = int(d.get("sub_level", 1))
	cultivation = float(d.get("cultivation", 0.0))
	storm_charge = maxf(0.,d.get("storm_charge",0.)) if gate_ready() else 0.
	storm_bank = maxf(0.,d.get("storm_bank",0.)) if gate_ready() else 0.
	Storm.split(self)
	crystal = int(d.get("crystal", 0))
	token = int(d.get("token", 3))
	energy = float(d.get("energy", 720.0))
	talent_id = str(d.get("talent_id", ""))
	cave_id = str(d.get("cave_id", "cave_01"))
	owned_caves.clear()
	for id in d.get("owned_caves", ["cave_01"]):
		owned_caves.append(str(id))
	attack = float(d.get("attack", 42.0))
	defense = float(d.get("defense", 8.0))
	hp_max = float(d.get("hp_max", 300.0))
	hp = float(d.get("hp", hp_max))
	owned_items.clear()
	for id in d.get("owned_items", []):
		owned_items.append(str(id))
	equipped_items.clear()
	for id in d.get("equipped_items", []):
		equipped_items.append(str(id))
	item_counts.clear()
	var counts: Dictionary = d.get("item_counts", {})
	for id in counts:
		item_counts[str(id)] = int(counts[id])
	upgrades.clear()
	var ups: Dictionary = d.get("upgrades", {})
	for id in ups:
		upgrades[str(id)] = int(ups[id])

	# ---------- 装备与宝箱 ----------
	# JSON 存下来的数字都会变成浮点，这里逐项转回整数，否则 uid 比较会出错
	gears.clear()
	for raw in d.get("gears", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		gears.append({
			"uid": int(raw.get("uid", 0)),
			"template": str(raw.get("template", "")),
			"quality": ItemQuality.clamp_q(int(raw.get("quality", 0))),
			"refine": int(raw.get("refine", 0)),
			"spirit": int(raw.get("spirit", 0)),
			"copies": int(raw.get("copies",0)),
			"nurture": float(raw.get("nurture",0)),
		})
	equipped_gear.clear()
	var eq: Dictionary = d.get("equipped_gear", {})
	for slot in eq:
		var uid = int(eq[slot])
		if not slot_unlocked(str(slot)) or uid in equipped_gear.values(): continue
		var instance = find_gear(uid)
		if instance.is_empty(): continue
		var definition = DataDB.get_entry("gear",instance.template)
		if slot_base(str(slot))==definition.get("type",""):
			equipped_gear[str(slot)] = uid
	chests.clear()
	var chest_data: Dictionary = d.get("chests", {})
	for id in chest_data:
		chests[str(id)] = int(chest_data[id])
	chest_pity.clear()
	var pity: Dictionary = d.get("chest_pity", {})
	for id in pity:
		chest_pity[str(id)] = int(pity[id])
	gear_seq = maxi(int(d.get("gear_seq", 1)), gears.size() + 1)
	for item in gears: gear_seq = maxi(gear_seq,int(item.uid)+1)

	last_save_time = float(d.get("last_save_time", 0.0))
	# 挂机设置：老存档里没有这些字段时，用默认值兜住
	auto_breakthrough = bool(d.get("auto_breakthrough", true))
	auto_stop_realm = int(d.get("auto_stop_realm", -1))
	idle_realm_id = str(d.get("idle_realm_id", ""))
	current_slot = int(d.get("current_slot", 1))
	# 读档时一律不处于挂机状态，避免刚进游戏就自动开打
	idle_active = false
	idle_rounds = 0
	has_save = true
	# 攻防血由境界推算，读档后重算一次，保证和存档里的境界一致
	hp = float(d.get("hp", 300.0))
	recalculate_stats()


## 存档完成后的统一广播，让所有界面同步一次
func _notify_all() -> void:
	EventBus.cultivation_changed.emit(cultivation, get_cultivation_required())
	EventBus.realm_changed.emit(realm, sub_level)
	EventBus.crystal_changed.emit(crystal)
	EventBus.token_changed.emit(token)
	EventBus.energy_changed.emit(energy)
