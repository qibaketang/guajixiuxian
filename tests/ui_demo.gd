extends "res://tests/interaction.gd"
## Record this script with Godot --write-movie and a separate empty user directory.
func activate(control):
	var position = control.get_global_rect().get_center()
	for i in 10:
		aim(position)
		await process_frame
	click(true)
	await frames(4)
	click(false)
	await frames(1)
	aim(Vector2(820,730))

func nav(destination):
	for b in view.ui.find_children("*","Button",true,false):
		if b.accessibility_name==destination:
			await activate(b)
			return
	assert(false,"Missing navigation item")

func run():
	if not OS.get_environment("APPDATA").ends_with("ChangshengUIDemo"):
		quit(2)
		return
	root.get_node("SettingsManager").quiet_background = false
	view = load("res://main.tscn").instantiate()
	root.add_child(view)
	await frames(3)
	root.position = Vector2i(-4000,-4000)
	await frames(102)
	var slot
	for b in view.ui.find_children("*","Button",true,false):
		if b.accessibility_name.begins_with("第 1 卷"):
			slot = b
	assert(slot!=null)
	await activate(slot)
	assert(view.page=="静修")
	await frames(52)
	key(KEY_H)
	await frames(67)
	key(KEY_H)
	await frames(18)
	await nav("宝匣")
	await frames(30)
	await activate(find_button("开启"))
	assert(view.page=="开箱收获")
	await frames(54)
	await activate(find_button("装入 青梢剑"))
	assert(view.page=="行囊")
	await frames(50)
	await nav("秘境")
	await frames(37)
	await activate(find_button("挂机 · 第 1 层"))
	assert(view.page=="交锋")
	await frames(160)
	await nav("世界")
	await activate(find_button("山海志"))
	await frames(65)
	await activate(view.activity)
	await frames(34)
	await activate(view.activity)
	await frames(50)
	key(KEY_ESCAPE)
	await frames(22)
	await activate(find_button("回府打坐"))
	await frames(44)
	assert(view.page=="静修" and view.g.equipped_gear.has("weapon"))
	print("UI DEMO PASS")
	await root.get_node("AudioManager").drain()
	quit()
