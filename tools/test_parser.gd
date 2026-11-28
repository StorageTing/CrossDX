extends SceneTree

func _init() -> void:
	var file := FileAccess.open("res://resources/charts/demo.smai", FileAccess.READ)
	if file == null:
		push_error("无法读取谱面")
		quit(1)
		return
	var chart := SimaiParser.parse(file.get_as_text())
	file.close()
	print("TITLE=", chart["title"])
	print("BPM=", chart["bpm"])
	print("NOTE_COUNT=", chart["notes"].size())
	if chart["notes"].size() > 0:
		print("FIRST_NOTE=", chart["notes"][0])
	quit()
