extends Control

## 结算页：字段与后续 UserPlaylog 的成绩数据对齐。

func _ready() -> void:
	_build_ui()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.045, 0.05, 0.085)
	add_child(bg)
	_set_anchors(bg, 0.0, 0.0, 1.0, 1.0)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 10)
	add_child(vbox)
	_set_anchors(vbox, 0.12, 0.08, 0.88, 0.92)

	var r: Dictionary = GameState.last_result
	var song: Dictionary = GameState.selected_song

	vbox.add_child(_make_label("RESULT", 36))
	vbox.add_child(_make_label(str(song.get("title", "Untitled")), 24))
	vbox.add_child(_make_label(str(song.get("artist", "Unknown")), 18))

	vbox.add_child(_make_label("", 12))
	vbox.add_child(_make_label("SCORE  %d" % int(r.get("score", 0)), 30))
	vbox.add_child(_make_label("RANK  %s" % str(r.get("rank", "-")), 26))
	vbox.add_child(_make_label("ACCURACY  %.2f%%" % (float(r.get("accuracy", 0.0)) * 100.0), 22))
	vbox.add_child(_make_label("RATING  %.2f" % float(r.get("rating", 0.0)), 22))
	vbox.add_child(_make_label("MAX COMBO  %d" % int(r.get("max_combo", 0)), 22))
	vbox.add_child(_make_label("", 12))
	vbox.add_child(_make_label("PERFECT  %d" % int(r.get("perfect", 0)), 20))
	vbox.add_child(_make_label("GOOD     %d" % int(r.get("good", 0)), 20))
	vbox.add_child(_make_label("MISS     %d" % int(r.get("miss", 0)), 20))

	var back := Button.new()
	back.text = "返回曲库"
	back.custom_minimum_size = Vector2(220, 52)
	vbox.add_child(back)
	back.pressed.connect(_on_back_pressed)


func _make_label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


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
