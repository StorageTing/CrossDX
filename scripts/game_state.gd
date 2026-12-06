extends Node

## 跨场景状态与本地存档。
## 字段命名参考 maimai 的 UserAll / UserMusicDetail / UserPlaylog / UserOption，
## 但先只做本地版本，后续可直接映射到服务端 API。

var settings: Dictionary = {
	"note_speed": 1.0,
	"judge_offset_ms": 0.0,
	"music_volume": 0.8,
}

var progress: Dictionary = {
	"records": {},
}

var selected_song: Dictionary = {}
var last_result: Dictionary = {}
var chart_library: ChartLibrary
var song_entries: Array = []


func settings_path() -> String:
	return StorageService.files_dir().path_join("crossdx_settings.json")


func progress_path() -> String:
	return StorageService.files_dir().path_join("crossdx_progress.json")


func _ready() -> void:
	StorageService.ensure_dirs()
	ChartScanner.configure(StorageService.charts_dir())
	if not StorageService.mode_changed.is_connected(_on_storage_mode_changed):
		StorageService.mode_changed.connect(_on_storage_mode_changed)
	settings = _load_json(settings_path(), settings)
	progress = _load_json(progress_path(), progress)
	if not progress.has("records"):
		progress["records"] = {}
	refresh_chart_library()


func _on_storage_mode_changed(_use_external: bool) -> void:
	ChartScanner.configure(StorageService.charts_dir())
	settings = _load_json(settings_path(), settings)
	progress = _load_json(progress_path(), progress)
	if not progress.has("records"):
		progress["records"] = {}
	refresh_chart_library()


func _load_json(path: String, fallback: Variant) -> Variant:
	if not FileAccess.file_exists(path):
		return fallback
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return fallback
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if parsed == null or typeof(parsed) != TYPE_DICTIONARY:
		return fallback
	return parsed


func _save_json(path: String, data: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("无法写入 %s" % path)
		return
	file.store_string(JSON.stringify(data, "  "))
	file.close()


func refresh_chart_library() -> void:
	chart_library = ChartScanner.scan_default()
	song_entries = chart_library.get_song_entries()
	song_entries.sort_custom(func(a, b):
		var title_a := str(a.get("title", ""))
		var title_b := str(b.get("title", ""))
		if title_a == title_b:
			return str(a.get("difficulty", "")) < str(b.get("difficulty", ""))
		return title_a < title_b
	)


func get_song_entries() -> Array:
	return song_entries


func get_setting(key: String, fallback: Variant) -> Variant:
	return settings.get(key, fallback)


func set_setting(key: String, value: Variant) -> void:
	settings[key] = value
	_save_json(settings_path(), settings)


func save_settings() -> void:
	_save_json(settings_path(), settings)


func get_record(song_id: String) -> Dictionary:
	var records: Dictionary = progress.get("records", {})
	return records.get(song_id, {})


func submit_result(record_key: String, result: Dictionary) -> void:
	last_result = result.duplicate(true)
	var records: Dictionary = progress.get("records", {})
	var old: Dictionary = records.get(record_key, {})
	if int(result.get("score", 0)) >= int(old.get("score", 0)):
		records[record_key] = {
			"hash": record_key,
			"score": int(result.get("score", 0)),
			"max_combo": int(result.get("max_combo", 0)),
			"accuracy": float(result.get("accuracy", 0.0)),
			"rank": str(result.get("rank", "-")),
			"rating": float(result.get("rating", 0.0)),
		}
	progress["records"] = records
	_save_json(progress_path(), progress)
