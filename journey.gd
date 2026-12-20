extends RefCounted
# One simulated second per turn. The same clock drives resume and live play.
const LIMIT = 28800
const RETRY = 180
const Wish=preload("res://core/systems/collection_wish.gd")
var g = GameState
var r: Dictionary
const Lineage=preload("res://core/systems/lineage.gd")
var lineage=Lineage.new()
const Temper=preload("res://core/systems/artifact_temper.gd")
var forge=Temper.new()
var river=preload("res://core/systems/river_log.gd").new()
var earned := 0.0
var session_wins := 0
var session_coins := 0
var session_boxes := 0
var journal=preload("res://core/systems/encounter_journal.gd").new()
var logline := ""
var tide_notice := ""
var tide_absorbed := 0
var tide_rebound := 0
var last_drops := []
var actions := []
var summary := {}
var offline := false
var rng := RandomNumberGenerator.new()
var loadout := {}
var gain := 0.0
var discoveries := {}
var imprints := {}
var sitting_rate := 0.0
var still_thresholds := PackedInt64Array()
const RANKS = ["未悟","初悟","入微","通玄","圆满"]


func init():
	r = g.journey
	river.init(g)
	lineage.init(g,river)
	forge.init(g)
	for k in ["maps","boxes","builds","build_imprints"]:
		if not r.get(k) is Dictionary: r[k] = {}
	for k in ["active","trial","day","last_map","imprint"]:
		if not r.has(k): r[k] = ""
	for k in ["wins","coins","spent","seconds","fraction","dust","still_seconds"]:
		if not r.has(k): r[k] = 0
	if not Wish.valid(r.get("wish")): r.wish=""
	imprints = DataDB.get_all("imprints")
	still_thresholds = PackedInt64Array(imprints.still.thresholds)
	if imprint_rank(r.imprint)==0: r.imprint = ""
	if not r.has("root"): r.root = ["金","木","水","火","土"].pick_random()
	if r.active!="": r.last_map = r.active
	if r.has("seed"): rng.state = int(r.seed)
	else: rng.randomize()
	r.seed = str(rng.state)
	refresh()
	journal.begin(self)
	daily()

# A seal's rank is derived from the run. No separate reward to claim or replay.
func imprint_progress(id):
	return int(r.still_seconds) if id=="still" else int(r.maps.get(id,{}).get("best",0))

func imprint_rank(id):
	if not imprints.has(id): return 0
	var progress = imprint_progress(id)
	var rank = 0
	for threshold in imprints[id].thresholds:
		if progress<threshold: break
		rank += 1
	return rank

func sitting_multiplier(id):
	if id!="still": return 1.0
	var rank = imprint_rank(id)
	return 1.0+imprints.still.values[rank-1]/100.0 if rank>0 else 1.0

# Fixed loadout estimate. Split at the next teaching and paid formation
# boundaries so the UI doesn't estimate ten hours using a four-hour bonus.
func estimated_rest(needed,ratio=1.):
	if needed<=0: return 0
	var rate=sitting_rate*ratio
	var until_field=lineage.row(1).field if lineage.ticking_field() else 0
	var until_skill=0
	var data=lineage.row(1)
	if lineage.state.focus==1 and lineage.state.home==1 and data.rank==1 and not lineage.state.manual and lineage.state.method==-1:
		until_skill=maxi(0,(4-data.merit)*Lineage.PERIOD-data.seconds)
	if until_field==0 and until_skill==0 and r.imprint!="still": return ceili(needed/maxf(.0001,rate))
	var times=[]
	if until_field>0: times.append(until_field)
	if until_skill>0: times.append(until_skill)
	var seal_time={}
	var last_mult=sitting_multiplier(r.imprint)
	if r.imprint=="still":
		for i in still_thresholds.size():
			var wait=int(still_thresholds[i])-int(r.still_seconds)
			if wait<=0: continue
			seal_time[wait]=1.+imprints.still.values[i]/100.
			if wait not in times: times.append(wait)
	times.sort()
	var prev=0
	for t in times:
		var amount=rate*(t-prev)
		if amount>=needed: break
		needed-=amount
		if t==until_field: rate/=1.10
		if t==until_skill: rate*=1.05
		if t in seal_time:
			rate*=seal_time[t]/last_mult
			last_mult=seal_time[t]
		prev=t
	return prev+ceili(needed/maxf(.0001,rate))

