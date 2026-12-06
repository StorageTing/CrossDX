extends RefCounted
class_name ChartTransfer

## 谱面交换的分块与校验工具。网络层负责把 chunk 发给请求方，这里只处理字节。

const CHUNK_SIZE := 32 * 1024


static func make_chunks(data: PackedByteArray) -> Array:
	var chunks := []
	var offset := 0
	while offset < data.size():
		var end := mini(offset + CHUNK_SIZE, data.size())
		chunks.append(data.slice(offset, end))
		offset = end
	return chunks


static func join_chunks(chunks: Array) -> PackedByteArray:
	var data := PackedByteArray()
	for chunk in chunks:
		data.append_array(chunk)
	return data


static func verify_hash(data: PackedByteArray, expected_hash: String) -> bool:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(data)
	return context.finish().hex_encode() == expected_hash
