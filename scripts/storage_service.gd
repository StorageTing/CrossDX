extends Node

## 双模式文件存储：
## - 允许文件权限：/storage/emulated/0/Documents/CrossDX/{Files,Charts}
## - 否则：user://CrossDX/{Files,Charts}
## 结构保持一致，方便切换时迁移。

signal mode_changed(use_external: bool)
signal migration_requested()

const EXTERNAL_BASE := "/storage/emulated/0/Documents/CrossDX"
const EXTERNAL_FILES := EXTERNAL_BASE + "/Files"
const EXTERNAL_CHARTS := EXTERNAL_BASE + "/Charts"
const PRIVATE_BASE := "user://CrossDX"
const PRIVATE_FILES := PRIVATE_BASE + "/Files"
const PRIVATE_CHARTS := PRIVATE_BASE + "/Charts"
const MODE_PATH := "user://crossdx_storage_mode.json"

var use_external := false


func _ready() -> void:
	var desired := _load_mode()
	if desired and not has_file_permission():
		desired = false
	set_mode(desired, false)


func _load_mode() -> bool:
	var file := FileAccess.open(MODE_PATH, FileAccess.READ)
	if file == null:
		return false
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK:
		file.close()
		return false
	file.close()
	return bool(json.data.get("use_external", false))


func _save_mode() -> void:
	var file := FileAccess.open(MODE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("无法写入存储模式配置")
		return
	file.store_string(JSON.stringify({"use_external": use_external}))
	file.close()


func has_file_permission() -> bool:
	if not OS.has_feature("android"):
		return false
	var granted := OS.get_granted_permissions()
	return granted.has("android.permission.MANAGE_EXTERNAL_STORAGE") \
		or granted.has("android.permission.WRITE_EXTERNAL_STORAGE")


func request_file_permission() -> bool:
	if OS.has_feature("android"):
		OS.request_permissions()
	return has_file_permission()


func base_dir() -> String:
	return EXTERNAL_BASE if use_external else PRIVATE_BASE


func files_dir() -> String:
	return EXTERNAL_FILES if use_external else PRIVATE_FILES


func charts_dir() -> String:
	return EXTERNAL_CHARTS if use_external else PRIVATE_CHARTS


func ensure_dirs() -> void:
	_make_dir(base_dir())
	_make_dir(files_dir())
	_make_dir(charts_dir())


func _make_dir(path: String) -> void:
	var absolute := ProjectSettings.globalize_path(path)
	if DirAccess.dir_exists_absolute(absolute):
		return
	DirAccess.make_dir_recursive_absolute(absolute)


func set_mode(enabled: bool, persist: bool = true) -> void:
	if enabled and not has_file_permission():
		enabled = false
	var changed := use_external != enabled
	use_external = enabled
	ensure_dirs()
	if persist:
		_save_mode()
	if changed:
		mode_changed.emit(use_external)


func request_mode_change(enabled: bool) -> bool:
	if enabled and not has_file_permission():
		if not request_file_permission():
			return false
	if enabled and not use_external and has_private_data():
		migration_requested.emit()
		return false
	set_mode(enabled)
	return true


func has_private_data() -> bool:
	return _dir_has_files(PRIVATE_FILES) or _dir_has_files(PRIVATE_CHARTS)


func _dir_has_files(path: String) -> bool:
	var dir := DirAccess.open(path)
	if dir == null:
		return false
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if not dir.current_is_dir():
			dir.list_dir_end()
			return true
		name = dir.get_next()
	dir.list_dir_end()
	return false


func migrate_private_to_external() -> int:
	if not has_file_permission():
		return 0
	_make_dir(EXTERNAL_BASE)
	_make_dir(EXTERNAL_FILES)
	_make_dir(EXTERNAL_CHARTS)
	var count := 0
	count += _copy_dir(PRIVATE_FILES, EXTERNAL_FILES)
	count += _copy_dir(PRIVATE_CHARTS, EXTERNAL_CHARTS)
	set_mode(true)
	return count


func _copy_dir(from: String, to: String) -> int:
	var dir := DirAccess.open(from)
	if dir == null:
		return 0
	var count := 0
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		var src := from.path_join(name)
		var dst := to.path_join(name)
		if dir.current_is_dir():
			_make_dir(dst)
			count += _copy_dir(src, dst)
		else:
			var input := FileAccess.open(src, FileAccess.READ)
			var output := FileAccess.open(dst, FileAccess.WRITE)
			if input != null and output != null:
				output.store_buffer(input.get_buffer(input.get_length()))
				count += 1
			if input != null:
				input.close()
			if output != null:
				output.close()
		name = dir.get_next()
	dir.list_dir_end()
	return count
