extends RefCounted
## Each equipped loadout can name ONE relic by template. A battle remembers
## that instruction from its opening. No additional random roll is consumed.
const MAIN=["artifact_forest","artifact_volcano","artifact_trial_mountain"]
const EFFECTS={
	"artifact_forest":["蜕鳞","清掉已有蛇毒。若无毒，恢复气血上限的 3%。","满血且无毒时只会损失本次法宝伤害。"],
	"artifact_trial_forest":["伏牙","下一次主击命中时，额外造成攻击的 25% 伤害。","本场若没有下一次命中，追加伤害作废。"],
	"artifact_ravine":["听雪","此后首次受到有效伤害时，该次伤害降低 14%。","回澜完全挡住的伤害不消耗听雪。"],
	"artifact_trial_ravine":["缺月","发动前敌人气血低于一半，本次主击额外造成攻击的 32% 伤害。","恰好半血或高于半血时，没有额外伤害。"],
	"artifact_mountain":["守岳","下一次自动守势，恢复已损气血的 12%。","满血时无额外回复。不会复活。"],
	"artifact_trial_mountain":["裂山","下一次有效主击额外忽略敌方 18% 防御。","总破甲不超过 80%。与镇岳道印分开使用。"],
	"artifact_volcano":["借火","下一次施放火系术法时，该术法的伤害提高 25%。","请佩戴火系术法。若本场没有后续火术，只有伤害折让。"],
	"artifact_trial_volcano":["余烬","随后两次主击命中时，各附加攻击 14% 的火伤。","余烬随火系增伤提高，不会引发额外追击。"],
	"artifact_abyss":["循潮","下次受击后若仍存活，返还实际扣血的 20%。","不能抵挡致命一击。"],
	"artifact_trial_abyss":["满潮","下次蓄势主击命中时，附加攻击 30% 的水伤。","下一次守势后才有机会发动，短战可能用不上。"]
}
const EMPTY="守常"
const PLANS=["静修","推层","挑战"]
var g
var state:Dictionary

func init(game):
	g=game
	var raw=g.journey.get("temper",{})
	if not raw is Dictionary: raw={}
	state={"version":1,"visited":raw.get("visited") is bool and raw.visited,"active":"","builds":{},"last":{}}
	if state.visited and raw.get("active") in EFFECTS and g.wearing(raw.active): state.active=raw.active
	if raw.get("builds") is Dictionary:
		for title in PLANS:
			var key=raw.builds.get(title)
			if key=="" or key in EFFECTS: state.builds[title]=key
	if raw.get("last") is Dictionary:
		for key in EFFECTS:
			var item=raw.last.get(key)
			if not item is Array: continue
			var lines=[]
			for line in item.slice(0,5):
				if line is String: lines.append(line.left(76))
			if not lines.is_empty(): state.last[key]=lines
	g.journey.temper=state
	# Existing battles keep their own choice, even when the player has since
	# changed loadout. A legacy battle without instructions finishes normally.
	for battle in g.journey.get("maps",{}).values():
		restore(battle)
	if g.journey.has("fight"): restore(g.journey.fight)

func restore(m):
	if not m is Dictionary: return
	if not m.has("temper") and not m.has("spent_power") and not m.has("pending"): return
	var key=m.get("temper","")
	if not state.visited or key not in EFFECTS:
		start(m,"")
		return
	if not m.get("spent_power") is bool or not m.spent_power:
		start(m,key)
		return
	# Discard a broken follow-up without granting a second activation.
	if not m.has("pending") or m.pending!=title(key) or title(key) in ["蜕鳞","缺月"]: m.pending=""
	if typeof(m.get("charges")) not in [TYPE_FLOAT,TYPE_INT]: m.charges=0
	m.charges=clampi(int(m.charges),0,2)
	if m.charges==0 and m.pending=="余烬": m.pending=""
	var safe=[]
	if m.get("temper_notes") is Array:
		for entry in m.temper_notes.slice(0,4):
			if entry is String: safe.append(entry.left(76))
	m.temper_notes=safe

func can_commit():
	return g.has_save and g.journey.get("trial","")==""

func visit():
	if not can_commit() or g.realm<4: return false
	if state.visited: return true
	state.visited=true
	if g.autosave(): return true
	state.visited=false
	return false

func refresh():
	if state.get("active","")!="" and not g.wearing(state.active): state.active=""

