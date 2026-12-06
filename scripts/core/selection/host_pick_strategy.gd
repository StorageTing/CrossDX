extends SelectionStrategy
class_name HostPickStrategy

## 房主选曲：只有房主能选，所有人打同一首。


func can_select(room: RoomState, player_id: int) -> bool:
	return player_id == room.host_id


func can_start(room: RoomState) -> bool:
	if not room.players.has(room.host_id):
		return false
	var host: Dictionary = room.players[room.host_id]
	if bool(host["pick_random"]):
		return not room.chart_pool.is_empty()
	var pick := str(host["pick_chart_id"])
	return pick != "" and room.has_chart(pick)


func resolve_song_set(room: RoomState) -> Array:
	if not room.players.has(room.host_id):
		return []
	var host: Dictionary = room.players[room.host_id]
	var pick := str(host["pick_chart_id"])
	if pick == "" and bool(host["pick_random"]):
		pick = _pick_random_chart(room)
	if pick != "" and room.has_chart(pick):
		return [pick]
	return []
