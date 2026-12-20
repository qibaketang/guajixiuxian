extends SceneTree
# Supplemental acceptance suite. Never run with live player data.
var g
var db
var s
var save
var loot
const FOREST = "realm_forest"
const RAVINE = "realm_ravine"
func _initialize():
	run.call_deferred()

func fresh(realm=1):
	g.reset_new_game()
	g.talent_id = "talent_jingxin_common"
	g.set_realm(realm,1)
	g.recalculate_stats()
	s = load("res://journey.gd").new()
	s.init()
	s.r.root = "金"
	s.rng.seed = 4263
	s.r.seed = str(s.rng.state)
	s.refresh()

func snapshot():
	return JSON.parse_string(JSON.stringify(g.to_dict(),"",true,true))

func restore(data):
	g.from_dict(data.duplicate(true))
	s = load("res://journey.gd").new()
	s.init()

func level(id,n):
	assert(s.select(id))
	var m = s.battle()
	m.level = n
	m.best = n-1
	m.stable = n-1
	s.spawn(id,m)
	return m

func run():
	if not OS.get_environment("APPDATA").ends_with("ChangshengAcceptance"):
		quit(2)
		return
	g = root.get_node("GameState")
	db = root.get_node("DataDB")
	save = load("res://core/utils/save_utils.gd")
	loot = load("res://core/systems/loot_system.gd")
	if not check_progress():
		quit(1)
		return
	if not check_trial():
		quit(1)
		return
	if not check_boxes():
		quit(1)
		return
	if not check_builds():
		quit(1)
		return
	if not check_modifiers():
		quit(1)
		return
	if not check_promotion():
		quit(1)
		return
	if not check_combos():
		quit(1)
		return
	if not check_retries():
		quit(1)
		return
	if not check_economy():
		quit(1)
		return
	if not check_late_game():
		quit(1)
		return
	if not check_backup():
		quit(1)
		return
	for player in root.get_node("AudioManager").get_children():
		if player is AudioStreamPlayer: player.stop()
	var deadline = Time.get_ticks_msec()+250
	while Time.get_ticks_msec()<deadline:
		OS.delay_msec(10)
		await process_frame
	print("ACCEPTANCE PASS")
	quit()

