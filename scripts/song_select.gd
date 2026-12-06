extends Control

## 选曲页：曲绘占位 + 曲目列表 + 详情/难度面板，按纸稿 02 布局。

var songs: Array = []
var selected_song: Dictionary = {}
var list_container: VBoxContainer
var settings_panel: PanelContainer
var value_labels: Dictionary = {}

var detail_title: Label
var detail_artist: Label
var detail_bpm: Label
var detail_hash: Label
var difficulty_container: VBoxContainer
var start_button: Button
var storage_status: Label
var storage_toggle: CheckButton
var migration_dialog: ConfirmationDialog


func _ready() -> void:
	_build_ui()
	_load_songs()
	_refresh_list()
	if not songs.is_empty():
		_on_song_selected(songs[0])
	if not StorageService.migration_requested.is_connected(_on_migration_requested):
		StorageService.migration_requested.connect(_on_migration_requested)
	if not StorageService.mode_changed.is_connected(_on_storage_mode_changed):
		StorageService.mode_changed.connect(_on_storage_mode_changed)
	_update_storage_status()


func _exit_tree() -> void:
	if StorageService.migration_requested.is_connected(_on_migration_requested):
		StorageService.migration_requested.disconnect(_on_migration_requested)
	if StorageService.mode_changed.is_connected(_on_storage_mode_changed):
		StorageService.mode_changed.disconnect(_on_storage_mode_changed)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.045, 0.05, 0.085)
	add_child(bg)
	_set_anchors(bg, 0.0, 0.0, 1.0, 1.0)

	var header := Label.new()
	header.text = "CrossDX"
	header.add_theme_font_size_override("font_size", 32)
	add_child(header)
	_set_anchors(header, 0.05, 0.02, 0.45, 0.08)

	var cover := PanelContainer.new()
	var cover_style := StyleBoxFlat.new()
	cover_style.bg_color = Color(0.10, 0.12, 0.20)
	cover.add_theme_stylebox_override("panel", cover_style)
	var cover_label := Label.new()
	cover_label.text = "曲绘占位 / COVER"
	cover_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cover_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cover_label.add_theme_font_size_override("font_size", 28)
	cover.add_child(cover_label)
	add_child(cover)
	_set_anchors(cover, 0.05, 0.09, 0.95, 0.40)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_set_anchors(scroll, 0.05, 0.42, 0.55, 0.84)

	list_container = VBoxContainer.new()
	list_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_container.add_theme_constant_override("separation", 8)
	scroll.add_child(list_container)

	var detail := _build_detail_panel()
	add_child(detail)
	_set_anchors(detail, 0.58, 0.42, 0.95, 0.84)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	add_child(bottom)
	_set_anchors(bottom, 0.05, 0.87, 0.95, 0.97)

	var settings_button := Button.new()
	settings_button.text = "设置"
	settings_button.custom_minimum_size = Vector2(130, 48)
	bottom.add_child(settings_button)
	settings_button.pressed.connect(_on_settings_pressed)

	var multiplayer_button := Button.new()
	multiplayer_button.text = "多人游戏"
	multiplayer_button.custom_minimum_size = Vector2(150, 48)
	bottom.add_child(multiplayer_button)
	multiplayer_button.pressed.connect(_on_multiplayer_pressed)

	var quit_button := Button.new()
	quit_button.text = "退出"
	quit_button.custom_minimum_size = Vector2(120, 48)
	bottom.add_child(quit_button)
	quit_button.pressed.connect(get_tree().quit)

	settings_panel = _build_settings_panel()
	settings_panel.visible = false
	add_child(settings_panel)
	_set_anchors(settings_panel, 0.12, 0.12, 0.88, 0.88)

	migration_dialog = ConfirmationDialog.new()
	migration_dialog.title = "迁移数据"
	migration_dialog.dialog_text = "检测到私有目录已有数据，是否迁移到外部目录以便管理？"
	migration_dialog.confirmed.connect(_on_migration_confirmed)
	migration_dialog.canceled.connect(_on_migration_canceled)
	add_child(migration_dialog)