func choose_lineage(ticket):
	if not lineage.take_order(ticket,self): return false
	refresh()
	return true

func activate_imprint(id):
	if r.trial!="" or (id!="" and imprint_rank(id)==0): return false
	r.imprint = id
	rebuild()
	return true

func check_imprint(id,previous):
	var rank = imprint_rank(id)
	if rank<=previous: return
	discoveries[id] = imprints[id].name+" · "+RANKS[rank]
	if r.imprint==id: rebuild()

func daily():
	var today = Time.get_date_string_from_system()
	if r.day<today:
		r.day = today
		r.spent = 0

func refresh():
	forge.refresh()
	loadout.clear()
	for key in g.equipped_gear:
		var item = g.find_gear(g.equipped_gear[key])
		if not item.is_empty(): loadout[key] = item
	gain = g.get_cultivation_rate()
	rebuild()

func current():
	return r.trial if r.trial!="" else r.active

func track(id):
	if not r.maps.has(id):
		r.maps[id] = {"level":1,"best":0,"target":0,"retry":0,"wins":0,"turn":0,"hp":0,"life":0,"focus":0,"losses":0,"time":0}
	return r.maps[id]

func kind(n):
	return "首领" if int(n)%100==0 else ("精英" if int(n)%10==0 else "普通")

func enemy(id,m,preview=false):
	var d = DataDB.get_entry("secret_realms",id)
	var rank = "挑战" if preview or id==r.trial else kind(m.level)
	var boss = rank in ["首领","挑战"]
	var base = DataDB.get_entry("monsters",d.waves[-1 if boss else 0])
	var depth = float(m.level)-1
	var mult = (1+depth*0.018+pow(depth*0.006,1.5))*d.scale
	mult *= {"普通":1.0,"精英":1.35,"首领":0.85,"挑战":1.38}[rank]
	return {"combo":10 if rank=="挑战" else 0,"counter":6 if rank=="挑战" else 0,"element":d.element,"speed":95+int(d.min_realm)*3+(6 if boss else 0),"resist":8 if boss else 0,"name":base.name,"type":rank,"max":ceil(base.hp*mult),"atk":snappedf(base.attack*mult,0.01),"def":snappedf(base.defense*mult,0.01)}

func spawn(id,m):
	var e = enemy(id,m)
	m.hp = e.max
	m.life = g.hp_max
	m.turn = 0
	m.casts = 0
	m.focus = 0
	m.time = 0
	m.special = id if e.type in ["挑战","首领"] else ""
	m.poison = 0
	m.heat = 0
	m.stun = false
	m.shield = 0
	m.fracture = 0
	m.foe = e
	prepare_school(m,lineage.state.method)
	Temper.start(m,forge.state.active)

static func prepare_school(m,method):
	m.method=method
	m.ward_used=false
	m.moon_used=false
	m.bamboo_used=false
	m.martial=""

func challenge_level(id):
	# 每通过整百层才提高下一次挑战的强度，开战后锁定。
	return 1+int(r.maps.get(id,{}).get("best",0)/100)*45

func challenge_preview(id):
	return enemy(id,{"level":challenge_level(id)},true)

func select(id,special=false):
	daily()
	if r.trial!="": return false
	if id=="":
		r.active = ""
		return true
	if g.realm<DataDB.get_entry("secret_realms",id).min_realm: return false
	if special:
		if r.spent>=3: return false
		r.spent += 1
		r.trial = id
		r.fight = track(id).duplicate(true)
		r.fight.level = challenge_level(id)
		spawn(id,r.fight)
	else:
		r.active = id
		r.last_map = id
		var m = track(id)
		if m.hp<=0: spawn(id,m)
	logline = "限次试炼  ·  战后恢复原挂机" if special else "轮流出招  ·  每三回合自动守势"
	return true

