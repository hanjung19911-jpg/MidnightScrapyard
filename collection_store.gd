extends RefCounted

# The collection only grows. Merge both verified copies before writing either one.
const FLEET = preload("res://fleet.gd").CARS
const COPIES = ["collection.json", "collection.backup.json"]
var folder := "user://"
var items := {}
var status := ""
var dirty := false
var _ids := {}

func _read(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	if not f or f.get_length() > 65536:
		return null
	var parsed := JSON.new()
	if parsed.parse(f.get_as_text()) != OK:
		return null
	var doc = parsed.data
	if not doc is Dictionary or doc.get("version") != 1 or not doc.get("ids") is Array:
		return null
	var ids: Array = doc.ids
	if doc.get("checksum") != JSON.stringify(ids).sha256_text():
		return null
	for id in ids:
		if not id is String or id.is_empty():
			return null
	return ids

func _replace(path: String, ids: Array) -> bool:
	var temp := path + ".tmp"
	var f := FileAccess.open(temp, FileAccess.WRITE)
	if not f:
		return false
	f.store_string(JSON.stringify({"version":1,"ids":ids,"checksum":JSON.stringify(ids).sha256_text()}))
	f.flush()
	f.close()
	if _read(temp) != ids:
		return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(path)) == OK

func sync() -> bool:
	var existing := 0
	var valid := 0
	var paths := []
	for file in COPIES:
		var path := folder.path_join(file)
		if not FileAccess.file_exists(path):
			continue
		existing += 1
		var ids = _read(path)
		if ids == null:
			continue
		valid += 1
		paths.append(path)
		for id in ids:
			_ids[id] = true
	for i in FLEET.size():
		if _ids.has(FLEET[i][9]):
			items[i] = FLEET[i][7]
	if existing > 0 and valid == 0:
		status = "수집 파일을 읽을 수 없어 원본 보존 중 · F6 재시도"
		return false
	if _ids.is_empty() and existing == 0:
		return true
	if not dirty and valid == 2 and _read(paths[0]) == _read(paths[1]):
		status = ""
		return true
	var keys := _ids.keys()
	keys.sort()
	var saved := 0
	for file in COPIES:
		var path := folder.path_join(file)
		if _read(path) == keys or _replace(path, keys):
			saved += 1
	if saved > 0:
		dirty = false
	status = ["수집 저장 실패 · 종료 전 F6 재시도","한 사본만 저장됨 · F6 재시도",""][saved]
	return saved > 0

func record(index: int):
	var row = FLEET[index]
	if not _ids.has(row[9]):
		_ids[row[9]] = true
		items[index] = row[7]
		dirty = true
	if dirty or not status.is_empty():
		sync()