func _build_detail_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.10, 0.16, 0.96)
	panel.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	detail_title = _make_label("未选择谱面", 24)
	detail_artist = _make_label("", 16)
	detail_bpm = _make_label("", 14)
	detail_hash = _make_label("", 12)
	vbox.add_child(detail_title)
	vbox.add_child(detail_artist)
	vbox.add_child(detail_bpm)
	vbox.add_child(detail_hash)
	vbox.add_child(_make_label("难度", 16))

	difficulty_container = VBoxContainer.new()
	difficulty_container.add_theme_constant_override("separation", 3)
	vbox.add_child(difficulty_container)

	start_button = Button.new()
	start_button.text = "开始"
	start_button.custom_minimum_size = Vector2(120, 44)
	start_button.pressed.connect(_on_start_pressed)
	vbox.add_child(start_button)
	return panel


func _make_label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	return label


func _build_settings_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.1, 0.16, 0.98)
	style.corner_radius_top_left = 16
	style.corner_radius_top_right = 16
	style.corner_radius_bottom_left = 16
	style.corner_radius_bottom_right = 16
	panel.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 18)
	panel.add_child(vbox)

	vbox.add_child(_make_label("设置", 28))
	_add_slider(vbox, "note_speed", "音符速度", 0.5, 2.0, 0.05, float(GameState.get_setting("note_speed", 1.0)))
	_add_slider(vbox, "judge_offset_ms", "判定偏移", -100.0, 100.0, 1.0, float(GameState.get_setting("judge_offset_ms", 0.0)))
	_add_slider(vbox, "music_volume", "音乐音量", 0.0, 1.0, 0.05, float(GameState.get_setting("music_volume", 0.8)))

	vbox.add_child(_make_label("文件存储", 18))
	storage_status = _make_label("", 13)
	vbox.add_child(storage_status)
	storage_toggle = CheckButton.new()
	storage_toggle.text = "使用外部文档目录"
	storage_toggle.toggled.connect(_on_storage_toggled)
	vbox.add_child(storage_toggle)
	var permission_button := Button.new()
	permission_button.text = "请求文件权限"
	permission_button.custom_minimum_size = Vector2(180, 40)
	permission_button.pressed.connect(_on_request_permission)
	vbox.add_child(permission_button)

	var close := Button.new()
	close.text = "关闭"
	close.custom_minimum_size = Vector2(160, 48)
	vbox.add_child(close)
	close.pressed.connect(_on_settings_pressed)
	return panel


func _add_slider(parent: VBoxContainer, key: String, name: String, min_v: float, max_v: float, step: float, value: float) -> void:
	var wrapper := VBoxContainer.new()
	parent.add_child(wrapper)
	var label := _make_label("%s  %s" % [name, _format_setting(key, value)], 14)
	wrapper.add_child(label)
	value_labels[key] = label

	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step
	slider.value = value
	slider.custom_minimum_size = Vector2(0, 32)
	wrapper.add_child(slider)
	slider.value_changed.connect(func(v: float) -> void: _on_setting_changed(key, v))


func _format_setting(key: String, value: float) -> String:
	if key == "note_speed":
		return "%.2fx" % value
	if key == "judge_offset_ms":
		return "%d ms" % int(value)
	if key == "music_volume":
		return "%d%%" % int(value * 100.0)
	return str(value)


func _on_setting_changed(key: String, value: float) -> void:
	GameState.set_setting(key, value)
	value_labels[key].text = "%s  %s" % [_setting_name(key), _format_setting(key, value)]


func _setting_name(key: String) -> String:
	if key == "note_speed":
		return "音符速度"
	if key == "judge_offset_ms":
		return "判定偏移"
	if key == "music_volume":
		return "音乐音量"
	return key


func _load_songs() -> void:
	songs = GameState.get_song_entries()
	if not songs.is_empty():
		return

	var file := FileAccess.open("res://resources/charts/index.json", FileAccess.READ)
	if file == null:
		push_error("无法读取曲库索引")
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Array:
		songs = parsed


