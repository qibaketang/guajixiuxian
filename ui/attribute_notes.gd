extends RefCounted
## Interpret the values used by combat. Conditional enemy and turn modifiers
## are called out separately instead of being folded into the standing totals.
const NOTES={
	"战力":"攻击 + 防御 × 1.2 + 气血 × 0.25。暴击、连击、法术与组合特效另算。",
	"气血":"每场开战时以气血上限入场。换装提高上限时，本场不会立刻回满。",
	"攻击":"主击先扣除破甲后的敌方防御。法术、法宝与反击也会用到攻击。",
	"防御":"抵消敌方攻击。减伤与五行抗性在防御之后结算。",
	"速度":"速度不低于对方时先出手。每次突破小层，速度提高 1 点。",
	"命中":"主击命中率为面板值减 3 个百分点。未命中时，保留本次施法顺序。",
	"暴击率":"主击命中后判定。暴击伤害决定主击放大的幅度。",
	"暴击伤害":"暴击时的主击倍率。150% 表示造成平时 1.5 倍的主击伤害。",
	"吸血":"按本次命中造成的伤害回复气血。真实伤害不计入回复。",
	"反击":"受击后仍存活时可还击一次。反击按攻击减敌方防御计算。",
	"连击":"主击命中时有机会追加一次基础攻击。连击不会触发新一轮施法。",
	"破甲":"主击可忽略一部分防御，计入传承和器性后最多忽略 80%。",
	"闪避":"闪避成功可避开一次敌方出招。命中与闪避分别结算。",
	"真实伤害":"主击命中后附加固定伤害，不参与暴击与吸血计算。",
	"伤害减免":"抗性结算后，再降低所受伤害。最高 75%，不抵消真实伤害。",
	"控制命中":"施放法术时有机会定身对手。对首领和挑战对手须扣除 8 个百分点。",
	"控制抵抗":"首领与挑战对手每五回合有机会打散蓄势。每点抵抗抵消 1 个百分点。",
	"修为获取":"静修相对基础速度的实际增幅。通用倍率超过本境参考值两倍后，额外加速逐渐放缓。",
	"静修每分":"按当前静修倍率折算一分钟，突破、道印升阶或阵法结束时会更新。",
	"胜局每分":"普通秘境胜利按战斗时长结算修为。此处按六十秒全胜折算，不含挑战。",
	"败局每分":"普通秘境失利仍按战斗时长结算修为。限次挑战失利无修为。",
	"晶石获取":"提高秘境胜利所得晶石。小数会积攒至下次胜利，不会丢失。",
	"宝箱掉率":"按普通秘境每战时长计算。提高获匣概率，不改变匣内品质。",
	"蕴养速度":"穿戴中的法宝每件每秒积攒 1 点基础蕴养。每 1800 点升一级，最高 50 级。"
}
const CAPS={"暴击率":100,"连击":100,"反击":100,"闪避":100,"破甲":80,"伤害减免":75,
	"金抗":80,"木抗":80,"水抗":80,"火抗":80,"土抗":80}
const MAIN={"攻击":"attack","防御":"defense","气血":"hp"}
const RATES=["修为获取","静修每分","胜局每分","败局每分"]
const LABELS={"修为获取":"静修总加成","静修每分":"静修每分","胜局每分":"胜局每分","败局每分":"败局每分","宝箱掉率":"获匣加成"}

static func amount(sim,k):
	match k:
		"战力": return sim.g.get_power()
		"气血": return sim.g.hp_max
		"攻击": return sim.g.attack
		"防御": return sim.g.defense
		"静修每分": return sim.sitting_rate*60
		"胜局每分": return sim.dungeon_gain(60,true)
		"败局每分": return sim.dungeon_gain(60,false)
	return sim.attributes.get(k,0)

static func suffix(k):
	if k in ["战力","气血","攻击","防御","真实伤害","速度"] or k.ends_with("每分"): return ""
	return "%"

static func explanation(k):
	if k.length()==2 and k.ends_with("抗"): return "降低所受"+k.left(1)+"系伤害，最高 80%。其他属性与物理伤害不受影响。"
	if k.ends_with("系增伤"): return "提升"+k.left(1)+"系法术与相应器性效果的伤害。灵根本系自带 15% 增伤。"
	return NOTES.get(k,"")