func battle():
	return r.fight if r.trial!="" else track(r.active)

# A receipt is a record of the simulation. Reading it never advances the clock.
func progress_snapshot():
	return {"realm":g.get_realm_text(),"step":g.get_step(),"balance":g.cultivation,
		"storm":g.Storm.status(g),"required":g.get_cultivation_required(),"hp":g.hp_max,"power":g.get_power()}

static func retry_text(target,remaining):
	if remaining<=0: return "本场结束后重试第 %d 层"%target
	return "约 %02d:%02d 后重试第 %d 层"%[int(remaining/60),int(remaining)%60,target]

func resume_game(seconds):
	summary.clear()
	if r.trial!="": return
	var before = progress_snapshot()
	var former=lineage.snapshot()
	var prior = {"wins":r.wins,"coins":r.coins,"boxes":r.boxes.duplicate(),"earned":earned}
	var earlier = g.realm
	var place = r.active if r.active!="" else g.cave_id
	var name = DataDB.get_entry("secret_realms" if r.active!="" else "caves",place).get("name","洞府")
	var old_best = track(r.active).best if r.active!="" else 0
	var departure = track(r.active).level if r.active!="" else 0
	offline = true
	var duration = clampf(seconds,0,LIMIT)
	advance(duration)
	offline = false
	if seconds<2: return
	var after = progress_snapshot()
	var route = name+"  ·  洞府静修"
	var track_record = {}
	if r.active!="":
		var m = track(r.active)
		track_record = {"start":departure,"level":m.level,"best":m.best,"new":maxi(0,m.best-old_best),
			"target":m.target,"retry":m.retry,"turn":int(m.turn)+1}
		route = "%s  ·  第 %d 层 → 第 %d 层  ·  新增 %d 层"%[name,departure,m.level,track_record.new]
		if m.target>0 and m.level!=m.target:
			route += "  ·  回刷第 %d 层，%s"%[m.level,retry_text(m.target,m.retry)]
	var loot := []
	var total = 0
	var keys = r.boxes.keys()
	keys.sort_custom(func(a,b): return DataDB.get_entry("chests",a).get("grade",0)>DataDB.get_entry("chests",b).get("grade",0))
	for key in keys:
		var amount = int(r.boxes[key]-prior.boxes.get(key,0))
		if amount>0:
			loot.append({"id":key,"amount":amount})
			total += amount
	var opened = []
	for j in g.SLOT_KEYS.size():
		if g.OPEN_AT[j]>earlier and g.OPEN_AT[j]<=g.realm: opened.append(g.SLOT_NAMES[g.SLOT_KEYS[j]])
	summary = {"version":1,"place":place,"location":name,"track":track_record,
		"before":before,"after":after,"school":lineage.receipt(former),"elapsed":int(seconds),"seconds":int(duration),"capped":seconds>=LIMIT,
		"discoveries":discoveries.values(),"route":route,"opened":opened,
		"realm":before.realm+" → "+after.realm,"power":"%d → %d"%[before.power,after.power],
		"hp":"%d → %d"%[before.hp,after.hp],"earned":earned-prior.earned,
		"wins":int(r.wins-prior.wins),"coins":int(r.coins-prior.coins),"boxes":total,"loot":loot}


func cultivate(amount):
	if g.at_limit(): return 0.
	var applied=g.credit(amount)
	earned+=applied
	if g.auto_breakthrough and g.cultivation>=g.get_cultivation_required():
		if g.try_auto_breakthrough()>0:
			refresh()
			if not offline: AudioManager.play_sfx("breakthrough")
	return applied

