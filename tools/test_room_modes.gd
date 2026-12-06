extends SceneTree

const CATALOG := {
	"a": {"title": "A"},
	"b": {"title": "B"},
	"c": {"title": "C"},
	"d": {"title": "D"},
	"e": {"title": "E"},
}
const POOL := ["a", "b", "c", "d", "e"]

var failures := 0


func _init() -> void:
	_test_max_players()
	_test_host_pick()
	_test_national_battle()
	_test_national_battle_two_players()
	_test_party_random()
	_test_party_random_all_random()
	_test_provider_lookup()

	if failures == 0:
		print("ROOM_MODE_TESTS_OK")
		quit(0)
	else:
		push_error("ROOM_MODE_TESTS_FAILED=%d" % failures)
		quit(1)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)


func _new_room(mode: int, seed: int = 42) -> RoomState:
	var room := RoomState.new(mode, seed)
	room.set_chart_catalog(CATALOG, POOL)
	for i in range(1, 5):
		room.add_player(i, "P%d" % i)
	return room


func _test_max_players() -> void:
	var room := _new_room(RoomState.Mode.HOST_PICK)
	_check(room.player_count() == 4, "最多 4 人")
	_check(not room.add_player(5, "P5"), "第 5 人被拒绝")
	room.remove_player(2)
	_check(room.add_player(5, "P5"), "空位可以再加入")


func _test_host_pick() -> void:
	var room := _new_room(RoomState.Mode.HOST_PICK)
	var strategy := SelectionFactory.create(room.mode)
	_check(not strategy.select_song(room, 2, "b"), "非房主不能选曲")
	_check(strategy.select_song(room, 1, "a"), "房主可以选曲")
	_check(strategy.can_start(room), "房主选曲后可以开始")
	_check(strategy.resolve_song_set(room) == ["a"], "房主选曲只生成 1 首")

	var random_room := _new_room(RoomState.Mode.HOST_PICK)
	var random_strategy := SelectionFactory.create(random_room.mode)
	_check(random_strategy.select_random(random_room, 1), "房主可以选择随机")
	_check(random_strategy.can_start(random_room), "房主随机后可以开始")
	var random_songs := random_strategy.resolve_song_set(random_room)
	_check(random_songs.size() == 1 and random_songs[0] in POOL, "房主随机从曲池抽取")


func _test_national_battle() -> void:
	var room := _new_room(RoomState.Mode.NATIONAL_BATTLE)
	var strategy := SelectionFactory.create(room.mode)
	strategy.select_song(room, 1, "a")
	strategy.select_song(room, 2, "b")
	strategy.select_song(room, 3, "c")
	strategy.select_song(room, 4, "d")
	_check(strategy.can_start(room), "4 人都选曲后可以开始")
	var songs := strategy.resolve_song_set(room)
	_check(songs == ["a", "b", "c", "d"], "4 人生成 4 首且顺序稳定")

	room.apply_song_result(
		{1: 1000, 2: 900, 3: 800, 4: 700},
		{1: 99.8765, 2: 97.6716, 3: 95.0000, 4: 88.0000}
	)
	_check(is_equal_approx(float(room.players[1]["achievement"]), 99.8765), "记录单曲 Achievement%")
	_check(is_equal_approx(float(room.players[1]["total_achievement"]), 99.8765), "累计 Achievement%")
	_check(room.final_ranking()[0]["id"] == 1, "按 Achievement% 排名第 1 是 P1")
	_check(room.final_ranking()[0]["total_achievement"] >= 99.0, "总榜显示累计 Achievement%")


func _test_national_battle_two_players() -> void:
	var room := RoomState.new(RoomState.Mode.NATIONAL_BATTLE, 42)
	room.set_chart_catalog(CATALOG, POOL)
	room.add_player(1, "P1")
	room.add_player(2, "P2")
	var strategy := SelectionFactory.create(room.mode)
	strategy.select_song(room, 1, "a")
	strategy.select_song(room, 2, "b")
	_check(strategy.resolve_song_set(room).size() == 2, "2 人只打 2 首，不补足到 4 首")


func _test_party_random() -> void:
	var room := _new_room(RoomState.Mode.PARTY_RANDOM)
	var strategy := SelectionFactory.create(room.mode)
	strategy.select_song(room, 1, "a")
	strategy.select_song(room, 2, "b")
	strategy.select_song(room, 3, "c")
	strategy.select_song(room, 4, "d")
	var songs := strategy.resolve_song_set(room)
	_check(songs.size() == 1, "世界计划模式只抽 1 首")
	_check(songs[0] in ["a", "b", "c", "d"], "抽选结果来自玩家候选")


func _test_party_random_all_random() -> void:
	var room := _new_room(RoomState.Mode.PARTY_RANDOM)
	var strategy := SelectionFactory.create(room.mode)
	for id in room.player_ids():
		strategy.select_random(room, id)
	var songs := strategy.resolve_song_set(room)
	_check(songs.size() == 1, "全员随机也只抽 1 首")
	_check(songs[0] in POOL, "全员随机从完整曲池抽取")


func _test_provider_lookup() -> void:
	var room := _new_room(RoomState.Mode.HOST_PICK)
	room.announce_library(2, ["h1"])
	room.announce_library(3, ["h1", "h2"])
	_check(room.find_provider("h1") == 2, "缺少谱面时找到第一个持有者")
	_check(room.find_provider("h2") == 3, "按 hash 找到对应持有者")
	room.remove_player(3)
	_check(room.find_provider("h2") == -1, "持有者离开后 provider 被清理")
	_check(room.find_provider("h1") == 2, "其他持有者仍然可用")
