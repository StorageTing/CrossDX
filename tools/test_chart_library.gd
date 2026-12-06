extends SceneTree

var failures := 0


func _init() -> void:
	ChartScanner.configure("user://CrossDX/Charts")
	_test_variants()
	_test_variant_hash()
	_test_scanner()
	_test_txt_scan()
	_test_discovery_payload()
	_test_chart_transfer()

	if failures == 0:
		print("CHART_LIBRARY_TESTS_OK")
		quit(0)
	else:
		push_error("CHART_LIBRARY_TESTS_FAILED=%d" % failures)
		quit(1)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)


func _test_variants() -> void:
	var library := ChartLibrary.new()
	library.add_manifest({"hash": "h1", "title": "Song A", "artist": "X", "difficulty": "Expert", "chart_path": "a"})
	library.add_manifest({"hash": "h2", "title": "song a", "artist": "X", "difficulty": "Expert", "chart_path": "b"})
	library.add_manifest({"hash": "h3", "title": "Song A", "artist": "X", "difficulty": "Master", "chart_path": "c"})
	_check(library.count() == 3, "同名同难度不同 hash 保留为多个变体")
	_check(library.get_variants("Song A", "Expert") == ["h1", "h2"], "按标题+难度聚合变体")
	_check(library.get_variants("SONG A", "Master") == ["h3"], "标题匹配忽略大小写")
	_check(library.get_variants("Song A", "Master").size() == 1, "不同难度分开")


func _test_variant_hash() -> void:
	var expert := ChartLibrary.make_variant_hash("abc", "Expert")
	var master := ChartLibrary.make_variant_hash("abc", "Master")
	_check(expert.length() == 64, "变体 hash 是 SHA-256")
	_check(expert == ChartLibrary.make_variant_hash("abc", "Expert"), "变体 hash 稳定")
	_check(expert != master, "同一文件不同难度 hash 不同")


func _test_scanner() -> void:
	var library := ChartScanner.scan_default()
	var found := false
	for manifest in library.get_song_entries():
		if str(manifest.get("title", "")) == "Demo Beat":
			found = true
			_check(str(manifest.get("chart_hash", "")).length() == 64, "示例谱面文件 hash")
			_check(str(manifest.get("audio_hash", "")).length() == 64, "示例音频 hash")
			_check(str(manifest.get("hash", "")).length() == 64, "示例变体 hash")
			_check(int(manifest.get("note_count", 0)) == 33, "示例谱面音符数")
			_check(str(manifest.get("difficulty", "")) == "EASY", "示例谱面难度")
			break
	_check(found, "启动扫描能找到 Demo Beat")


func _test_txt_scan() -> void:
	var charts_dir := "user://CrossDX/Charts"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(charts_dir))
	var dir := DirAccess.open(charts_dir)
	if dir == null:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(charts_dir))
	var path := charts_dir.path_join("hash_scan_test.txt")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_check(false, "无法创建 txt 测试谱面")
		return
	file.store_string("&title=Hash Scan Test\n&artist=Test\n&bpm=120\n1,2,\n")
	file.close()

	var library := ChartScanner.scan_default()
	var found := false
	for manifest in library.get_song_entries():
		if str(manifest.get("title", "")) == "Hash Scan Test":
			found = true
			_check(int(manifest.get("note_count", 0)) == 2, "txt 谱面可以被解析")
			_check(str(manifest.get("difficulty", "")) == "Unknown", "无索引 txt 使用 Unknown 难度")
			break
	_check(found, "启动扫描支持 .txt 谱面")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _test_discovery_payload() -> void:
	var packet := NetProtocol.build_discovery_payload({"room_id": "r1", "players": 2}, "inst1")
	var parsed := NetProtocol.parse_discovery_payload(packet)
	_check(str(parsed.get("room_id", "")) == "r1", "发现包保留房间信息")
	_check(str(parsed.get("instance_id", "")) == "inst1", "发现包带实例 id")
	_check(NetProtocol.parse_discovery_payload("{}".to_utf8_buffer()).is_empty(), "拒绝非 CrossDX 包")
	_check(NetProtocol.parse_discovery_payload("not json".to_utf8_buffer()).is_empty(), "拒绝非法 JSON")


func _test_chart_transfer() -> void:
	var data := PackedByteArray()
	data.resize(ChartTransfer.CHUNK_SIZE * 2 + 123)
	for i in range(data.size()):
		data[i] = i % 251

	var chunks := ChartTransfer.make_chunks(data)
	_check(chunks.size() == 3, "谱面按 32KB 分块")
	_check(ChartTransfer.join_chunks(chunks) == data, "分块可以无损重组")

	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(data)
	var hash := context.finish().hex_encode()
	_check(ChartTransfer.verify_hash(data, hash), "传输后 hash 校验通过")

	var broken := data.duplicate()
	broken[0] = (broken[0] + 1) % 256
	_check(not ChartTransfer.verify_hash(broken, hash), "篡改后 hash 校验失败")