func advance(seconds):
	journal.highlight={}
	lineage.news.clear()
	last_drops.clear()
	discoveries.clear()
	r.fraction += seconds
	var steps = floori(r.fraction)
	r.fraction -= steps
	for i in steps:
		r.seconds += 1
		var count_study=r.trial==""
		var cave=current()==""
		for slot in ["artifact_1","artifact_2"]:
			if loadout.has(slot):
				var item = loadout[slot]
				var prev = g.nurture_level(item)
				item.nurture = float(item.get("nurture",0))+1+attributes["蕴养速度"]/100.0+(.08 if cave and "moon" in combos else 0.)
				if g.nurture_level(item)!=prev:
					g.recalculate_stats()
					refresh()
		if cave:
			cultivate(sitting_rate)
			r.still_seconds += 1
			var mark = still_thresholds.find(int(r.still_seconds))
			if mark!=-1: check_imprint("still",mark)
		else:
			step()
		if count_study and lineage.tick(cave):
			rebuild()
			if not cave and battle().turn==0: prepare_school(battle(),lineage.state.method)
	r.seed = str(rng.state)

var attributes = {}
var ability = {}
var combos := []
var chase := false
var shield := false

func base_attributes():
	var base = {"速度":100+g.get_step(),"暴击率":5.0,"暴击伤害":150.0,"闪避":0.0,"命中":100.0,
		"吸血":0.0,"反击":0.0,"连击":0.0,"破甲":0.0,"晶石获取":15.0 if g.talent_id=="talent_fuyuan_yellow" else 0.0,
		"宝箱掉率":0.0,"蕴养速度":0.0,"控制命中":0.0,"控制抵抗":0.0,"伤害减免":0.0,"真实伤害":0.0}
	for e in ["金","木","水","火","土"]:
		base[e+"系增伤"] = 15.0 if e==r.root else 0.0
		base[e+"抗"] = 0.0
	return base

# A comparison may resolve the same passive effects against a different
# equipment set, without clearing any of the live battle's pending actions.
func combat_profile(items,eq,seal):
	var values=base_attributes()
	var skills={}
	for slot in g.SLOT_KEYS:
		if not items.has(slot): continue
		var item=items[slot]
		var d=DataDB.get_entry("gear",item.template)
		var scale=g.modifier_scale(item)
		for key in d.get("mods",{}): values[key]+=d.mods[key]*scale
		if slot.begins_with("spell") or slot.begins_with("artifact"):
			skills[slot]={"template":item.template,"element":d.get("element","金"),"name":d.name,"scale":scale,"stars":item.refine}
	var pairs=g.active_combos(eq)
	for key in pairs:
		var bonuses=DataDB.get_entry("combos",key).mods
		for stat in bonuses: values[stat]+=bonuses[stat]
	var rank=imprint_rank(seal)
	if rank>0 and seal!="still":
		var mark=imprints[seal]
		values[mark.stat]+=mark.values[rank-1]
	return {"attributes":values,"ability":skills,"combos":pairs}

func use_profile(profile):
	attributes=profile.attributes
	ability=profile.ability
	combos=profile.combos
	chase="shadow" in combos
	shield="tide" in combos

func rebuild():
	use_profile(combat_profile(loadout,g.equipped_gear,r.imprint))
	# A suspended map cannot retain a charge if the two pieces were split.
	if not shield:
		for m in r.maps.values():
			if m.has("shield"): m.shield = 0
		if r.trial!="" and r.has("fight"): r.fight.shield = 0
		tide_notice = ""
	sitting_rate = gain*lineage.sitting(lineage.state.method)*(1.20 if "moon" in combos else 1.)
	if r.imprint=="still": sitting_rate *= sitting_multiplier(r.imprint)
	attributes["修为获取"] = (sitting_rate*g.base_seconds()/g.get_cultivation_required()-1)*100

func roll(chance):
	return rng.randf()*100<clampf(chance,0,100)

func spell_hit(base,element):
	return int(base*(1+attributes.get(element+"系增伤",0)/100.0))

