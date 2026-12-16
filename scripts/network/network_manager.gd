extends Node

const PORT := 9080
const LOCAL_SERVER_URL := "ws://127.0.0.1:9080"

var peer: WebSocketMultiplayerPeer

func _ready() -> void:
	multiplayer.peer_connected.connect(on_peer_connected)
	multiplayer.peer_disconnected.connect(on_peer_disconnected)
	multiplayer.connected_to_server.connect(on_connected)
	multiplayer.connection_failed.connect(on_connection_failed)
	multiplayer.server_disconnected.connect(on_server_disconnected)
