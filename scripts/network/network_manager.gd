extends Node

const DEFAULT_PORT := 9080
const LOCAL_SERVER_URL := "wss://taiyaki.xinbinglim.hackclub.app"

var player_name := "Player"
var peer: WebSocketMultiplayerPeer

func _ready() -> void:
	multiplayer.peer_connected.connect(on_peer_connected)
	multiplayer.peer_disconnected.connect(on_peer_disconnected)
	multiplayer.connected_to_server.connect(on_connected)
	multiplayer.connection_failed.connect(on_connection_failed)
	multiplayer.server_disconnected.connect(on_server_disconnected)
	if OS.get_cmdline_user_args().has("--server"):
		host_server()
	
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

func get_server_port() -> int:
	var port_text := OS.get_environment("PORT")
	if port_text.is_valid_int():
		return int(port_text)
	return DEFAULT_PORT

func host_server():
	if OS.has_feature("web"):
		print("Web browsers cannot host the server.")
		return
	disconnect_server()
	var port := get_server_port()
	peer = WebSocketMultiplayerPeer.new()
	var error := peer.create_server(port, "0.0.0.0")
	if error != OK:
		print("Server failed to start: ", error)
		return
	multiplayer.multiplayer_peer = peer
	get_tree().current_scene.call_deferred("start_customer_loop")
	print("Server started on port ", port)

func join_server(url: String):
	disconnect_server()
	peer = WebSocketMultiplayerPeer.new()
	
	var error := peer.create_client(url)
	if error != OK:
		print("Connection failed to start: ", error)
		peer = null
		return
	
	multiplayer.multiplayer_peer = peer
	print("Connecting to ", url)

func disconnect_server():
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	peer = null

func on_peer_connected(id: int):
	print("Player connected: ", id)

func on_peer_disconnected(id: int):
	print(
		"PEER DISCONNECTED: ", id,
		" | My ID: ", multiplayer.get_unique_id(),
		" | Remaining peers: ", multiplayer.get_peers()
	)

func on_connected():
	print("Successfully connected to server!")
	print("My peer ID: ", multiplayer.get_unique_id())

func on_connection_failed():
	print("Could not connect to server.")

func on_server_disconnected():
	print("SERVER DISCONNECTED! My ID: ", multiplayer.get_unique_id())
