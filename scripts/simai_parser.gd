extends RefCounted
class_name SimaiParser

## Simai 子集解析器：
## - &title= / &artist= / &bpm= 元数据行
## - 每个逗号分隔一个节拍
## - 数字 1-9 表示对应按键，/ 分隔同时按下的音符
## - 后缀 h 表示长按，hN 表示 N 拍长按

const DEFAULT_BPM := 120.0


static func parse(text: String) -> Dictionary:
	var result := {
		"title": "Untitled",
		"artist": "Unknown",
		"bpm": DEFAULT_BPM,
		"notes": [],
	}
	var bpm := DEFAULT_BPM
	var beat := 1.0

	for raw_line in text.split("\n"):
		var line := raw_line.strip_edges()
		if line == "" or line.begins_with("//"):
			continue
		if line.begins_with("&title="):
			result["title"] = line.substr(7)
			continue
		if line.begins_with("&artist="):
			result["artist"] = line.substr(8)
			continue
		if line.begins_with("&bpm="):
			bpm = float(line.substr(5))
			if bpm <= 0.0:
				bpm = DEFAULT_BPM
			result["bpm"] = bpm
			continue
		if line.begins_with("&"):
			continue

		for raw_token in line.split(","):
			var token := raw_token.strip_edges()
			if token == "":
				beat += 1.0
				continue
			_parse_token(token, beat, bpm, result["notes"])
			beat += 1.0

	return result


static func _parse_token(token: String, beat: float, bpm: float, notes: Array) -> void:
	for raw_part in token.split("/"):
		var part := raw_part.strip_edges()
		if part.length() < 1:
			continue
		var key_text := part.substr(0, 1)
		if not key_text.is_valid_int():
			continue
		var key := int(key_text)
		if key < 1 or key > 9:
			continue

		var note_type := "tap"
		var duration_beats := 0.0
		if part.length() > 1:
			var suffix := part.substr(1)
			if suffix.begins_with("h"):
				note_type = "hold"
				var rest := suffix.substr(1)
				if rest == "":
					duration_beats = 1.0
				elif rest.is_valid_float():
					duration_beats = float(rest)

		var seconds_per_beat := 60.0 / bpm
		notes.append({
			"key": key,
			"time": beat * seconds_per_beat,
			"type": note_type,
			"duration": duration_beats * seconds_per_beat,
		})