# A fight snapshots its chosen teaching once. Only the landed main blow is
# augmented. Follow-ups, counters and artifacts cannot retrigger a teaching.
func martial_hit(m,hit,charged):
	var method=m.get("method",-1)
	if method==0 and m.get("casts",0)==0:
		var extra=int(g.attack*.18)
		hit+=extra
		m.martial="折枝 +%d"%extra
	elif method==3 and not m.get("moon_used",false) and m.hp<m.foe.max*.4:
		m.moon_used=true
		var extra=int(hit*.24)
		hit+=extra
		m.martial="逐月 +%d"%extra
	if charged and "bamboo" in combos and not m.get("bamboo_used",false):
		var extra=int(hit*.15)
		m.bamboo_used=true
		m.martial+=("  " if m.martial!="" else "")+"竹影 +%d"%extra
		hit+=extra
	return hit

func martial_guard(m,hurt):
	var method=m.get("method",-1)
	if method==2 and not m.get("ward_used",false) and m.life>=g.hp_max*.4 and m.life-hurt<g.hp_max*.4:
		m.ward_used=true
		var reduced=ceili(hurt*.8)
		m.martial="压阵 -%d"%(hurt-reduced)
		return reduced
	if method==4 and int(m.turn)>3 and int(m.turn)%3==1:
		var reduced=ceili(hurt*.92)
		m.martial="背山 -%d"%(hurt-reduced)
		return reduced
	return hurt

func attack(m,guard):
	if guard:
		m.focus = 2
		return "守势蓄力"
	if not roll(attributes["命中"]-3):
		return "敌方闪避"
	var cast = ""
	var charged = m.focus>0
	var ordinary_pierce=minf(0.8,attributes["破甲"]/100.0)
	var pierce=Temper.penetrate(m,ordinary_pierce)
	if charged and m.get("method",-1)==5:
		pierce=minf(.8,pierce+.12)
		ordinary_pierce=minf(.8,ordinary_pierce+.12)
		m.martial="解理"
	var raw = maxi(1,int(g.attack-m.foe.def*(1-pierce)))
	var hit = raw*(1+m.focus)
	m.focus = 0
	if roll(attributes["暴击率"]):
		hit = int(hit*attributes["暴击伤害"]/100.0)
		cast += "暴击 "
	hit=martial_hit(m,hit,charged)
	hit+=Temper.strike(m,self,charged)
	if roll(attributes["连击"]):
		hit += raw if pierce==ordinary_pierce else maxi(1,int(g.attack-m.foe.def*(1-ordinary_pierce)))
		cast += "连击 "
	# Only a landed strike advances the spell cycle. Guarding cannot swallow slot 3.
	var order = int(m.get("casts",0))
	m.casts = order+1
	for index in 3:
		var slot = "spell_"+str(index+1)
		if not ability.has(slot) or order%4!=index: continue
		var skill = ability[slot]
		cast += skill.name+" "
		hit += Temper.spell(m,skill.element,spell_hit(g.attack*.35*skill.scale,skill.element))
		if roll(attributes["控制命中"]-m.foe.get("resist",0)):
			m.stun = true
			cast += "定身 "
	for slot in ["artifact_1","artifact_2"]:
		if not ability.has(slot): continue
		var relic = ability[slot]
		if int(m.turn)%Temper.interval(relic.stars)==0:
			var portion=int(g.attack*relic.scale*(1.6 if relic.stars>=5 else 0.8))
			hit += Temper.release(m,relic.get("template",""),portion,g)
			cast += relic.name+" "
			if relic.stars>=2: m.fracture = 2
	if m.turn==1 and chase:
		cast += "逐影 "
		hit += int(g.attack)
	if m.get("fracture",0)>0:
		hit = int(hit*1.2)
		m.fracture -= 1
	match m.get("special",""):
		"realm_mountain":
			if not charged:
				hit = maxi(1,int(hit*0.6))
				cast += "石甲 "
			else: cast += "破甲 "
		"realm_abyss":
			if int(m.turn)%3==1:
				hit = int(hit*1.4)
				cast += "退潮 "
	if shield and m.get("shield",0)>0:
		hit += int(m.shield)
		if not offline:
			tide_rebound = int(m.shield)
			tide_notice = "回澜反震  +%d"%tide_rebound
			cast += tide_notice+"  "
	m.shield = 0
	m.life = minf(g.hp_max,m.life+hit*attributes["吸血"]/100.0)
	hit += int(attributes["真实伤害"])
	m.hp -= hit
	var msg = cast+"出招 -%d"%hit
	# An extra strike never schedules retaliation again, even if both sides proc.
	var counter = m.foe.get("counter",0)
	if counter>0 and m.hp>0 and not m.get("stun",false) and roll(counter):
		var hurt = mitigated(maxi(1,int((m.foe.atk-g.defense)*.5)),0,"")
		hurt=Temper.mitigate(m,martial_guard(m,hurt))
		m.life -= hurt
		Temper.refund(m,g.hp_max,hurt)
		msg += " · 敌反击 -%d"%hurt
	return msg

