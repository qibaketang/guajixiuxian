class_name SaveUtils

const FORMAT_VERSION = 3

static func newer_slot(slot: int) -> bool:
	var path = _slot_path(slot)
	for file in [path,path+".bak"]:
		if not FileAccess.file_exists(file): continue
		var doc = JSON.new()
		if doc.parse(FileAccess.get_file_as_string(file))==OK and doc.data is Dictionary:
			var version = doc.data.get("format_version",0)
			if typeof(version) not in [TYPE_INT,TYPE_FLOAT] or version>FORMAT_VERSION: return true
			if doc.data.has("realm"): return false
	return false

## 【存档工具】负责把数据写进磁盘、从磁盘读回来。
##
## 存档放在 Godot 为本游戏单独划分的目录里（user://），
## Windows 下的实际位置：%APPDATA%\Godot\app_userdata\长生问道\saves\
##
## 用法：
##   SaveUtils.save_game(1, data_dict)    # 写入 1 号存档
##   var data = SaveUtils.load_game(1)    # 读取 1 号存档
##   SaveUtils.has_save(1)                # 1 号存档是否存在


## 根据存档编号生成完整路径。例：slot=1 → "user://saves/save_1.json"
static func _slot_path(slot: int) -> String:
	return GameConst.SAVE_DIR + GameConst.SAVE_FILE_FORMAT % slot


# 后期每层修为可达千万亿，JSON 十进制回读偶尔有末位误差。保留原数值字段供旧版读取。
const PROGRESS_FIELDS = ["cultivation","storm_charge","storm_bank"]

static func _encode_progress(data: Dictionary) -> Dictionary:
	if not data.has_all(PROGRESS_FIELDS): return data
	var exact := PackedByteArray()
	exact.resize(8 * PROGRESS_FIELDS.size())
	for i in PROGRESS_FIELDS.size():
		var value = data[PROGRESS_FIELDS[i]]
		if typeof(value) not in [TYPE_INT, TYPE_FLOAT]: return data
		exact.encode_double(8 * i, value)
	var snapshot := data.duplicate()
	snapshot["progress_fp64"] = exact.hex_encode()
	return snapshot

static func _read_progress(data: Dictionary) -> void:
	var encoded = data.get("progress_fp64", "")
	data.erase("progress_fp64")
	if not encoded is String or encoded.length() != 16 * PROGRESS_FIELDS.size(): return
	if not encoded.is_valid_hex_number(false): return
	var exact: PackedByteArray = encoded.hex_decode()
	if exact.size() != 8 * PROGRESS_FIELDS.size(): return
	for i in PROGRESS_FIELDS.size():
		var k = PROGRESS_FIELDS[i]
		var value := exact.decode_double(8 * i)
		var saved = data.get(k)
		if typeof(saved) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(value) or value < 0.: continue
		# 旧存档或用户改过的字段始终以可读的 JSON 值为准。
		if absf(value-saved) <= absf(value)*1e-14: data[k]=value

## 保存游戏。参数：存档编号，要保存的数据字典。成功返回 true
static func save_game(slot: int, data: Dictionary) -> bool:
	if slot<=0: return false
	# 确保存档文件夹存在（不存在就创建）
	DirAccess.make_dir_recursive_absolute(GameConst.SAVE_DIR)

	var path = _slot_path(slot)
	if newer_slot(slot): return false
	var temp = path+".writing"
	var file = FileAccess.open(temp,FileAccess.WRITE)
	if file==null: return false
	file.store_string(JSON.stringify(_encode_progress(data),"",true,true))
	file.flush()
	var ok = file.get_error()==OK
	file.close()
	if not ok: return false
	# 先在同目录保留上一次可读快照。坏档恢复时不要用坏文件覆盖备份。
	if not _read_valid(path).is_empty():
		if DirAccess.copy_absolute(path,path+".bak.new")!=OK: return false
		if DirAccess.rename_absolute(path+".bak.new",path+".bak")!=OK: return false
	if DirAccess.rename_absolute(temp,path)!=OK:
		push_error("存档写入失败 "+path)
		return false
	return true


# Preserve the last readable pre-world save separately from rotating .bak.
static func backup_world(slot: int) -> bool:
	var path=_slot_path(slot)
	var backup=path+".before_world"
	if FileAccess.file_exists(backup): return true
	return DirAccess.copy_absolute(path+".bak" if needs_recovery(slot) else path,backup)==OK

static func backup_storm(slot: int) -> bool:
	var path=_slot_path(slot)
	var backup=path+".before_storm"
	if FileAccess.file_exists(backup): return true
	return DirAccess.copy_absolute(path+".bak" if needs_recovery(slot) else path,backup)==OK

