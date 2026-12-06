extends RefCounted
class_name ChartScanner

## 启动时扫描内置曲库与 user://charts，计算文件 hash 并建立谱面库。

const BUILTIN_INDEX := "res://resources/charts/index.json"

static var user_charts_dir := "user://CrossDX/Charts"


static func configure(charts_dir: String) -> void:
	user_charts_dir = charts_dir


static func scan_default() -> ChartLibrary:
	var library := ChartLibrary.new()
	var user_charts := user_charts_dir
	_scan_index(BUILTIN_INDEX, library, "builtin")
	_scan_index(user_charts.path_join("index.json"), library, "user")
	_scan_user_dir(user_charts, library)
	return library


static func _scan_index(path: String, library: ChartLibrary, source: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Array:
		return
	for entry in parsed:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		_add_entry(library, entry, source)


static func _add_entry(library: ChartLibrary, entry: Dictionary, source: String) -> void:
	var chart_path := str(entry.get("chart_path", entry.get("chart", "")))
	if chart_path == "" or library.has_path(chart_path):
		return
	if not FileAccess.file_exists(chart_path):
		return

	var chart_hash := FileAccess.get_sha256(chart_path)
	if chart_hash == "":
		return

	var parsed := SimaiParser.parse(FileAccess.get_file_as_string(chart_path))
	var difficulty := str(entry.get("difficulty", entry.get("level", "Unknown")))
	var audio_path := str(entry.get("audio_path", entry.get("audio", "")))
	if audio_path == "":
		audio_path = _find_audio(chart_path)
	var audio_hash := ""
	if audio_path != "" and FileAccess.file_exists(audio_path):
		audio_hash = FileAccess.get_sha256(audio_path)

	var title := str(entry.get("title", parsed.get("title", "Untitled")))
	var manifest := {
		"hash": ChartLibrary.make_variant_hash(chart_hash, difficulty),
		"chart_hash": chart_hash,
		"audio_hash": audio_hash,
		"music_key": ChartLibrary.normalize_title(title),
		"title": title,
		"artist": str(entry.get("artist", parsed.get("artist", "Unknown"))),
		"bpm": float(entry.get("bpm", parsed.get("bpm", 120.0))),
		"difficulty": difficulty,
		"level": entry.get("level", difficulty),
		"note_count": parsed.get("notes", []).size(),
		"charter": str(entry.get("charter", "")),
		"chart_path": chart_path,
		"audio_path": audio_path,
		"source": source,
	}
	library.add_manifest(manifest)


static func _scan_user_dir(user_dir: String, library: ChartLibrary) -> void:
	var dir := DirAccess.open(user_dir)
	if dir == null:
		return
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		var ext := file_name.get_extension().to_lower()
		if not dir.current_is_dir() and ext in ["smai", "txt"]:
			var path := user_dir.path_join(file_name)
			if not library.has_path(path):
				_add_entry(library, {"chart": path}, "user")
		file_name = dir.get_next()
	dir.list_dir_end()


static func _find_audio(chart_path: String) -> String:
	var base := chart_path.get_basename()
	for ext in [".ogg", ".wav", ".mp3"]:
		if FileAccess.file_exists(base + ext):
			return base + ext
	return ""