func mitigated(physical,elemental,element,pure=0):
	var resist = clampf(attributes.get(element+"抗",0)/100.0,0,.8)
	var reduction = clampf(attributes["伤害减免"]/100.0,0,.75)
	return int((physical+elemental*(1-resist))*(1-reduction))+int(pure)

func retaliation(m,guard):
	if m.get("stun",false):
		m.stun = false
		return "敌方定身"
	if roll(attributes["闪避"]): return "闪避"
	var hurt = maxi(1,int(m.foe.atk-g.defense))*(3 if guard else 1)
	var tag = ""
	var cleared=false
	match m.get("special",""):
		"realm_forest":
			if int(m.turn)%4==2:
				m.poison = 2
				tag = "蛇毒 "
			if guard:
				cleared=m.poison>0
				m.poison = 0
			if m.poison>0:
				hurt += ceili(g.hp_max*0.025)
				m.poison -= 1
		"realm_ravine":
			if m.life<g.hp_max*0.4:
				hurt += ceili(hurt*0.6)
				tag = "追击 "
		"realm_volcano":
			m.heat = 0 if guard else m.heat+1
			hurt = ceili(hurt*(1+m.heat*0.2))
			tag = "聚焰 "
		"realm_abyss":
			if guard:
				hurt = ceili(hurt*1.5)
				tag = "涨潮 "
	if guard: hurt = int(hurt*0.15)
	var element = m.foe.get("element","木")
	var combo = m.foe.get("combo",0)
	var extra = 0
	if combo>0 and roll(combo):
		extra = int(.5*hurt)
		tag += "敌连击 "
	hurt = mitigated(extra,hurt,element)
	if shield and m.turn==3:
		m.shield = tide_charge(g.hp_max)
		if not offline:
			tide_absorbed = mini(hurt,m.shield)
			tide_notice = "回澜抵挡 %d  ·  下次命中反震 +%d"%[tide_absorbed,m.shield]
			tag += "回澜抵挡 %d  "%tide_absorbed
		hurt = maxi(0,hurt-m.shield)
	hurt=Temper.mitigate(m,martial_guard(m,hurt))
	var before=minf(m.life,g.hp_max)
	m.life = before-hurt
	Temper.refund(m,g.hp_max,hurt)
	if cleared: river.record("cleanse",m,before,g.hp_max)
	if m.get("special","")=="realm_ravine" and before>=g.hp_max*.4 and m.life<g.hp_max*.4:
		river.record("peril",m,before,g.hp_max)
	var msg = tag+"受到 %d 伤害"%hurt
	if m.life>0 and roll(attributes["反击"]):
		m.hp -= maxi(1,int(g.attack-m.foe.def))
		msg += " · 反击"
	if m.foe.type in ["首领","挑战"] and int(m.turn)%5==0 and roll(20-attributes["控制抵抗"]):
		m.focus = 0
		msg += " · 散势"
	return msg

