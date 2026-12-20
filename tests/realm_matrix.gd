extends SceneTree
## T11. Five routes go through the same rules with different monsters, skills, pools and play states.
const Capture = preload("res://tests/capture.gd")
var game
var g
var db
var sim
var loot
var names = {}
var templates = {}
var display = DisplayServer.get_name()!="headless"

func _initialize():
	run.call_deferred()

func snap(title):
	if not display: return
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(Capture.file(title))==OK)

func fresh(realm=9):
	g.reset_new_game()
	g.set_realm(realm,9)
	g.talent_id = "talent_jingxin_common"
	g.recalculate_stats()
	sim = load("res://journey.gd").new()
	sim.init()
	sim.r.root = "木"
	sim.rng.seed = 384792
	sim.r.seed = str(sim.rng.state)
	sim.refresh()
	game.sim = sim
	game.life = 0
	game.note.hide()

func level(id,n):
	assert(sim.select(id))
	var m = sim.track(id)
	m.level = n
	m.best = n-1
	sim.spawn(id,m)
	return m

func check_pools(id,d):
	var parts = []
	for kind in 2:
		var prefix = ("trial_" if kind else "")+d.prefix
		var pool = db.get_entry("chests",prefix+"0").pool
		assert(pool.size()==10)
		for template in pool:
			assert(not templates.has(template) and db.get_entry("gear",template).source==id)
			templates[template] = id
		for i in 5:
			var key = prefix+str(i)
			var box = db.get_entry("chests",key)
			assert(not names.has(box.name))
			names[box.name] = id
			assert(box.source==id and box.trial==(kind==1) and box.grade==i and box.pool==pool)
			loot.add_chest(key,64)
			for result in loot.open_many(key,64):
				assert(result.gear.template in pool and result.quality>=0 and result.quality<=14)
			assert(g.chests[key]==0 and g.equipped_gear.is_empty())
		assert(g.gears.size()==10*(kind+1))
		parts.append(db.get_entry("chests",prefix+"4").name)
	var recipes = []
	for combo in db.get_all("combos").values():
		for template in combo.needs:
			if db.get_entry("gear",template).source==id:
				recipes.append(combo.name)
				break
	assert(not recipes.is_empty())
	print(d.name," POOL ",parts," 20 unique items 640 draw checks, recipes ",recipes)
	return true

func mechanic(id,m):
	sim.attributes["命中"] = 105
	sim.attributes["暴击率"] = 0
	var raw = maxi(1,int(m.foe.atk-g.defense))
	var base = maxi(1,int(g.attack-m.foe.def))
	var start = m.life
	var enemy_hp = m.hp
	m.turn = 1
	match id:
		"realm_forest":
			assert("蛇毒将至" in game.enemy_intent(m))
			m.turn = 2
			assert("蛇毒" in sim.retaliation(m,false))
			assert(m.poison==1 and start-m.life==raw+ceili(.025*g.hp_max))
			m.turn = 3
			sim.retaliation(m,true)
			assert(m.poison==0)
		"realm_ravine":
			m.life = g.hp_max*.3
			start = m.life
			assert("追击" in game.enemy_intent(m))
			assert("追击" in sim.retaliation(m,false))
			assert(is_equal_approx(start-m.life,raw+ceil(.6*raw)))
		"realm_mountain":
			assert("石甲" in game.enemy_intent(m) and "石甲" in sim.attack(m,false))
			assert(enemy_hp-m.hp==maxi(1,int(.6*base)))
			m.turn = 3
			sim.attack(m,true)
			assert("破甲" in game.enemy_intent(m))
			enemy_hp = m.hp
			m.turn = 4
			assert("破甲" in sim.attack(m,false) and enemy_hp-m.hp==base*3)
		"realm_volcano":
			assert("聚焰" in game.enemy_intent(m))
			sim.retaliation(m,false)
			assert(m.heat==1 and start-m.life==ceil(raw*1.2))
			m.turn = 2
			sim.retaliation(m,false)
			assert(m.heat==2 and "散焰" in game.enemy_intent(m))
			m.turn = 3
			sim.retaliation(m,true)
			assert(m.heat==0)
		"realm_abyss":
			assert("退潮" in sim.attack(m,false))
			assert(enemy_hp-m.hp==int(base*1.4))
			m.turn = 2
			assert("涨潮" in game.enemy_intent(m))
			m.turn = 3
			assert("涨潮" in sim.retaliation(m,true))
			assert(start-m.life==int(ceil(3*1.5*raw)*.15))
		_: return false
	return true

