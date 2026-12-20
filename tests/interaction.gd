extends SceneTree
## Run with --fixed-fps 30 and an isolated APPDATA ending in ChangshengInteraction.
var view
var prefs
var pointer := Vector2.ZERO

func _initialize():
	run.call_deferred()

func frames(count):
	for i in count: await process_frame

func aim(point):
	var motion = InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	motion.relative = point-pointer
	pointer = point
	root.push_input(motion,true)

func click(down):
	var event = InputEventMouseButton.new()
	event.position = pointer
	event.global_position = pointer
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	root.push_input(event,true)

func key(code):
	for down in [true,false]:
		var event = InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event,true)

func find_button(caption,scope=null):
	if not scope: scope = view.ui
	for b in scope.find_children("*","Button",true,false):
		if b.text==caption: return b
	assert(false,"Missing "+caption)
	return null

func snap(title):
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(preload("res://tests/capture.gd").file(title))==OK)

func run():
	if not OS.get_environment("APPDATA").ends_with("ChangshengInteraction"):
		quit(2)
		return
	prefs = root.get_node("SettingsManager")
	prefs.interface_motion = true
	view = load("res://main.tscn").instantiate()
	root.add_child(view)
	await frames(2)
	if DisplayServer.get_name()!="headless": root.position = Vector2i(-4000,-4000)
	view.set_process(false)
	view.start(1,true)
	view.g.cultivation = 35
	view.refresh()
	await frames(10)
	await snap("新卷提示")
	view.note.hide()
	for resolution in prefs.get_resolutions():
		if DisplayServer.get_name()!="headless":
			root.size = resolution
			await frames(3)
		var gift = find_button("开启赠礼")
		var rect = gift.get_global_rect()
		for i in 3:
			for tick in 8:
				aim(rect.get_center())
				await process_frame
			assert(gift.is_hovered() and is_equal_approx(gift.warmth,1.0))
			if i==0 and resolution.x==1280: await snap("按钮悬停")
			click(true)
			await frames(2)
			assert(gift.get_draw_mode()==BaseButton.DRAW_PRESSED)
			if i==0 and resolution.x==1280: await snap("按钮按下")
			aim(Vector2(800,480))
			click(false)
			gift.release_focus()
			await frames(7)
			assert(is_zero_approx(gift.warmth) and gift.get_global_rect()==rect)
		assert(view.manual_btn.disabled and view.page=="静修")
		# The letter occupies the manual button's old position when auto is on.
		if not view.manual_btn.visible:
			aim(view.mail_btn.get_global_rect().get_center())
			click(true)
			click(false)
			await frames(5)
			assert(view.get_child(-1) is ColorRect)
			key(KEY_ESCAPE)
			await frames(3)
			aim(view.idle_toggle.get_global_rect().get_center())
			click(true)
			click(false)
			await frames(10)
		assert(view.manual_btn.is_visible_in_tree() and view.manual_btn.disabled)
		assert(not view.manual_btn.get_global_rect().intersects(view.mail_btn.get_global_rect()))
		aim(view.manual_btn.get_global_rect().get_center())
		click(true)
		click(false)
		await frames(3)
		assert(is_zero_approx(view.manual_btn.warmth) and view.g.get_step()==0)
		aim(Vector2(800,480))
		view.activity.grab_focus()
		await frames(7)
		assert(view.activity.has_focus() and view.activity.warmth==1)
		if resolution.x==1280: await snap("键盘焦点")
		key(KEY_ENTER)
		await frames(7)
		assert(view.get_child(-1) is ColorRect)
		assert(root.gui_get_focus_owner().text=="继续挂机")
		key(KEY_ESCAPE)
		await frames(2)
		assert(view.activity.has_focus())
		view.activity.release_focus()
		print("Mouse x3, keyboard, modal close ",resolution," PASS")
	if DisplayServer.get_name()!="headless":
		root.size = Vector2i(1280,720)
		await frames(4)
	var filter = ColorRect.new()
	filter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	filter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var gray = Shader.new()
	gray.code = """shader_type canvas_item;
uniform sampler2D screen_tex: hint_screen_texture, filter_nearest;
void fragment(){
	vec3 base=texture(screen_tex,SCREEN_UV).rgb;
	COLOR=vec4(vec3(dot(base,vec3(0.2126,0.7152,0.0722))),1.);
}"""
	filter.material = ShaderMaterial.new()
	filter.material.shader = gray
	root.add_child(filter)
	await frames(12)
	await snap("静修灰度")
	filter.queue_free()
	await frames(2)
	aim(find_button("开启赠礼").get_global_rect().get_center())
	click(true)
	click(false)
	assert(view.page=="开箱收获" and view.g.gears.size()==1)
	assert(view.content.modulate.a<1)
	await frames(13)
	assert(view.content.modulate.a==1)
	aim(Vector2(800,480))
	view.show_page("设置")
	await frames(10)
	assert(view.scroll.get_v_scroll_bar().max_value<=view.scroll.size.y)
	await snap("界面动效")
	var instant = find_button("即显")
	aim(instant.get_global_rect().get_center())
	click(true)
	click(false)
	await frames(3)
	assert(not prefs.interface_motion and view.scroll.scroll_vertical==0)
	prefs.interface_motion = true
	prefs.load_settings()
	assert(not prefs.interface_motion)
	view.show_page("静修")
	assert(view.content.modulate.a==1.0)
	view.report()
	assert(view.get_child(-1).modulate.a==1.0)
	key(KEY_ESCAPE)
	await frames(2)
	view.set_motion(true)
	prefs.interface_motion = false
	prefs.load_settings()
	assert(prefs.interface_motion)
	for i in 10:
		view.show_page("秘境")
		view.show_page("宝匣")
		view.show_page("行囊")
		await process_frame
	await frames(10)
	assert(view.page=="行囊" and view.content.modulate.a==1.0)
	assert(view.g.gears.size()==1 and view.g.chests.starter==0)
	view.queue_free()
	await frames(10)
	print("Motion preference, settings fit, 30 rapid page changes, starter loot PASS")
	await root.get_node("AudioManager").drain()
	quit()