func usable(key):
	return key=="" or (state.visited and key in EFFECTS and g.wearing(key))

func choose(key):
	if not can_commit() or not usable(key) or state.active==key: return false
	var previous=state.active
	state.active=key
	if g.autosave(): return true
	state.active=previous
	return false

func select_build(title):
	if not can_commit(): return
	var key=state.builds.get(title)
	if key!=null and usable(key): state.active=key
	refresh()

static func title(key):
	return EFFECTS[key][0] if key in EFFECTS else EMPTY

static func interval(stars):
	return 4 if stars>=3 else 5

static func start(m,key):
	m.temper=key if key in EFFECTS else ""
	m.spent_power=false
	m.pending=""
	m.charges=0
	m.temper_notes=[]

static func note(m,description):
	if not m.has("temper_notes"): m.temper_notes=[]
	m.temper_notes.append("第 %d 回合   "%int(m.turn)+description)

static func heal(m,hp,amount):
	if m.life<=0: return 0
	var before=m.life
	m.life=minf(hp,m.life+maxi(0,int(amount)))
	return maxi(0,int(m.life-before))

static func guard(m,hp):
	if m.get("pending","")!="守岳" or m.life<=0: return ""
	m.pending=""
	var n=heal(m,hp,(hp-m.life)*.12)
	note(m,"守岳  回气 +%d"%n)
	return "守岳 +%d"%n

static func penetrate(m,before):
	if m.get("pending","")!="裂山": return before
	m.pending=""
	var after=maxf(before,minf(.8,before+.18))
	note(m,"裂山  主击破甲 +%.1f%%"%[(after-before)*100.])
	return after

static func strike(m,sim,charged):
	var amount=0
	match m.get("pending",""):
		"伏牙":
			amount=int(sim.g.attack*.25)
			note(m,"伏牙  追加 +%d"%amount)
		"余烬":
			amount=sim.spell_hit(sim.g.attack*.14,"火")
			m.charges-=1
			note(m,"余烬  火伤 +%d"%amount)
			if m.charges>0: return amount
		"满潮":
			if not charged: return 0
			amount=sim.spell_hit(sim.g.attack*.3,"水")
			note(m,"满潮  水伤 +%d"%amount)
		_: return 0
	m.pending=""
	return amount

static func spell(m,element,damage):
	if m.get("pending","")!="借火" or element!="火": return damage
	m.pending=""
	var result=int(damage*1.25)
	note(m,"借火  火术 %d → %d"%[damage,result])
	return result

static func release(m,template,base,game):
	if template=="" or m.get("temper","")!=template or m.get("spent_power",false) or m.life<=0 or m.hp<=0:
		return base
	m.spent_power=true
	var effect=title(template)
	var result=int(base*.8)
	var text=effect+"  法宝 %d → %d"%[base,result]
	match effect:
		"蜕鳞":
			if m.get("poison",0)>0:
				m.poison=0
				text+="  解毒"
			else: text+="  回气 +%d"%heal(m,game.hp_max,game.hp_max*.03)
		"缺月":
			if m.hp<m.foe.max*.5:
				var bonus=int(game.attack*.32)
				result+=bonus
				text+="  追击 +%d"%bonus
			else: text+="  敌血未过半"
		_:
			m.pending=effect
			if effect=="余烬": m.charges=2
	note(m,text)
	return result

static func mitigate(m,hurt):
	if hurt<=0 or m.get("pending","")!="听雪": return hurt
	m.pending=""
	var reduced=ceili(hurt*.86)
	note(m,"听雪  抵挡 %d"%(hurt-reduced))
	return reduced

static func refund(m,hp,hurt):
	if m.life<=0 or hurt<=0 or m.get("pending","")!="循潮": return
	m.pending=""
	note(m,"循潮  回气 +%d"%heal(m,hp,hurt*.20))

func remember(m):
	if not m.get("spent_power",false): return
	var key=m.get("temper","")
	if key not in EFFECTS: return
	var lines=m.temper_notes.duplicate()
	if m.pending!="": lines.append("本场结束，"+m.pending+"未用尽。")
	state.last[key]=lines

static func schedule(item,steps=12):
	var rounds=[]
	for t in range(1,steps+1):
		if t%3!=0 and t%interval(item.get("refine",0))==0: rounds.append(t)
	return rounds