func check_progress():
	fresh()
	var before = g.get_power()
	s.resume_game(31200)
	assert(s.current()=="" and s.r.seconds==28800 and s.summary.capped and g.get_power()>before)
	assert(g.crystal==0 and s.r.wins==0 and s.summary.loot.is_empty())
	for id in db.get_all("secret_realms"):
		for n in [1,3,33,544,3031]:
			var a = s.enemy(id,{"level":n})
			var b = s.enemy(id,{"level":n+1})
			assert(b.max>a.max and b.atk>a.atk and b.def>a.def)
	assert([9,10,11,99,100,101,110,200].map(s.kind)==["普通","精英","普通","普通","首领","普通","精英","首领"])
	fresh(6)
	g.token = 0
	g.energy = 0
	s.r.spent = 3
	var m = level(FOREST,18)
	s.resume_game(9)
	assert(m.level==27 and m.best==26 and s.summary.route.contains("新增 9 层"))
	s.attributes["命中"]=0
	s.resume_game(1)
	assert(m.level==27 and m.turn==1 and m.hp>0)
	var outcome = snapshot()
	restore(outcome)
	s.resume_game(0)
	assert(s.battle().level==27 and s.battle().turn==1 and s.r.wins==9 and g.crystal==outcome.crystal)
	assert(g.token==0 and g.energy==0 and s.r.spent==3)
	m = level(FOREST,128)
	var old = m.hp
	level(RAVINE,7)
	restore(snapshot())
	assert(s.battle().level==7)
	assert(s.select(FOREST))
	assert(s.battle().level==128 and s.battle().hp==old)
	var wins = s.r.wins
	s.battle().hp = 1
	s.attributes["命中"]=105
	s.advance(1)
	restore(snapshot())
	assert(s.battle().level==129 and s.r.wins==wins+1)
	s.resume_game(0)
	assert(s.battle().level==129 and s.r.wins==wins+1)
	assert(s.select(RAVINE) and s.battle().level==7)
	m = level(FOREST,99)
	m.hp=1
	s.attributes["命中"]=105
	s.resume_game(1)
	restore(snapshot())
	assert(s.battle().level==100 and s.battle().foe.type=="首领")
	m=s.battle()
	m.life=12
	m.hp=19
	m.turn=4
	restore(snapshot())
	m=s.battle()
	assert(m.life==12 and m.hp==19 and m.turn==4)
	m.recent={"98":"11111","99":"10000"}
	var coins = g.crystal
	s.resolve(FOREST,m,false,false)
	assert(m.target==100 and m.level==98 and m.life==g.hp_max and g.crystal==coins)
	assert(s.select(""))
	s.advance(15)
	assert(s.r.last_map==FOREST and m.retry==180)
	assert(s.select(RAVINE))
	s.advance(3)
	assert(m.retry==180)
	assert(s.select(FOREST))
	restore(snapshot())
	m=s.battle()
	s.resume_game(175)
	assert(m.target==100 and m.retry==5)
	s.resume_game(16)
	assert(m.best>=100 and m.target==0)
	fresh()
	m=level(FOREST,1)
	m.life=12
	m.hp=1
	g.cultivation=g.get_cultivation_required()-.001
	s.attributes["命中"]=105
	s.advance(1)
	assert(m.life==360 and g.hp_max==360 and g.item_counts.pill_heal_small==3)
	print("PASS idle, cap, adjacent stats, 18->27, cross-map, 99/100, retry, full health")
	return true

func check_trial():
	fresh(7)
	var m=level(FOREST,78)
	m.life=55
	var saved_hp=m.hp
	var normal=s.enemy(RAVINE,{"level":1})
	var trial=s.challenge_preview(RAVINE)
	assert(trial.max>normal.max and trial.atk>normal.atk)
	assert(s.select(RAVINE,true))
	var max_hp=s.battle().foe.max
	restore(snapshot())
	s.resume_game(900)
	assert(s.r.trial==RAVINE and s.r.spent==1 and s.battle().hp==max_hp)
	s.attributes["命中"]=105
	s.battle().hp=1
	s.advance(1)
	assert(s.current()==FOREST and s.battle().life==55 and s.battle().hp==saved_hp)
	var total=0
	for id in g.chests:
		assert(id.begins_with("trial_ravine"))
		total+=g.chests[id]
	assert(total==2 and g.crystal>=600)
	s.r.spent=3
	assert(not s.select(RAVINE,true))
	s.r.day="2001-01-01"
	s.daily()
	assert(s.r.spent==0)
	s.r.spent=1
	s.daily()
	assert(s.r.spent==1)
	print("PASS interrupted trial, no extra debit, two special chests, simulated rollover")
	return true

func check_boxes():
	fresh()
	var lv1=s.weights(1)
	for n in [1,101,1001,10001,90000]:
		var w=s.weights(n)
		assert(is_equal_approx(w.reduce(func(a,b):return a+b),1.0))
		assert(w.min()>0 and w[2]==lv1[2])
		assert(s.depth_bonus(n)<=1 and s.depth_bonus(n)>=0)
	assert(s.weights(10001)==s.weights(90000))
	assert(s.weights(1,true)==s.weights(10001,true))
	var rng=RandomNumberGenerator.new()
	rng.seed=99047
	var count=[0,0,0,0,0]
	var base_hours=12000
	var total=int(base_hours*3600/225)
	for i in total: count[s.pick_grade(rng.randf(),1)]+=1
	assert(is_equal_approx(total*lv1[3],2400) and is_equal_approx(total*lv1[4],100))
	print("12,000 effective hours / 192,000 base chests. Expected 2400, 100. Sample ",count)
	for id in ["forest","ravine","trial_forest","trial_ravine"]:
		for k in 5: loot.add_chest(id+str(k),16)
	var old = snapshot()
	restore(old)
	assert(g.chests.size()==20)
	seed(9835)
	for key in old.chests:
		for i in 16:
			var entry=loot.open_chest(key)
			assert(entry.gear.template in db.get_entry("chests",key).pool)
			assert(entry.quality>=0 and entry.quality<=14)
	var expected=JSON.stringify(g.gears)
	var pity=g.chest_pity.duplicate()
	restore(old)
	seed(9835)
	for key in old.chests:
		assert(loot.open_many(key,16).size()==16)
		assert(g.chests[key]==0)
	assert(expected==JSON.stringify(g.gears) and g.chest_pity==pity)
	print("PASS source isolation, reload, opening 320 single vs bulk including duplicates")
	return true

