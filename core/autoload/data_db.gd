extends Node
## 【配置表仓库】启动时把 data/tables 里的表格读进内存，之后按编号查询。
##
## 一句话理解：这是游戏的“字典”。法宝有哪些、每座洞府什么价格，
## 都写在 data/tables 的 JSON 文件里，本脚本负责把它们读进来。
##
## 好处：想改数值，打开 JSON 改一个数字就行，完全不用碰代码，也不怕改坏语法。
##
## 用法：
##   var data = DataDB.get_entry("caves", "cave_01")   取一条
##   var all  = DataDB.get_all("caves")                 取整张表


## 表格文件夹路径
const TABLE_DIR: String = "res://data/tables/"

## 内存中的全部表格。结构：{ "表名": { "编号": {数据}, ... }, ... }
var _tables: Dictionary = {}


func _ready() -> void:
	_load_all_tables()


## 读取 data/tables 下所有 .json 文件
func _load_all_tables() -> void:
	var dir: DirAccess = DirAccess.open(TABLE_DIR)
	if dir == null:
		push_error("DataDB：找不到配置表文件夹 " + TABLE_DIR)
		return

	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		# 跳过文件夹和隐藏文件，只处理 .json
		if not dir.current_is_dir() and file_name.ends_with(".json"):
			var table_name: String = file_name.trim_suffix(".json")
			_tables[table_name] = _load_one_table(TABLE_DIR + file_name)
		file_name = dir.get_next()
	dir.list_dir_end()


## 读取单个 JSON 文件并解析成字典
func _load_one_table(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_warning("DataDB：配置表不存在 " + path)
		return {}

	# JSON 类是 Godot 自带的：parse 解析文本，data 取出结果
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	var text: String = file.get_as_text()
	var parsed: Variant = JSON.parse_string(text)

	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("DataDB：配置表格式有误（最外层必须是花括号包起来的对象）" + path)
		return {}

	return parsed


## 取得一张表里的某一条。参数：表名，编号。找不到返回空字典
func get_entry(table: String, id: String) -> Dictionary:
	var t: Dictionary = _tables.get(table, {})
	return t.get(id, {})


## 取得整张表。参数：表名
func get_all(table: String) -> Dictionary:
	return _tables.get(table, {})


## 判断一张表里是否存在某个编号
func has_entry(table: String, id: String) -> bool:
	return _tables.get(table, {}).has(id)