func take_action(m,guard,player):
	m.martial=""
	var notes=m.get("temper_notes",[]).size()
	var before = m.hp if player else m.life
	var message = attack(m,guard) if player else retaliation(m,guard)
	if not offline:
		if m.martial!="": message=m.martial+"  "+message
		if m.get("temper_notes",[]).size()>notes: message=Temper.title(m.temper)+"  "+message
		var lost = before-(m.hp if player else m.life)
		actions.append({"player":player,"guard":player and guard,"hit":lost>0,"message":message})
	return message

func needs_heal(m):
	return (r.trial!="" and m.life<g.hp_max*0.4 and g.item_counts.get("pill_heal_small",0)>0)

static func tide_charge(hp):
	return int(hp*.1)

# One real round, independent from clocks, inventory, drops, or floor advancement.
# Simulated encounters call this same function with their own seeded opponent.
func play_round(m):
	m.turn += 1
	m.time += 1
	var guard = int(m.turn)%3==0
	var first = attributes["速度"]>=m.foe.get("speed",100)
	actions.clear()
	var msg = take_action(m,guard,first)
	if m.hp>0 and m.life>0:
		msg += "    ·    "+take_action(m,guard,not first)
	if guard and m.get("pending","")=="守岳":
		var relief=Temper.guard(m,g.hp_max)
		if relief!="": msg=relief+"    ·    "+msg
	return msg

func step():
	tide_notice = ""
	tide_absorbed = 0
	tide_rebound = 0
	var id = current()
	var m = battle()
	var trial = r.trial!=""
	var hp_before=m.hp
	var life_before=m.life
	var pill=needs_heal(m)
	if pill:
		m.life = minf(g.hp_max,m.life+0.3*g.hp_max)
		g.use_item("pill_heal_small")
	if m.target>0 and not trial:
		m.retry = maxi(0,int(m.retry)-1)
	var msg=play_round(m)
	journal.turn(self,id,m,hp_before,life_before,pill,msg)
	if not offline: logline = msg
	if m.hp<=0 or m.life<=0 or m.turn>=120:
		var trigger=m.get("martial","")
		if m.get("spent_power",false) and not m.temper_notes.is_empty() and m.temper_notes[-1].begins_with("第 %d 回合"%m.turn):
			trigger=Temper.title(m.temper)+" "+trigger
		forge.remember(m)
		resolve(id,m,m.hp<=0,trial)
		if not offline and trigger!="": logline=trigger+"    ·    "+logline
		if not offline and tide_notice!="":
			if tide_rebound==0: tide_notice = "回澜抵挡 %d"%tide_absorbed
			logline = tide_notice+"    ·    "+logline

func give_box(key):
	if not offline: last_drops.append(key)
	session_boxes += 1
	LootSystem.add_chest(key)
	r.boxes[key] = int(r.boxes.get(key,0))+1

static func depth_bonus(level):
	return clampf((level-1)/10000.0,0,1)

# 按实际胜利层一次计算。高档增量由一二档按各自基准占比分摊，三档不变。
static func weights(level,trial=false):
	if trial: return [.05,.30,.50,.13,.02]
	var t = depth_bonus(level)
	var extra = .1*t/80.0+.05*t/1920.0
	return [.69*(1-extra/.91),.22*(1-extra/.91),.09-1.0/80-1.0/1920,
		(1+.10*t)/80.0,(1+.05*t)/1920.0]

static func pick_grade(x,level,trial=false):
	var rates = weights(level,trial)
	for k in range(4,0,-1):
		if x<rates[k]: return k
		x -= rates[k]
	return 0

static func extra_chance(level):
	return .10*depth_bonus(level)

static func base_drop_chance(duration,bonus):
	return clampf(duration/225.0*(1+bonus/100.0),0.0,1.0)

