extends Node

signal connected_ok
signal host_started(address_text: String)
signal failed(reason: String)
signal peer_joined(id: int)
signal peer_left(id: int)

const DEFAULT_PORT := 7777
const MAX_PLAYERS := 16

var _connecting := false
var _attempt_id := 0 # Защита от ложного срабатывания старого таймера

func _ready() -> void:
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	multiplayer.peer_connected.connect(func(id: int): peer_joined.emit(id))
	multiplayer.peer_disconnected.connect(func(id: int): peer_left.emit(id))

func start_host(port: int = DEFAULT_PORT) -> void:
	stop()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, MAX_PLAYERS)
	if err != OK:
		failed.emit("Не удалось поднять сервер: %d" % err)
		return
	multiplayer.multiplayer_peer = peer
	host_started.emit("%s:%d" % [get_local_ip(), port])

func join_server(raw_address: String, default_port: int = DEFAULT_PORT) -> void:
	stop()
	var parsed := _parse_address(raw_address, default_port)
	if parsed.host.is_empty():
		failed.emit("Введи IP или адрес сервера")
		return
		
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(parsed.host, parsed.port)
	if err != OK:
		failed.emit("Ошибка клиента: %d" % err)
		return
		
	multiplayer.multiplayer_peer = peer
	_connecting = true
	_attempt_id += 1
	_watch_timeout(parsed.host, parsed.port, _attempt_id)

func stop() -> void:
	_connecting = false
	_attempt_id += 1
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null

func get_local_ip() -> String:
	for ip in IP.get_local_addresses():
		if ip.begins_with("192.168.") or ip.begins_with("10.") or ip.begins_with("172."):
			return ip
	return "127.0.0.1"

func _watch_timeout(host: String, port: int, current_attempt: int) -> void:
	await get_tree().create_timer(5.0).timeout
	if _connecting and _attempt_id == current_attempt:
		stop()
		failed.emit("Нет ответа от %s:%d" % [host, port])

func _parse_address(raw: String, default_port: int) -> Dictionary:
	var text := raw.strip_edges()
	if text.is_empty():
		return {"host": "", "port": default_port}
	var parts := text.split(":")
	if parts.size() == 2 and parts[1].is_valid_int():
		var p := int(parts[1])
		if p > 0 and p <= 65535:
			return {"host": parts[0].strip_edges(), "port": p}
	return {"host": text, "port": default_port}

func _on_connected_to_server() -> void:
	_connecting = false
	connected_ok.emit()

func _on_connection_failed() -> void:
	_connecting = false
	stop()
	failed.emit("Соединение отклонено")

func _on_server_disconnected() -> void:
	_connecting = false
	stop()
	failed.emit("Сервер отключился")