func item(key,slot=""):
	var d={"uid":g.gear_seq,"template":key,"quality":3,"refine":0,"nurture":0,"copies":0,"spirit":0}
	g.gears.append(d)
	g.gear_seq+=1
	if not slot.is_empty(): g.equipped_gear[slot]=d.uid
	return d

func check_builds():
	fresh()
	var mind=item("mind_forest")
	assert(not g.slot_unlocked("mind") and not g.wearing(mind.template))
	g.set_realm(2,1)
	assert(g.slot_unlocked("mind"))
	g.equipped_gear.mind=mind.uid
	g.cave_id="cave_03"
	s.refresh()
	s.resume_game(28800)
	assert(s.summary.opened.is_empty() and g.gate_ready() and g.storm_bank>0)
	restore(snapshot())
	assert(g.realm==2 and not g.slot_unlocked("artifact_1") and g.equipped_gear.mind==mind.uid)
	assert(g.Storm.attempt(s).won and g.realm==3 and g.slot_unlocked("spell_2"))
	g.set_realm(4,1)
	assert(g.slot_unlocked("artifact_1"))
	fresh(6)
	item("weapon_forest","weapon")
	item("spell_ravine","spell_1")
	item("spell_forest","spell_2")
	var a=item("artifact_forest","artifact_1")
	var b=item("artifact_ravine","artifact_2")
	var spare=item("artifact_mountain")
	g.recalculate_stats()
	s.refresh()
	assert(s.chase and s.attributes["金系增伤"]>=15)
	s.advance(1800)
	g.equipped_gear.artifact_1=spare.uid
	s.refresh()
	var at_swap=a.nurture
	var second=b.nurture
	s.advance(1800)
	assert(a.nurture==at_swap and b.nurture>=second+1800 and spare.nurture>=1800)
	level(FOREST,201)
	var initial=snapshot()
	s.advance(3600)
	var expected=snapshot()
	restore(initial)
	s.resume_game(3600)
	assert(s.r.root=="金" and s.chase)
	assert(snapshot().gears==expected.gears)
	assert(s.r.seed==expected.journey.seed and s.battle().level==expected.journey.maps[FOREST].level)
	assert(g.crystal==expected.crystal and is_equal_approx(g.cultivation,expected.cultivation))
	assert(snapshot().chests==expected.chests)
	print("PASS unlock, root, equipped vs idle nurture, 1 h online vs offline loadout")
	return true