func check_level(id,d,index):
	if d.min_realm>1:
		fresh(int(d.min_realm)-1)
		assert(not sim.select(id) and not sim.select(id,true) and sim.r.spent==0)
	fresh(int(d.min_realm))
	var m = level(id,1)
	var first = m.foe
	assert(first.type=="普通" and first.name==db.get_entry("monsters",d.waves[0]).name)
	game.show_page("交锋")
	assert(game.art.tile==index and not game.art.boss)
	await snap(id+"初遇")
	m = level(id,10)
	game.update_battle()
	assert(game.art.elite and m.foe.type=="精英" and m.foe.max>first.max)
	m = level(id,100)
	game.update_battle()
	assert(m.special==id and game.art.tile==index+5 and game.art.boss)
	assert(m.foe.name==db.get_entry("monsters",d.waves[-1]).name)
	await snap(id+"百层")
	game.trial_preview(id)
	await snap(id+"试炼")
	game.get_child(-1).queue_free()
	await process_frame
	game.preview(id)
	await snap(id+"图鉴")
	game.get_child(-1).queue_free()
	await process_frame
	fresh()
	m = level(id,100)
	assert(mechanic(id,m))
	var boss = m.foe
	fresh()
	m = level(id,1)
	var saved = m.duplicate(true)
	var challenge = sim.challenge_preview(id)
	assert(sim.select(id,true) and sim.r.spent==1 and sim.battle().foe==challenge)
	sim.resume_game(8*3600)
	assert(sim.r.spent==1 and sim.battle().turn==0 and sim.summary.is_empty())
	var turns = 0
	while sim.r.trial!="" and turns<120:
		sim.advance(1)
		turns+=1
	assert(sim.r.last_trial.won and sim.r.trial=="" and m==saved and sim.current()==id)
	assert(sim.session_boxes==2 and sim.session_coins>=300*d.min_realm)
	for box in sim.r.boxes:
		assert(box.begins_with("trial_"+d.prefix))
	var coins = sim.session_coins
	sim.advance(1)
	assert(sim.r.spent==1 and not sim.track(id)==saved)
	print(d.name," PASS first HP=",first.max," ATK=",first.atk," DEF=",first.def," boss100 HP=",boss.max," ATK=",boss.atk," DEF=",boss.def," trial1 HP=",challenge.max," ATK=",challenge.atk," DEF=",challenge.def," turns=",turns," payout=",coins," + 2")
	fresh()
	assert(check_pools(id,d))
	return true

func run():
	if not OS.get_environment("APPDATA").ends_with("BixiaoFiveRealms"):
		quit(2)
		return
	db = root.get_node("DataDB")
	g = root.get_node("GameState")
	loot = load("res://core/systems/loot_system.gd")
	root.get_node("SettingsManager").interface_motion = false
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	await process_frame
	if display: root.size=Vector2i(1280,720)
	seed(147135)
	var all = db.get_all("secret_realms")
	for id in all:
		if not await check_level(id,all[id],all.keys().find(id)):
			quit(1)
			return
	assert(names.size()==50 and templates.size()==100)
	game.queue_free()
	await process_frame
	await root.get_node("AudioManager").drain()
	print("REALM MATRIX PASS 5 realms, 10 encounters, 5 mechanics, 50 named chests, 3200 openings and restored plans")
	quit()
