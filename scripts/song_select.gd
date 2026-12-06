extends Control

## 曲库与设置入口。曲库条目结构对齐后续服务端的 music / music_detail 模型。

var songs: Array = []
var list_container: VBoxContainer
var settings_panel: PanelContainer
var value_labels: Dictionary = {}


func _ready() -> void:
	_build_ui()
	_load_songs()
	_refresh_list()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.045, 0.05, 0.085)
	add_child(bg)
	_set_anchors(bg, 0.0, 0.0, 1.0, 1.0)

	var header := Label.new()
	header.text = "CrossDX"
	header.add_theme_font_size_override("font_size", 42)
	add_child(header)
	_set_anchors(header, 0.05, 0.03, 0.6, 0.13)

	var subtitle := Label.new()
	subtitle.text = "选择谱面"
	subtitle.add_theme_font_size_override("font_size", 20)
	add_child(subtitle)
	_set_anchors(subtitle, 0.05, 0.13, 0.6, 0.18)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_set_anchors(scroll, 0.05, 0.20, 0.95, 0.84)

	list_container = VBoxContainer.new()
	list_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_container.add_theme_constant_override("separation", 10)
	scroll.add_child(list_container)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	add_child(bottom)
	_set_anchors(bottom, 0.05, 0.86, 0.95, 0.96)

	var settings_button := Button.new()
	settings_button.text = "设置"
	settings_button.custom_minimum_size = Vector2(140, 52)
	bottom.add_child(settings_button)
	settings_button.pressed.connect(_on_settings_pressed)

	var quit_button := Button.new()
	quit_button.text = "退出"
	quit_button.custom_minimum_size = Vector2(140, 52)
	bottom.add_child(quit_button)
	quit_button.pressed.connect(get_tree().quit)

	settings_panel = _build_settings_panel()
	settings_panel.visible = false
	add_child(settings_panel)
	_set_anchors(settings_panel, 0.12, 0.12, 0.88, 0.88)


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

	var title := Label.new()
	title.text = "设置"
	title.add_theme_font_size_override("font_size", 28)
	vbox.add_child(title)

	_add_slider(vbox, "note_speed", "音符速度", 0.5, 2.0, 0.05, float(GameState.get_setting("note_speed", 1.0)))
	_add_slider(vbox, "judge_offset_ms", "判定偏移", -100.0, 100.0, 1.0, float(GameState.get_setting("judge_offset_ms", 0.0)))
	_add_slider(vbox, "music_volume", "音乐音量", 0.0, 1.0, 0.05, float(GameState.get_setting("music_volume", 0.8)))

	var close := Button.new()
	close.text = "关闭"
	close.custom_minimum_size = Vector2(160, 48)
	vbox.add_child(close)
	close.pressed.connect(_on_settings_pressed)
	return panel


func _add_slider(parent: VBoxContainer, key: String, name: String, min_v: float, max_v: float, step: float, value: float) -> void:
	var wrapper := VBoxContainer.new()
	parent.add_child(wrapper)

	var label := Label.new()
	label.text = "%s  %s" % [name, _format_setting(key, value)]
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
		button.text = "%s\n%s  ·  BPM %s  ·  %s\nHASH %s   BEST %d   RANK %s" % [
			str(song.get("title", "Untitled")),
			str(song.get("artist", "Unknown")),
			str(song.get("bpm", 0)),
			str(song.get("difficulty", song.get("level", "-"))),
			hash_text,
			int(record.get("score", 0)),
			str(record.get("rank", "-")),
		]
		button.custom_minimum_size = Vector2(0, 110)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list_container.add_child(button)
		button.pressed.connect(_on_song_pressed.bind(song))


func _on_song_pressed(song: Dictionary) -> void:
	GameState.selected_song = song.duplicate(true)
	get_tree().change_scene_to_file("res://scenes/Main.tscn")


func _on_settings_pressed() -> void:
	settings_panel.visible = not settings_panel.visible


func _set_anchors(node: Control, l: float, t: float, r: float, b: float) -> void:
	node.anchor_left = l
	node.anchor_top = t
	node.anchor_right = r
	node.anchor_bottom = b
	node.offset_left = 0.0
	node.offset_top = 0.0
	node.offset_right = 0.0
	node.offset_bottom = 0.0
