extends SelectionStrategy
class_name PartyRandomStrategy

## 世界计划多人：每人提交 1 首候选，从候选中随机抽 1 首。
## 所有人都选随机时，从完整曲池随机抽。


func can_start(room: RoomState) -> bool:
	return room.player_count() >= 1 and room.all_picked()


func resolve_song_set(room: RoomState) -> Array:
	var candidates := []
	for id in room.player_ids():
		var pick := str(room.players[id]["pick_chart_id"])
		if pick != "" and room.has_chart(pick):
			candidates.append(pick)

	if candidates.is_empty():
		var fallback := _pick_random_chart(room)
		return [fallback] if fallback != "" else []

	var index := room.rng.randi_range(0, candidates.size() - 1)
	return [candidates[index]]