func check_backup():
	fresh()
	g.current_slot=1
	g.crystal=45
	assert(g.autosave())
	g.crystal=66
	assert(g.autosave())
	var broken=FileAccess.open("user://saves/save_1.json",FileAccess.WRITE)
	broken.store_string("{")
	broken.close()
	assert(save.needs_recovery(1))
	var backup=save.load_game(1)
	assert(backup.crystal==45)
	restore(backup)
	assert(g.autosave() and not save.needs_recovery(1))
	assert(save.load_game(1).crystal==45)
	var bad = g.to_dict().duplicate(true)
	bad.journey.trial = FOREST
	bad.journey.maps[FOREST] = s.track(FOREST)
	bad.journey.fight = 43
	broken=FileAccess.open("user://saves/save_1.json",FileAccess.WRITE)
	broken.store_string(JSON.stringify(bad))
	broken.close()
	assert(save.needs_recovery(1))
	var future=g.to_dict()
	future.format_version=999
	var fp=FileAccess.open("user://saves/save_3.json",FileAccess.WRITE)
	fp.store_string(JSON.stringify(future))
	fp.close()
	assert(save.newer_slot(3) and save.load_game(3).is_empty() and not save.save_game(3,g.to_dict()))
	assert(save.newer_slot(3))
	print("PASS recover truncated primary, reject malformed battle state and protect newer saves")
	return true


func check_modifiers():
	fresh(6)
	s.attributes["伤害减免"]=25
	var a=s.mitigated(200,200,"火",100)
	s.attributes["火抗"]=40
	assert(a==400 and s.mitigated(200,200,"火",100)==340)
	assert(s.mitigated(200,200,"金",100)==400 and s.mitigated(0,0,"火",100)==100)
	var metal=s.spell_hit(1000,"金")
	var fire=s.spell_hit(1000,"火")
	s.attributes["金系增伤"]=0
	assert(metal>s.spell_hit(1000,"金") and fire==s.spell_hit(1000,"火"))
	item("spell_volcano","spell_1")
	s.refresh()
	var m=level(FOREST,100)
	m.foe.resist=150
	m.foe.combo=100
	m.foe.counter=100
	m.foe.atk=g.defense+100
	s.attributes["控制命中"]=100
	s.attributes["命中"]=105
	s.attributes["连击"]=100
	s.attributes["反击"]=100
	m.hp=999999
	var start_hp=m.hp
	s.advance(1)
	assert(m.hp<start_hp and s.actions.size()==2)
	assert(s.logline.contains("敌连击") and s.logline.contains("敌反击") and m.life==g.hp_max-200)
	assert(s.logline.contains("赤羽破") and s.logline.contains("连击") and s.logline.contains("反击") and not s.logline.contains("定身"))
	fresh(6)
	var spare=item("artifact_ravine")
	var relic=item("artifact_forest","artifact_1")
	item("neck_forest","neck")
	g.recalculate_stats()
	s.refresh()
	assert(s.attributes["宝箱掉率"]>0 and s.attributes["蕴养速度"]>0)
	m=level(FOREST,41)
	m.target=100
	m.retry=180
	m.best=999999
	var initial=snapshot()
	s.advance(150)
	var last=snapshot()
	assert(relic.nurture>150 and spare.nurture==0)
	restore(initial)
	s.resume_game(150)
	assert(last.gears==snapshot().gears and last.chests==snapshot().chests and last.crystal==g.crystal)
	assert(last.journey.seed==s.r.seed)
	restore(initial)
	s.battle().best=99
	s.resume_game(150)
	assert(last.chests==snapshot().chests and last.crystal==g.crystal and last.journey.seed==s.r.seed)
	g.equipped_gear.clear()
	s.refresh()
	assert(s.attributes["宝箱掉率"]==0 and s.attributes["蕴养速度"]==0)
	print("PASS independent damage, cross-element cast, control, followups, actual farming level, extra modifiers")
	return true

