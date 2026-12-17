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

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	if not event.is_pressed() or event.echo:
		return
	if event.keycode == KEY_H:
		host_server()
	elif event.keycode == KEY_J:
		join_server(LOCAL_SERVER_URL)
	elif event.keycode == KEY_K:
		disconnect_server()

func host_server():
	if OS.has_feature("web"):
		print("Web browsers cannot host the server.")
		return
	disconnect_server()
	
	peer = WebSocketMultiplayerPeer.new()
	var error := peer.create_server(PORT, "0.0.0.0")
	if error != OK:
		print("Server failed to start: ", error)
		return
	multiplayer.multiplayer_peer = peer
	get_tree().current_scene.call_deferred("spawn_host_player")
	print("Server started on port ", PORT)

func join_server(url: String):
	disconnect_server()
	peer = WebSocketMultiplayerPeer.new()
	
	var error := peer.create_client(url)
	if error != OK:
		print("Connection failed to start: ", error)
		return
	
	multiplayer.multiplayer_peer = peer
	print("Connecting to ", url)

func disconnect_server():
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	peer = null

func on_peer_connected(id: int):
	print("Player connected: ", id)

func on_peer_disconnected(id: int):
	print("Player disconnected: ", id)

func on_connected():
	print("Successfully connected to server!")
	print("My peer ID: ", multiplayer.get_unique_id())

func on_connection_failed():
	print("Could not connect to server.")

func on_server_disconnected():
	print("Server disconnected!")
