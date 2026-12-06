extends Control

## 多人游戏房间 UI，按纸稿 03：模式、4 人列表、主机发现与谱面交换。

var room: RoomState
var mode_option: OptionButton
var player_container: VBoxContainer
var host_container: VBoxContainer
var status_label: Label


func _ready() -> void:
	room = RoomState.new(RoomState.Mode.HOST_PICK)
	room.add_player(1, "Player")
	var hashes := []
	for manifest in GameState.get_song_entries():
		hashes.append(str(manifest.get("hash", "")))
	room.announce_library(1, hashes)
	LanService.set_room_info({
		"state": NetProtocol.STATE_LOBBY,
		"mode": room.mode,
		"players": room.player_count(),
		"chart_count": hashes.size(),
	})
	if not LanService.room_found.is_connected(_on_room_found):
		LanService.room_found.connect(_on_room_found)
	_build_ui()
	_refresh_players()


func _exit_tree() -> void:
	if LanService.room_found.is_connected(_on_room_found):
		LanService.room_found.disconnect(_on_room_found)
	LanService.set_room_info({"state": NetProtocol.STATE_IDLE, "players": 0})


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.045, 0.05, 0.085)
	add_child(bg)
	_set_anchors(bg, 0.0, 0.0, 1.0, 1.0)

	var header := Label.new()
	header.text = "Player Rating  多人游戏"
	header.add_theme_font_size_override("font_size", 26)
	add_child(header)
	_set_anchors(header, 0.05, 0.03, 0.7, 0.10)

	var count := Label.new()
	count.text = "1/4"
	count.add_theme_font_size_override("font_size", 20)
	add_child(count)
	_set_anchors(count, 0.82, 0.03, 0.95, 0.10)

	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 12)
	add_child(mode_row)
	_set_anchors(mode_row, 0.05, 0.12, 0.95, 0.19)
	mode_row.add_child(_label("模式", 20))
	mode_option = OptionButton.new()
	mode_option.custom_minimum_size = Vector2(240, 40)
	mode_row.add_child(mode_option)
	for mode in [RoomState.Mode.HOST_PICK, RoomState.Mode.NATIONAL_BATTLE, RoomState.Mode.PARTY_RANDOM]:
		mode_option.add_item(str(RoomState.MODE_LABELS[mode]), mode)
	mode_option.selected = 0
	mode_option.item_selected.connect(_on_mode_selected)

	player_container = VBoxContainer.new()
	player_container.add_theme_constant_override("separation", 6)
	add_child(player_container)
	_set_anchors(player_container, 0.05, 0.21, 0.62, 0.72)

	var host_panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.10, 0.16, 0.96)
	host_panel.add_theme_stylebox_override("panel", style)
	add_child(host_panel)
	_set_anchors(host_panel, 0.65, 0.21, 0.95, 0.72)
	host_container = VBoxContainer.new()
	host_panel.add_child(host_container)
	host_container.add_child(_label("局域网主机", 20))

	status_label = _label("等待加入…", 14)
	add_child(status_label)
	_set_anchors(status_label, 0.05, 0.74, 0.95, 0.82)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	add_child(bottom)
	_set_anchors(bottom, 0.05, 0.84, 0.95, 0.95)

	var exchange := Button.new()
	exchange.text = "谱面交换"
	exchange.custom_minimum_size = Vector2(150, 48)
	bottom.add_child(exchange)
	exchange.pressed.connect(_on_exchange_pressed)

	var search := Button.new()
	search.text = "搜索局域网主机"
	search.custom_minimum_size = Vector2(200, 48)
	bottom.add_child(search)
	search.pressed.connect(_on_search_pressed)

	var back := Button.new()
	back.text = "返回曲库"
	back.custom_minimum_size = Vector2(150, 48)
	bottom.add_child(back)
	back.pressed.connect(_on_back_pressed)


func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	return label


func _refresh_players() -> void:
	for child in player_container.get_children():
		child.queue_free()
	for index in range(1, RoomState.MAX_PLAYERS + 1):
		if room.players.has(index):
			var player: Dictionary = room.players[index]
			var role := "房主" if index == room.host_id else "玩家"
			player_container.add_child(_label("%d  %s | Rating ---- | %s" % [index, str(player["name"]), role], 18))
		else:
			player_container.add_child(_label("%d  空" % index, 18))


func _on_mode_selected(index: int) -> void:
	var mode := mode_option.get_item_id(index)
	room.mode = mode
	LanService.set_room_info({"mode": mode})
	status_label.text = "模式已切换：%s" % str(RoomState.MODE_LABELS[mode])


func _on_room_found(info: Dictionary) -> void:
	var name := str(info.get("room_name", "CrossDX LAN"))
	var host := str(info.get("host_name", "Player"))
	var row := _label("%s  ·  %s  ·  %s/4" % [name, host, str(info.get("players", 0))], 15)
	host_container.add_child(row)


func _on_exchange_pressed() -> void:
	status_label.text = "谱面交换：已上报 %d 张谱面 hash" % GameState.get_song_entries().size()


func _on_search_pressed() -> void:
	status_label.text = "正在监听 UDP %d 广播…" % NetProtocol.DISCOVERY_PORT


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/SongSelect.tscn")


func _set_anchors(node: Control, l: float, t: float, r: float, b: float) -> void:
	node.anchor_left = l
	node.anchor_top = t
	node.anchor_right = r
	node.anchor_bottom = b
	node.offset_left = 0.0
	node.offset_top = 0.0
	node.offset_right = 0.0
	node.offset_bottom = 0.0