func reward(id,m,trial):
	var d = DataDB.get_entry("secret_realms",id)
	var payout = 300.0 if trial else m.time*(0.17+minf(0.07,m.level*0.0001))
	var extra=3 if not trial and m.get("method",-1)==7 and lineage.state.home==Lineage.FREE else 0
	r.dust += payout*d.min_realm*(1+(attributes["晶石获取"]+extra)/100.0)
	var coins = floori(r.dust)
	r.dust -= coins
	g.add_crystal(coins)
	r.coins += coins
	session_coins += coins
	session_wins += 1
	r.wins += 1
	m.wins += 1
	var chest = ""
	# Time weighted drop roll keeps rapid farming close to 16 chests/hour.
	if trial or rng.randf()<base_drop_chance(m.time,attributes["宝箱掉率"]):
		var count = 2 if trial or rng.randf()<extra_chance(m.level) else 1
		for i in count:
			var x = rng.randf()
			var grade = pick_grade(x,m.level,trial)
			var key = ("trial_" if trial else "")+d.prefix+str(grade)
			give_box(key)
			chest += "  "+DataDB.get_entry("chests",key).name
	return ("晶石 +%d"%coins if coins>0 else "凝晶 %d%%"%int(r.dust*100))+chest

# Keep a bounded history per map. Unknown stages are fallback candidates
# only if none of the recently cleared stages have a reliable record.
func record_outcome(m,n,won):
	if not m.has("recent"): m.recent = {}
	var key = str(n)
	m.recent[key] = (str(m.recent.get(key,""))+("1" if won else "0")).right(5)
	if m.recent.size()>32:
		m.recent.erase(m.recent.keys()[0])

func fallback_level(m,below):
	var fallback = maxi(1,mini(int(m.best),below-1))
	var stable = 0
	for k in m.get("recent",{}):
		var n = int(k)
		if n>=below or n>m.best or n<below-5: continue
		var history = str(m.recent[k])
		if history.length()>=3 and history.count("1")*5>=history.length()*4:
			stable = maxi(stable,n)
	if stable>0: return stable
	return mini(fallback,maxi(1,int(m.get("stable",fallback))))

func dungeon_factor(win: bool) -> float:
	var cfg=DataDB.get_entry("progression","cultivation")
	return cfg.dungeon_win if win else cfg.dungeon_loss

func dungeon_gain(seconds,win):
	# gain 已含当前洞府、天赋与穿戴。聚灵阵、松风印等只作用于 sitting_rate。
	return gain * seconds * dungeon_factor(win)

func resolve(id,m,win,trial):
	var points = (g.trial_cultivation() if win else 0.0) if trial else dungeon_gain(m.time,win)
	points=cultivate(points)
	var result = reward(id,m,trial) if win else "受挫"
	if trial:
		r.last_trial = {"map":id,"won":win,"rounds":m.turn,"record":result,"cultivation":points}
		r.trial = ""
		r.erase("fight")
		logline = "挑战"+("成功  "+result if win else "失败")
		if points>0: logline+="    修为 +"+MathUtils.format_number(points)
		return
	var n = int(m.level)
	record_outcome(m,n,win)
	if win:
		lineage.victory(id,maxi(0,n-m.best))
		if n>m.best:
			var previous = imprint_rank(id)
			m.best = n
			check_imprint(id,previous)
			m.level = n+1
			m.target = 0
			m.retry = 0
			m.losses = 0
			m.stable = n
		logline = "第 %d 层得胜   %s"%[n,result]
		if points>0: logline+="   修为 +"+("%.2f"%points if points<100 else MathUtils.format_number(points))
	else:
		if m.target==0 or n==m.target:
			m.target = n
			m.retry = RETRY
		m.level = fallback_level(m,n)
		m.stable = m.level
		logline = "第 %d 层受挫   ·   自动回刷第 %d 层"%[n,m.level]
	if m.target>0 and m.retry<=0:
		m.level = m.target
	spawn(id,m)
