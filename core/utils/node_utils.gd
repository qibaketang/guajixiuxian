class_name NodeUtils
## 【节点工具】查找节点、安全释放、批量创建界面元素。


## 安全地取得一个节点。找不到时返回 null，不报错中断。
## 参数：从哪个节点开始找，节点路径
static func find(parent: Node, path: NodePath) -> Node:
	if parent == null or not parent.has_node(path):
		return null
	return parent.get_node(path)


## 延迟释放一个节点。
## 不能在“同一帧”里直接删除正在被使用的节点（会崩溃），所以统一用这个方法
static func safe_free(node: Node) -> void:
	if is_instance_valid(node):
		node.queue_free()


## 清空一个容器里的所有子节点。列表刷新前先清空旧内容时用
static func clear_children(container: Node) -> void:
	for child in container.get_children():
		child.queue_free()


## 创建一行文字标签。参数：文字，字号。返回创建好的 Label 节点
static func make_label(text: String, font_size: int = 18) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	return label


## 创建一个按钮。参数：文字，点击时调用的函数
static func make_button(text: String, on_pressed: Callable) -> Button:
	var btn: Button = Button.new()
	btn.text = text
	btn.pressed.connect(on_pressed)
	return btn
