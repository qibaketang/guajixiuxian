extends SceneTree
## Use an isolated APPDATA ending in ChangshengAudioReview. No system audio is recorded.
var bus
var view
var prefs
var record = AudioEffectRecord.new()

func _initialize():
	run.call_deferred()

func hold(seconds):
	await create_timer(seconds).timeout

func only_score(key):
	assert(bus.current_score==key)
	for name in bus._voices:
		var voice = bus._voices[name]
		assert(voice.playing==(key==name))
		if voice.playing:
			assert(voice.stream.loop and voice.volume_linear>.99)
			assert(voice.stream.get_length()>70)

func press(label):
	for b in view.ui.find_children("*","Button",true,false):
		if b.text==label and not b.disabled:
			b.pressed.emit()
			return
	assert(false,"Missing "+label)

func run():
	if not OS.get_environment("APPDATA").ends_with("ChangshengAudioReview"):
		quit(2)
		return
	bus=root.get_node("AudioManager")
	prefs=root.get_node("SettingsManager")
	prefs.reset_to_default()
	assert(AudioServer.get_bus_send(AudioServer.get_bus_index("Music"))=="Master")
	assert(AudioServer.get_bus_send(AudioServer.get_bus_index("Sfx"))=="Master")
	view=load("res://main.tscn").instantiate()
	root.add_child(view)
	await process_frame
	AudioServer.add_bus_effect(0,record)
	record.set_recording_active(true)
	bus.set_focused(true)
	await hold(6.0)
	only_score("title")
	view.start(1,true)
	bus.play_sfx("page")
	await hold(.56)
	assert(bus._voices.title.playing and bus._voices.cave.playing)
	await hold(1.2)
	only_score("cave")
	await hold(7.1)
	var t = bus._voices.cave.get_playback_position()
	view.show_page("宝匣")
	press("开启")
	await hold(2.36)
	press("装入 青梢剑")
	await hold(1.54)
	assert(bus._voices.cave.get_playback_position()>t+3)
	view.show_page("秘境")
	bus.play_sfx("page")
	await hold(1.6)
	press("挂机 · 第 1 层")
	await hold(8.4)
	only_score("realm")
	view.enter("realm_forest",true)
	await hold(1.59)
	only_score("trial")
	await hold(6.41)
	if view.sim.r.trial!="":
		view.withdraw()
		view.withdraw()
	await hold(2.0)
	only_score("realm")
	view.enter("",false)
	await hold(3.6)
	only_score("cave")
	assert(bus._voices.cave.get_playback_position()>t+5)
	record.set_recording_active(false)
	var track = record.get_recording()
	assert(track!=null and track.get_length()>36)
	var dir = "res://../素材试听/云海归途-0.22.3"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	assert(track.save_to_wav(ProjectSettings.globalize_path(dir+"/实机混音.wav"))==OK)
	print("Master capture ",track.get_length()," s, four scores, activity transitions, resume PASS")
	AudioServer.remove_bus_effect(0,0)
	view.set_process(false)
	view.show_page("设置")
	var sliders = view.ui.find_children("*","HSlider",true,false)
	assert(sliders.size()==3)
	for i in 3:
		var idx=AudioServer.get_bus_index(["Master","Music","Sfx"][i])
		sliders[i].value=0
		assert(AudioServer.is_bus_mute(idx))
		sliders[i].value=43+i
		assert(not AudioServer.is_bus_mute(idx))
		assert(abs(db_to_linear(AudioServer.get_bus_volume_db(idx))-(43+i)*.01)<.002)
	prefs.load_settings()
	assert(is_equal_approx(prefs.music_volume,.44))
	view.set_combat_sounds(false)
	prefs.combat_sounds=true
	prefs.load_settings()
	assert(not prefs.combat_sounds)
	var n=bus._next
	bus.play_sfx("hit")
	assert(bus._next==n)
	bus.play_sfx("chest")
	assert(bus._next!=n)
	bus.set_focused(false)
	assert(AudioServer.is_bus_mute(0) and not bus._voices.cave.playing)
	n=bus._next
	bus.play_sfx("tap")
	assert(bus._next==n)
	bus.set_focused(true)
	assert(not AudioServer.is_bus_mute(0) and bus._voices.cave.playing)
	prefs.reset_to_default()
	for key in ["title","realm","trial","cave","realm","trial","cave"]:
		bus.play_bgm(key)
		await hold(.05)
	await hold(1.48)
	only_score("cave")
	for key in ["cave","realm","trial","title"]:
		bus.play_bgm(key)
		var player=bus._voices[key]
		player.seek(player.stream.get_length()-.24)
		await hold(.66)
		assert(player.playing and player.get_playback_position()<1.0)
	for key in ["click","click_b","click_c","page","tap","coin","equip","loot","chest",
			"star","breakthrough","win","lose","clear","fail","hit","hit_b","hit_c","hurt",
			"guard","evade","error"]:
		var sample=load("res://assets/audio/sfx/sfx_"+key+".wav")
		assert(sample is AudioStreamWAV and sample.get_length()>.1 and sample.loop_mode==AudioStreamWAV.LOOP_DISABLED)
	print("Volume, combat switch, background silence, interrupted fades, 4 loops and 22 samples PASS")
	view.leave()
	press("退出游戏")
	assert(view.closing and bus.current_score=="")
	print("Normal exit requested")