func check_promotion():
	fresh(6)
	var relic=item("artifact_forest","artifact_1")
	relic.nurture=2430
	relic.copies=1
	assert(g.promote(relic.uid,0))
	assert(not g.promote(relic.uid,0) and not g.promote(relic.uid,1))
	restore(snapshot())
	relic=g.find_gear(g.equipped_gear.artifact_1)
	assert(relic.refine==1 and relic.nurture==2430 and relic.copies==0)
	assert(s.ability.artifact_1.stars==1 and g.nurture_level(relic)==1)
	fresh(6)
	loot.add_chest("forest0",360)
	var origin=snapshot()
	seed(562)
	loot.open_many("forest0",360)
	assert(g.gears.size()==10 and g.equipped_gear.is_empty())
	for i in g.gears:
		var kind=db.get_entry("gear",i.template).type
		if kind in ["manual","spell","mind"]:
			assert(i.refine>=2 and not g.promote(i.uid,i.refine))
		else:
			assert(i.refine==0 and i.copies>0)
			assert(g.promote(i.uid,0))
	var batch=snapshot()
	restore(origin)
	seed(562)
	for n in 360: loot.open_chest("forest0")
	for i in g.gears:
		if i.refine==0: assert(g.promote(i.uid,0))
	assert(batch.gears==snapshot().gears)
	var old=g.get_power()
	var spell
	for it in g.gears:
		if it.template=="spell_forest": spell=it
	g.equipped_gear.spell_3=spell.uid
	g.recalculate_stats()
	assert(g.get_power()>old)
	g.unequip_slot("spell_3")
	restore(snapshot())
	assert(batch.gears==snapshot().gears and g.get_power()==old)
	print("PASS equipment vs skill duplicates, promote vs single, nurture retention, unequipped skill")
	return true

func check_combos():
	var rules=db.get_all("combos")
	assert(rules.size()>=9)
	for key in rules:
		fresh(6)
		var parts=rules[key].needs
		var slots=[]
		for template in parts:
			var kind=db.get_entry("gear",template).type
			var slot=kind+"_1" if kind in ["ring","spell","manual","artifact"] else kind
			item(template,slot)
			slots.append(slot)
		s.refresh()
		assert(s.combos==[key])
		var old_stats=s.attributes.duplicate()
		restore(snapshot())
		assert(s.combos==[key] and old_stats==s.attributes)
		var second=g.find_gear(g.equipped_gear[slots[1]])
		second.copies+=10
		s.refresh()
		assert(old_stats==s.attributes)
		g.unequip_slot(slots[1])
		s.refresh()
		assert(s.combos.is_empty())
		for stat in rules[key].mods:
			assert(old_stats[stat]>=s.attributes[stat]+rules[key].mods[stat]-.001)
	fresh(6)
	item("spell_forest","spell_1")
	item("spell_ravine","spell_2")
	item("spell_volcano","spell_3")
	s.refresh()
	s.attributes["命中"]=110
	var m=level(FOREST,1)
	m.hp=9999999
	for name in ["碧鳞破","掠影诀","守势蓄力","赤羽破"]:
		s.advance(1)
		assert(s.logline.contains(name))
	assert(m.casts==3)
	print("PASS all 9 combinations, no duplicate effects, removal, reload, spell order past guard")
	return true

func check_retries():
	fresh(7)
	var m=level(FOREST,99)
	m.hp=1
	s.attributes["命中"]=105
	s.resume_game(1)
	restore(snapshot())
	assert(s.battle().level==100)
	s.attributes["命中"]=105
	s.advance(1)
	assert(s.battle().level==101 and s.r.wins==2)
	restore(snapshot())
	assert(s.battle().level==101 and s.r.wins==2)
	fresh()
	# 这里要观察同一低境界连续两轮重试。新曲线静修 500 秒足以连破多层。
	g.auto_breakthrough=false
	m=level(FOREST,100)
	m.recent={"98":"11111","99":"00100"}
	s.resolve(FOREST,m,false,false)
	assert(m.level==98 and m.target==100)
	s.select("")
	s.advance(500)
	# 只验重试时钟。测试用的境界冻结不再写入存档，清掉这段模拟的修为再读档。
	g.cultivation=0.
	s.select(FOREST)
	restore(snapshot())
	g.auto_breakthrough=false
	m=s.battle()
	s.resume_game(405)
	assert(m.target==100 and m.best==99 and m.retry>0 and m.retry<=180)
	assert(m.recent["100"].ends_with("000") and s.r.spent==0)
	g.set_realm(6,1)
	g.recalculate_stats()
	s.refresh()
	s.resume_game(240)
	assert(m.best>=100)
	fresh()
	m=level(FOREST,1)
	m.life=12
	m.hp=1
	g.cultivation=g.get_cultivation_required()-.001
	s.attributes["命中"]=105
	s.resume_game(1)
	assert(m.life==360 and g.item_counts.pill_heal_small==3)
	print("PASS two offline retry periods, later win, reloaded 99->100->101, offline full life")
	return true

