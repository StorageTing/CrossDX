extends Control

## 加载界面，按纸稿 05：左侧“接下来”列表，右侧 Loading 与下一曲信息。

func _ready() -> void:
	_build_ui()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.045, 0.05, 0.085)
	add_child(bg)
	_set_anchors(bg, 0.0, 0.0, 1.0, 1.0)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	add_child(columns)
	_set_anchors(columns, 0.06, 0.10, 0.94, 0.90)

	var next_panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.10, 0.16, 0.96)
	next_panel.add_theme_stylebox_override("panel", style)
	next_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(next_panel)

	var next_vbox := VBoxContainer.new()
	next_panel.add_child(next_vbox)
	next_vbox.add_child(_label("接下来", 26))
	for entry in GameState.get_song_entries():
		next_vbox.add_child(_label(str(entry.get("title", "Untitled")), 16))

	var loading_panel := PanelContainer.new()
	loading_panel.add_theme_stylebox_override("panel", style)
	loading_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(loading_panel)

	var loading_vbox := VBoxContainer.new()
	loading_panel.add_child(loading_vbox)
	loading_vbox.add_child(_label("Loading...", 30))
	var song: Dictionary = GameState.selected_song
	loading_vbox.add_child(_label(str(song.get("title", "Untitled")), 22))
	loading_vbox.add_child(_label(str(song.get("artist", "Unknown")), 16))
	loading_vbox.add_child(_label("难度 %s" % str(song.get("difficulty", song.get("level", "-"))), 16))
	loading_vbox.add_child(_label("HASH %s" % str(song.get("hash", "")).substr(0, 12), 14))


func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	return label


func _set_anchors(node: Control, l: float, t: float, r: float, b: float) -> void:
	node.anchor_left = l
	node.anchor_top = t
	node.anchor_right = r
	node.anchor_bottom = b
	node.offset_left = 0.0
	node.offset_top = 0.0
	node.offset_right = 0.0
	node.offset_bottom = 0.0
