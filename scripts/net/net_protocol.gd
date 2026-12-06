extends RefCounted
class_name NetProtocol

const APP_ID := "CrossDX"
const PROTOCOL_VERSION := 1
const DISCOVERY_PORT := 45890
const GAME_PORT := 45891
const MAX_PLAYERS := 4
const BROADCAST_INTERVAL := 2.0

const STATE_IDLE := "idle"
const STATE_LOBBY := "lobby"
const STATE_PLAYING := "playing"

const MSG_HELLO := "hello"
const MSG_ROOM_INFO := "room.info"
const MSG_ROOM_JOIN := "room.join"
const MSG_ROOM_LEAVE := "room.leave"
const MSG_ROOM_READY := "room.ready"
const MSG_SONG_PICK := "song.pick"
const MSG_SONG_REVEAL := "song.reveal"
const MSG_MATCH_START := "match.start"
const MSG_MATCH_RESULT := "match.result"
const MSG_CHART_MANIFEST := "chart.manifest"
const MSG_CHART_REQUEST := "chart.request"
const MSG_CHART_CHUNK := "chart.chunk"
const MSG_CHART_COMPLETE := "chart.complete"


static func build_discovery_payload(info: Dictionary, instance: String) -> PackedByteArray:
	var payload := info.duplicate(true)
	payload["app"] = APP_ID
	payload["protocol"] = PROTOCOL_VERSION
	payload["instance_id"] = instance
	return JSON.stringify(payload).to_utf8_buffer()


static func parse_discovery_payload(packet: PackedByteArray) -> Dictionary:
	var json := JSON.new()
	if json.parse(packet.get_string_from_utf8()) != OK:
		return {}
	var parsed: Variant = json.data
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var info: Dictionary = parsed
	if str(info.get("app", "")) != APP_ID:
		return {}
	if int(info.get("protocol", 0)) != PROTOCOL_VERSION:
		return {}
	if str(info.get("instance_id", "")) == "":
		return {}
	return info
