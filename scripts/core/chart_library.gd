extends RefCounted
class_name ChartLibrary

## 谱面库：按“标题 + 难度”聚合变体，每个变体有自己的 hash。
## chart_hash 用于文件完整性校验；hash 是加入难度后的身份，用于成绩/Rating 键。

const DIFFICULTIES := ["EASY", "BASIC", "ADVANCED", "EXPERT", "MASTER", "Re:MASTER"]

var manifests: Dictionary = {}
var by_title: Dictionary = {}
var known_paths: Dictionary = {}


func add_manifest(manifest: Dictionary) -> bool:
	var hash := str(manifest.get("hash", ""))
	if hash == "" or manifests.has(hash):
		return false
	var chart_path := str(manifest.get("chart_path", ""))
	if chart_path != "" and known_paths.has(chart_path):
		return false

	var title := str(manifest.get("title", "Untitled"))
	var difficulty := str(manifest.get("difficulty", "Unknown"))
	var key := normalize_title(title)

	if not by_title.has(key):
		by_title[key] = {
			"title": title,
			"artist": str(manifest.get("artist", "Unknown")),
			"difficulties": {},
		}
	var entry: Dictionary = by_title[key]
	if not entry["difficulties"].has(difficulty):
		entry["difficulties"][difficulty] = []
	entry["difficulties"][difficulty].append(hash)

	manifests[hash] = manifest
	if chart_path != "":
		known_paths[chart_path] = hash
	return true


func get_manifest(hash: String) -> Dictionary:
	return manifests.get(hash, {})


func has_hash(hash: String) -> bool:
	return manifests.has(hash)


func has_path(path: String) -> bool:
	return known_paths.has(path)


func get_variants(title: String, difficulty: String) -> Array:
	var key := normalize_title(title)
	if not by_title.has(key):
		return []
	var difficulties: Dictionary = by_title[key]["difficulties"]
	return difficulties.get(difficulty, [])


func get_difficulties(title: String) -> Dictionary:
	var key := normalize_title(title)
	if not by_title.has(key):
		return {}
	return by_title[key]["difficulties"]


func get_song_entries() -> Array:
	return manifests.values()


func count() -> int:
	return manifests.size()


static func normalize_title(title: String) -> String:
	return title.strip_edges().to_lower().replace(" ", "")


static func make_variant_hash(chart_hash: String, difficulty: String) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update((chart_hash + "|" + difficulty.strip_edges().to_lower()).to_utf8_buffer())
	return context.finish().hex_encode()