static func backup_lineage(slot: int) -> bool:
	var path=_slot_path(slot)
	var original=path+".bak" if needs_recovery(slot) else path
	var backup=path+".before_lineage"
	if FileAccess.file_exists(backup): return true
	return DirAccess.copy_absolute(original,backup)==OK

static func backup_legacy(slot: int) -> bool:
	var path = _slot_path(slot)
	var backup = path+".before_journey"
	if FileAccess.file_exists(backup): return true
	return DirAccess.copy_absolute(path+".bak" if needs_recovery(slot) else path,backup)==OK


## 读取存档。参数：存档编号。读不到返回空字典
static func _read_valid(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var file = FileAccess.open(path,FileAccess.READ)
	if not file: return {}
	var parser = JSON.new()
	if parser.parse(file.get_as_text())!=OK: return {}
	var parsed = parser.data
	if not parsed is Dictionary or not parsed.has("realm"): return {}
	_read_progress(parsed)
	if typeof(parsed.realm) not in [TYPE_INT,TYPE_FLOAT] or parsed.realm<1 or parsed.realm>9: return {}
	for key in ["storm_charge","storm_bank"]:
		var amount=parsed.get(key,0)
		if typeof(amount) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(amount) or amount<0: return {}
	for key in ["owned_caves","owned_items","equipped_items"]:
		if not parsed.get(key,[]) is Array: return {}
	if not (parsed.get("gears",[]) is Array and parsed.get("journey",{}) is Dictionary): return {}
	for key in ["chests","equipped_gear","upgrades","item_counts","chest_pity"]:
		if not parsed.get(key,{}) is Dictionary: return {}
	var r = parsed.get("journey",{})
	for key in ["maps","boxes","builds","build_imprints"]:
		if not r.get(key,{}) is Dictionary: return {}
	for key in ["active","trial","day","last_map","root","imprint"]:
		if not r.get(key,"") is String: return {}
	if typeof(r.get("still_seconds",0)) not in [TYPE_INT,TYPE_FLOAT] or r.get("still_seconds",0)<0: return {}
	for key in ["active","trial","last_map"]:
		var id = r.get(key,"")
		if id!="" and (not r.get("maps",{}).has(id) or not DataDB.has_entry("secret_realms",id)): return {}
	if r.has("last_trial"):
		if not r.last_trial is Dictionary or not r.last_trial.has_all(["map","rounds","record","won"]): return {}
		if not DataDB.has_entry("secret_realms",r.last_trial.map): return {}
	for mark in r.get("build_imprints",{}).values():
		if not mark is String: return {}
	for title in r.get("builds",{}):
		if not r.builds[title] is Dictionary: return {}
	for id in r.get("maps",{}):
		if not _valid_map(r.maps[id],r.get("active","")==id): return {}
	if r.get("trial","")!="" and not _valid_map(r.get("fight",{}),true): return {}
	return parsed

static func _valid_map(m,playing: bool) -> bool:
	if not m is Dictionary: return false
	for key in ["level","best","hp","life","wins","target","retry","turn","time","focus"]:
		if typeof(m.get(key)) not in [TYPE_INT,TYPE_FLOAT]: return false
	if not m.get("recent",{}) is Dictionary or m.level<1: return false
	if not playing and m.hp<=0: return true
	if not m.get("foe") is Dictionary: return false
	for key in ["max","atk","def"]:
		if typeof(m.foe.get(key)) not in [TYPE_INT,TYPE_FLOAT]: return false
	return m.foe.has("name") and m.foe.has("type")

static func needs_recovery(slot:int) -> bool:
	var path = _slot_path(slot)
	return _read_valid(path).is_empty() and not _read_valid(path+".bak").is_empty()

static func load_game(slot: int) -> Dictionary:
	if newer_slot(slot): return {}
	var path = _slot_path(slot)
	var current = _read_valid(path)
	if not current.is_empty(): return current
	return _read_valid(path+".bak")


## 某个存档位是否有存档
static func has_save(slot: int) -> bool:
	return FileAccess.file_exists(_slot_path(slot)) or FileAccess.file_exists(_slot_path(slot)+".bak")


## 删除某个存档
static func delete_save(slot: int) -> void:
	var path: String = _slot_path(slot)
	for suffix in ["",".bak"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)


## 找到第一个没有存档的编号，用于“自动存档到下一个空位”
static func first_empty_slot() -> int:
	for i in range(1, GameConst.MAX_SAVE_SLOTS + 1):
		if not has_save(i):
			return i
	return 1