static func effective(sim,k):
	var n=amount(sim,k)
	if k in CAPS: return "常驻生效  %.1f%%     上限 %d%%"%[minf(CAPS[k],n),CAPS[k]]
	match k:
		"命中": return "实际命中  %.1f%%"%clampf(n-3,0,100)
		"控制命中": return "普通  %.1f%%     首领  %.1f%%"%[clampf(n,0,100),clampf(n-8,0,100)]
		"控制抵抗": return "散势概率  %.1f%%"%clampf(20.-n,0,100)
		"宝箱掉率": return "一场 30 秒的胜局   获匣概率 %.2f%%"%(sim.base_drop_chance(30,n)*100.)
		"蕴养速度": return "每件每秒   静修 %.2f 点   秘境 %.2f 点"%[1.+n*.01+(.08 if "moon" in sim.combos else 0.),1.+n*.01]
		"晶石获取":
			if sim.lineage.state.method==7 and sim.lineage.state.home==sim.Lineage.FREE: return "行路传承另加 3%  ·  仅普通秘境"
		"战力": return "攻防与气血的综合评分"
		"速度": return "随境界提升   ·   同速我方先手"
	if k in RATES:
		if sim.g.at_limit(): return "境界已圆满   ·   以下为理论速率"
		return "当前境界下的折算值"
	if k.ends_with("系增伤"): return "灵根本系" if k.left(1)==sim.r.root else "五行法术"
	return "当前穿戴  ·  常驻属性"

# Each row is [label, amount, unit / operation, related item template].
static func rows(sim,k):
	var result=[]
	var g=sim.g
	var talent=DataDB.get_entry("talents",g.talent_id).get("name","天赋")
	if k=="战力":
		return [["攻击",g.attack,"",""],["防御 × 1.2",g.defense*1.2,"",""],["气血 × 0.25",g.hp_max*.25,"",""]]
	if k in MAIN:
		var components={}
		g.stats_with(g.equipped_gear,components)
		var notes=components[k]
		result.append(["境界基础",notes[0],"",""])
		if notes[1]>0: result.append(["坊市灵纹",notes[1],"",""])
		for item in sim.loadout.values():
			var n=g.gear_stats(item)[MAIN[k]]
			if n>0: result.append([DataDB.get_entry("gear",item.template).name,n,"",item.template])
		if notes[2]>0: result.append(["装备攻击加成",1.+notes[2],"×",""])
		if not is_equal_approx(notes[3],1.): result.append([talent,notes[3],"×",""])
		return result
	if k in RATES:
		var idle=k in ["静修每分","修为获取"]
		if k!="修为获取": result.append(["基础每分",60.*g.get_cultivation_required()/g.base_seconds(),"",""])
		result.append([DataDB.get_entry("caves",g.cave_id).get("name","洞府"),g.get_cave_mult(),"×",""])
		if not is_equal_approx(g.get_talent_mult(),1.): result.append([talent,g.get_talent_mult(),"×",""])
		var cult=g.gear_totals().cult_pct
		if cult>0: result.append(["穿戴修炼加成",1.+cult,"×",""])
		if "rain" in sim.combos: result.append(["松间听雨",1.25,"×",""])
		var raw=g.raw_multiplier(cult,"rain" in sim.combos)
		var effective=g.effective_multiplier(raw)
		if effective<raw: result.append(["高倍率折算",effective/raw,"×",""])
		if idle:
			var method=sim.lineage.state.method
			var factor=sim.Lineage.cave_factor(method)
			if not is_equal_approx(factor,1.): result.append([sim.Lineage.method_name(method),factor,"×",""])
			if sim.lineage.ticking_field(): result.append(["聚灵阵",1.10,"×",""])
			if "moon" in sim.combos: result.append(["一泓照月",1.20,"×",""])
			if sim.r.imprint=="still": result.append([sim.imprints.still.name,sim.sitting_multiplier("still"),"×",""])
		else: result.append(["普通秘境"+k.left(2),sim.dungeon_factor(k=="胜局每分"),"×",""])
		return result
	var base=sim.base_attributes().get(k,0)
	if base!=0:
		var nameplate="初始属性"
		if k=="晶石获取": nameplate=talent
		elif k=="速度": nameplate="境界基础"
		elif k.ends_with("系增伤"): nameplate=sim.r.root+"灵根"
		result.append([nameplate,base,suffix(k),""])
	for item in sim.loadout.values():
		var d=DataDB.get_entry("gear",item.template)
		var mod=d.get("mods",{}).get(k,0)
		if mod!=0: result.append([d.name,mod*g.modifier_scale(item),suffix(k),item.template])
	for id in sim.combos:
		var d=DataDB.get_entry("combos",id)
		if k in d.mods: result.append([d.name,d.mods[k],suffix(k),""])
	var rank=sim.imprint_rank(sim.r.imprint)
	if rank>0:
		var seal=sim.imprints[sim.r.imprint]
		if k==seal.stat: result.append([seal.name,seal.values[rank-1],suffix(k),""])
	return result