func _refresh_list() -> void:
	for child in list_container.get_children():
		child.queue_free()

	for song in songs:
		var record_key := str(song.get("hash", song.get("id", "")))
		var record := GameState.get_record(record_key)
		var hash_text := str(song.get("hash", ""))
		if hash_text.length() > 8:
			hash_text = hash_text.substr(0, 8)
		var button := Button.new()
		button.text = "%s\n%s · BPM %s · %s\nHASH %s  BEST %d" % [
			str(song.get("title", "Untitled")),
			str(song.get("artist", "Unknown")),
			str(song.get("bpm", 0)),
			str(song.get("difficulty", song.get("level", "-"))),
			hash_text,
			int(record.get("score", 0)),
		]
		button.custom_minimum_size = Vector2(0, 96)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.set_meta("record_key", record_key)
		list_container.add_child(button)
		button.pressed.connect(_on_song_selected.bind(song))


func _on_song_selected(song: Dictionary) -> void:
	selected_song = song.duplicate(true)
	var record_key := str(song.get("hash", song.get("id", "")))
	for button in list_container.get_children():
		button.modulate = Color(1, 1, 1, 1.0) if str(button.get_meta("record_key", "")) == record_key else Color(1, 1, 1, 0.65)

	detail_title.text = str(song.get("title", "Untitled"))
	detail_artist.text = str(song.get("artist", "Unknown"))
	detail_bpm.text = "BPM %s   难度 %s" % [
		str(song.get("bpm", 0)),
		str(song.get("difficulty", song.get("level", "-"))),
	]
	var hash_text := str(song.get("hash", ""))
	detail_hash.text = "HASH %s" % (hash_text.substr(0, 12) if hash_text.length() > 12 else hash_text)

	for child in difficulty_container.get_children():
		child.queue_free()
	var current := str(song.get("difficulty", song.get("level", "")))
	for difficulty in ChartLibrary.DIFFICULTIES:
		var button := Button.new()
		button.text = difficulty
		button.disabled = true
		if difficulty == current:
			button.text = "%s  ← 当前" % difficulty
			button.modulate = Color(1, 1, 1, 1.0)
		else:
			button.modulate = Color(1, 1, 1, 0.35)
		difficulty_container.add_child(button)


func _on_start_pressed() -> void:
	if selected_song.is_empty():
		return
	GameState.selected_song = selected_song.duplicate(true)
	get_tree().change_scene_to_file("res://scenes/Main.tscn")


func _on_multiplayer_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/MultiplayerRoom.tscn")


func _on_settings_pressed() -> void:
	settings_panel.visible = not settings_panel.visible


func _on_request_permission() -> void:
	StorageService.request_file_permission()
	await get_tree().create_timer(0.8).timeout
	_update_storage_status()


func _on_storage_toggled(pressed: bool) -> void:
	if not StorageService.request_mode_change(pressed):
		_update_storage_status()


func _on_storage_mode_changed(_use_external: bool) -> void:
	_update_storage_status()


func _on_migration_requested() -> void:
	migration_dialog.popup_centered()


func _on_migration_confirmed() -> void:
	StorageService.migrate_private_to_external()
	_update_storage_status()


func _on_migration_canceled() -> void:
	_update_storage_status()


func _update_storage_status() -> void:
	if storage_status == null:
		return
	var mode := "外部文档目录" if StorageService.use_external else "私有目录"
	var permission := "已授权" if StorageService.has_file_permission() else "未授权"
	storage_status.text = "位置：%s\n权限：%s\n路径：%s" % [mode, permission, StorageService.base_dir()]
	if storage_toggle != null:
		storage_toggle.set_pressed_no_signal(StorageService.use_external)


func _set_anchors(node: Control, l: float, t: float, r: float, b: float) -> void:
	node.anchor_left = l
	node.anchor_top = t
	node.anchor_right = r
	node.anchor_bottom = b
	node.offset_left = 0.0
	node.offset_top = 0.0
	node.offset_right = 0.0
	node.offset_bottom = 0.0