func check_economy():
	fresh(6)
	var prev=0
	var chest_names={}
	for id in db.get_all("secret_realms"):
		var d=db.get_entry("secret_realms",id)
		var stage=s.enemy(id,{"level":1})
		var boss=s.challenge_preview(id)
		assert(stage.atk<boss.atk and stage.max<boss.max)
		var value=db.get_entry("gear","weapon_"+d.prefix).attack
		assert(value>prev and db.get_entry("gear","weapon_trial_"+d.prefix).attack>value)
		prev=value
		for k in 5:
			for prefix in ["","trial_"]:
				var box=db.get_entry("chests",prefix+d.prefix+str(k))
				assert(box.source==id and box.grade==k and not chest_names.has(box.name))
				chest_names[box.name]=true
		var m=level(id,1)
		m.time=120
		var coins=g.crystal
		s.resolve(id,m,true,false)
		var normal=g.crystal-coins
		coins=g.crystal
		assert(s.select(id,true))
		s.resolve(id,s.battle(),true,true)
		assert(g.crystal-coins>normal and s.r.last_trial.won and s.current()==id)
		s.r.spent=0
	var higher=-1
	for k in 5:
		var key="forest"+str(k)
		loot.add_chest(key,5000)
		seed(2001)
		var high=0
		for result in loot.open_many(key,5000):
			if result.quality>=8: high+=1
		assert(high>higher)
		higher=high
		print(key," 玄品上阶或以上 ",high,"/5000")
	assert(chest_names.size()==50)
	print("PASS all maps, 50 unique chest names, gear scaling, increasing quality, ordinary vs challenge")
	return true

func check_late_game():
	fresh(6)
	g.crystal=12800
	for id in ["cave_02","cave_03","cave_04"]:
		var price=db.get_entry("caves",id).price
		assert(g.spend_crystal(int(price)))
		g.owned_caves.append(id)
		g.cave_id=id
	assert(g.crystal==0 and g.get_cave_mult()==4.0)
	assert(not g.buy_item("pill_heal_small"))
	g.crystal=1050
	var before=g.get_power()
	for id in ["rune_attack","rune_defense","rune_vitality","pill_heal_small"]: assert(g.buy_item(id))
	assert(g.crystal==0 and g.get_power()>before and g.item_counts.pill_heal_small==4)
	assert(g.get_upgrade_price("rune_attack")==480)
	restore(snapshot())
	assert(g.owned_caves.size()==4 and g.upgrades.rune_attack==1)
	g.set_realm(9,8)
	g.recalculate_stats()
	g.cultivation=g.get_cultivation_required()-.01
	s.refresh()
	s.advance(1)
	assert(g.get_step()==80)
	var final_amount=g.cultivation
	s.resume_game(28800)
	assert(g.cultivation==final_amount and s.summary.earned==0)
	assert(not g.try_breakthrough())
	fresh(6)
	g.token=0
	s.select(FOREST)
	s.r.spent=2
	s.track(FOREST).best=340
	assert(s.challenge_level(FOREST)==136)
	assert(s.select(FOREST,true))
	var locked=s.battle().foe.duplicate()
	s.track(FOREST).best=590
	restore(snapshot())
	assert(s.battle().foe==JSON.parse_string(JSON.stringify(locked)))
	s.battle().life=1
	var pills=g.item_counts.pill_heal_small
	s.advance(1)
	assert(g.item_counts.pill_heal_small==pills-1)
	print("PASS buying caves and runes, ceiling, saved challenge difficulty and auto healing")
	return true
