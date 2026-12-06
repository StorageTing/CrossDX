extends RefCounted
class_name RoomState

## 4 人房间的纯数据状态。选曲策略只读写这里，不依赖场景树。

enum Mode {
	HOST_PICK,
	NATIONAL_BATTLE,
	PARTY_RANDOM,
}

enum Phase {
	LOBBY,
	PICKING,
	REVEAL,
	DIFFICULTY,
	LOADING,
	PLAYING,
	RESULT,
}

const MAX_PLAYERS := 4
const MODE_LABELS := {
	Mode.HOST_PICK: "房主选曲",
	Mode.NATIONAL_BATTLE: "全国对战",
	Mode.PARTY_RANDOM: "世界计划多人",
}

var mode: int = Mode.HOST_PICK
var phase: int = Phase.LOBBY
var host_id: int = 1
var players: Dictionary = {}
var chart_pool: Array = []
var chart_catalog: Dictionary = {}
var song_set: Array = []
var current_song_index := 0
var providers: Dictionary = {}
var last_result: Dictionary = {}
var match_result: Dictionary = {}
var rng := RandomNumberGenerator.new()


func _init(p_mode: int = Mode.HOST_PICK, p_seed: int = 0) -> void:
	mode = p_mode
	if p_seed != 0:
		rng.seed = p_seed
	else:
		rng.randomize()


func add_player(id: int, name: String) -> bool:
	if players.size() >= MAX_PLAYERS:
		return false
	if players.has(id):
		return false
	players[id] = {
		"id": id,
		"name": name,
		"ready": false,
		"pick_chart_id": "",
		"pick_random": false,
		"score": 0,
		"achievement": 0.0,
		"total_achievement": 0.0,
		"total_points": 0,
	}
	return true


func remove_player(id: int) -> void:
	players.erase(id)
	for hash in providers.keys():
		providers[hash].erase(id)
		if providers[hash].is_empty():
			providers.erase(hash)
	if host_id == id and not players.is_empty():
		host_id = player_ids()[0]


func player_count() -> int:
	return players.size()


func player_ids() -> Array:
	var ids := players.keys()
	ids.sort()
	return ids


func set_chart_catalog(catalog: Dictionary, pool: Array) -> void:
	chart_catalog = catalog
	chart_pool = pool


func has_chart(chart_id: String) -> bool:
	return chart_catalog.has(chart_id)


func announce_library(id: int, hashes: Array) -> void:
	if not players.has(id):
		return
	for hash in hashes:
		var key := str(hash)
		if key == "":
			continue
		if not providers.has(key):
			providers[key] = []
		if not providers[key].has(id):
			providers[key].append(id)


func find_provider(hash: String, prefer_id: int = -1) -> int:
	var list: Array = providers.get(hash, [])
	if list.is_empty():
		return -1
	if prefer_id >= 0 and list.has(prefer_id):
		return prefer_id
	if list.has(host_id):
		return host_id
	return int(list[0])


func set_ready(id: int, ready: bool) -> void:
	if players.has(id):
		players[id]["ready"] = ready


func set_pick(id: int, chart_id: String) -> bool:
	if not players.has(id) or not has_chart(chart_id):
		return false
	players[id]["pick_chart_id"] = chart_id
	players[id]["pick_random"] = false
	return true


func set_random_pick(id: int) -> bool:
	if not players.has(id):
		return false
	players[id]["pick_chart_id"] = ""
	players[id]["pick_random"] = true
	return true


func clear_picks() -> void:
	for id in players.keys():
		players[id]["pick_chart_id"] = ""
		players[id]["pick_random"] = false
		players[id]["ready"] = false


func all_ready() -> bool:
	if players.is_empty():
		return false
	for id in players.keys():
		if not bool(players[id]["ready"]):
			return false
	return true


func all_picked() -> bool:
	if players.is_empty():
		return false
	for id in players.keys():
		if str(players[id]["pick_chart_id"]) == "" and not bool(players[id]["pick_random"]):
			return false
	return true


func reset_for_song() -> void:
	current_song_index = 0
	last_result = {}
	match_result = {}
	for id in players.keys():
		players[id]["score"] = 0
		players[id]["achievement"] = 0.0
		players[id]["total_achievement"] = 0.0
		players[id]["total_points"] = 0


func apply_song_result(scores: Dictionary, achievements: Dictionary = {}) -> void:
	last_result = {
		"scores": scores.duplicate(true),
		"achievements": achievements.duplicate(true),
		"ranking": [],
		"points": {},
	}
	var ranking := []
	for id in scores.keys():
		ranking.append({
			"id": id,
			"score": int(scores[id]),
			"achievement": float(achievements.get(id, 0.0)),
		})
	ranking.sort_custom(func(a, b):
		if is_equal_approx(float(a["achievement"]), float(b["achievement"])):
			return a["id"] < b["id"]
		return a["achievement"] > b["achievement"]
	)

	var count := ranking.size()
	for index in range(count):
		var id: int = ranking[index]["id"]
		var points := count - index
		last_result["points"][id] = points
		if players.has(id):
			var achievement := float(ranking[index]["achievement"])
			players[id]["score"] = int(ranking[index]["score"])
			players[id]["achievement"] = achievement
			players[id]["total_achievement"] = float(players[id]["total_achievement"]) + achievement
			players[id]["total_points"] = int(players[id]["total_points"]) + points
		ranking[index]["points"] = points
	last_result["ranking"] = ranking
	match_result = last_result.duplicate(true)


func final_ranking() -> Array:
	var ranking := []
	for id in players.keys():
		ranking.append({
			"id": id,
			"name": players[id]["name"],
			"total_achievement": float(players[id]["total_achievement"]),
			"total_points": int(players[id]["total_points"]),
		})
	ranking.sort_custom(func(a, b):
		if is_equal_approx(float(a["total_achievement"]), float(b["total_achievement"])):
			return a["id"] < b["id"]
		return a["total_achievement"] > b["total_achievement"]
	)
	return ranking


func team_score() -> int:
	var total := 0
	for id in players.keys():
		total += int(players[id]["score"])
	return total


func mvp_id() -> int:
	var best_id := -1
	var best_score := -1
	for id in players.keys():
		var score := int(players[id]["score"])
		if score > best_score or (score == best_score and id < best_id):
			best_score = score
			best_id = id
	return best_id
