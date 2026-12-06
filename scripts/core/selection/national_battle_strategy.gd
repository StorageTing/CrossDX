extends SelectionStrategy
class_name NationalBattleStrategy

## 全国对战：每人提交 1 首，按实际人数逐首进行。
## 4 人时正好 4 首；人数不足时不补足到 4 首。


func can_start(room: RoomState) -> bool:
	return room.player_count() >= 2 and room.all_picked()


func resolve_song_set(room: RoomState) -> Array:
	var songs := []
	for id in room.player_ids():
		var player: Dictionary = room.players[id]
		var pick := str(player["pick_chart_id"])
		if pick == "" or not room.has_chart(pick):
			pick = _pick_random_chart(room)
		if pick != "":
			songs.append(pick)
	return songs
