extends RefCounted
class_name SelectionStrategy

## 选曲策略接口。每个模式只实现自己的选曲规则，房间流程保持一致。


func can_select(room: RoomState, player_id: int) -> bool:
	return room.players.has(player_id)


func select_song(room: RoomState, player_id: int, chart_id: String) -> bool:
	if not can_select(room, player_id):
		return false
	return room.set_pick(player_id, chart_id)


func select_random(room: RoomState, player_id: int) -> bool:
	if not can_select(room, player_id):
		return false
	return room.set_random_pick(player_id)


func can_start(room: RoomState) -> bool:
	return room.all_picked()


func resolve_song_set(room: RoomState) -> Array:
	return []


func _pick_random_chart(room: RoomState) -> String:
	if room.chart_pool.is_empty():
		return ""
	return str(room.chart_pool[room.rng.randi_range(0, room.chart_pool.size() - 1)])
