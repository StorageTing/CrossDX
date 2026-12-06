extends Node

## 持续开放的局域网发现服务：定时 UDP 广播房间信息，同时监听其他实例。
## 只负责发现，不负责 ENet 游戏连接；后续 ServerHost 使用同一份 room_info。

signal room_found(info: Dictionary)

var instance_id := ""
var room_info: Dictionary = {}

var _send_peer := PacketPeerUDP.new()
var _recv_peer := PacketPeerUDP.new()
var _elapsed := 0.0
var _started := false


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	instance_id = "%d-%d" % [Time.get_unix_time_from_system(), rng.randi()]
	room_info = _default_room_info()
	start()


func _default_room_info() -> Dictionary:
	return {
		"app": NetProtocol.APP_ID,
		"protocol": NetProtocol.PROTOCOL_VERSION,
		"instance_id": instance_id,
		"room_id": "local",
		"room_name": "CrossDX LAN",
		"host_name": "Player",
		"mode": "host_pick",
		"state": NetProtocol.STATE_IDLE,
		"players": 0,
		"max_players": NetProtocol.MAX_PLAYERS,
		"port": NetProtocol.GAME_PORT,
		"chart_count": 0,
	}


func set_room_info(info: Dictionary) -> void:
	for key in info.keys():
		room_info[key] = info[key]
	room_info["app"] = NetProtocol.APP_ID
	room_info["protocol"] = NetProtocol.PROTOCOL_VERSION
	room_info["instance_id"] = instance_id


func start() -> void:
	if _started:
		return
	_started = true
	_send_peer.set_broadcast_enabled(true)
	_send_peer.set_dest_address("255.255.255.255", NetProtocol.DISCOVERY_PORT)
	var err := _recv_peer.bind(NetProtocol.DISCOVERY_PORT)
	if err != OK:
		push_warning("LAN 发现端口绑定失败: %s" % error_string(err))
	set_process(true)


func stop() -> void:
	_started = false
	set_process(false)
	_send_peer.close()
	_recv_peer.close()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= NetProtocol.BROADCAST_INTERVAL:
		_elapsed = 0.0
		_broadcast()
	_poll()


func _broadcast() -> void:
	if not _started:
		return
	_send_peer.put_packet(NetProtocol.build_discovery_payload(room_info, instance_id))


func _poll() -> void:
	while _recv_peer.get_available_packet_count() > 0:
		var packet := _recv_peer.get_packet()
		var info := NetProtocol.parse_discovery_payload(packet)
		if info.is_empty():
			continue
		if str(info.get("instance_id", "")) == instance_id:
			continue
		room_found.emit(info)
