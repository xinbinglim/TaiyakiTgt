extends Node2D

const PLAYER_SCENE = preload("res://scenes/players/Player.tscn")
const CUSTOMER_SCENE = preload("res://scenes/shop/Customer.tscn")

var coins := 0
var customer_active := false
var customer_loop_started := false
var next_customer_id := 0
var player_names: Dictionary = {}
var score_initialized := false

@onready var coin_popup: Label = $CanvasLayer/CoinPopup
@onready var player_spawner : MultiplayerSpawner = $PlayerSpawner
@onready var customer_spawn : Marker2D = $CustomerSpawn
@onready var customer_waiting_spot: Marker2D = $CustomerWaitingSpot
@onready var score_label: Label = $CanvasLayer/ScoreLabel
@onready var chat_panel: PanelContainer = $CanvasLayer/ChatPanel
@onready var chat_messages: RichTextLabel = $CanvasLayer/ChatPanel/ChatVBox/ChatMessages
@onready var chat_input: LineEdit = $CanvasLayer/ChatPanel/ChatVBox/InputRow/ChatInput
@onready var send_button: Button = $CanvasLayer/ChatPanel/ChatVBox/InputRow/SendButton

func _ready() -> void:
	player_spawner.spawn_function = spawn_player
	player_spawner.spawned.connect(on_player_spawned)
	multiplayer.peer_connected.connect(on_peer_connected)
	multiplayer.peer_disconnected.connect(on_peer_disconnected)
	chat_panel.hide()
	chat_input.text_submitted.connect(send_chat_message)
	send_button.pressed.connect(send_chat_message)
	if not OS.get_cmdline_user_args().has("--server"):
		multiplayer.connected_to_server.connect(notify_server_ready, CONNECT_ONE_SHOT)
		NetworkManager.join_server(NetworkManager.LOCAL_SERVER_URL)
	print("Current scene path: ", get_tree().current_scene.get_path())
	print("PlayerSpawner path: ", player_spawner.get_path())
	
func notify_server_ready():
	await get_tree().process_frame

	if not multiplayer.has_multiplayer_peer():
		return

	if get_node_or_null("/root/Shop/PlayerSpawner") == null:
		print("PlayerSpawner not ready!")
		return

	await get_tree().create_timer(0.5).timeout

	rpc_id(1, "client_ready", NetworkManager.player_name)


@rpc("any_peer","call_remote", "reliable")
func client_ready(chosen_name: String):
	if not multiplayer.is_server():
		return
	var peer_id := multiplayer.get_remote_sender_id()
	var clean_name := chosen_name.strip_edges().substr(0, 16)
	if clean_name.is_empty():
		clean_name = "Player " + str(peer_id)	
	
	if not $Players.has_node(str(peer_id)):
		print("Client ready, spawning player: ", peer_id)
		player_spawner.spawn(peer_id)
	for existing_peer_id in player_names:
		rpc_id(peer_id, "sync_player_name", int(existing_peer_id), player_names[existing_peer_id])
	rpc("sync_player_name", peer_id, clean_name)
	rpc_id(peer_id, "sync_score", coins)
	for player in $Players.get_children():
		if player.held_item != "":
			player.rpc_id(peer_id, "sync_held_item", player.held_item)
	if customer_active:
		rpc_id(peer_id, "spawn_customer", next_customer_id)
	

func on_order_completed(points: int):
	if not multiplayer.is_server():
		return
	coins += points
	customer_active = false
	rpc("sync_score", coins)
	
func on_customer_order_completed(points: int, customer: Node):
	if not multiplayer.is_server():
		return
	on_order_completed(points)
	customer.rpc("leave_shop", customer_spawn.position)

func update_score():
	score_label.text = "Coins: " + str(coins)

@rpc("authority", "call_local", "reliable")
func sync_score(new_score: int):
	coins = new_score
	update_score()

func spawn_player(peer_id: Variant) -> Node:
	var player = PLAYER_SCENE.instantiate()
	player.name = str(peer_id)
	player.set_multiplayer_authority(int(peer_id))

	if int(peer_id) == 1:
		player.position = Vector2(1000, 700)
	else:
		player.position = Vector2(1080, 700)

	return player

func on_peer_connected(peer_id: int):
	if not multiplayer.is_server():
		return
	print("Player connected: ", peer_id)
	
	
	
func on_peer_disconnected(peer_id: int):
	if not multiplayer.is_server():
		return
	
	player_names.erase(peer_id)
	var player = $Players.get_node_or_null(str(peer_id))
	
	if player:
		player.queue_free()
		print("Remove disconnected player: ", peer_id)
		
	if multiplayer.get_peers().is_empty():
		reset_game()
		
func spawn_host_player():
	if multiplayer.is_server():
		var host_id = multiplayer.get_unique_id()
		print("Spawning host: ", host_id)
		player_spawner.spawn(host_id)
		start_customer_loop()

func start_customer_loop():
	if customer_loop_started:
		return
	customer_loop_started = true
	customer_spawn_loop()

func customer_spawn_loop():
	while true:
		await get_tree().create_timer(randf_range(3.0, 6.0)).timeout
		
		if not multiplayer.is_server():
			return
		
		if customer_active:
			continue
		next_customer_id += 1
		customer_active = true
		print("Spawning customer: ", next_customer_id)
		rpc("spawn_customer", next_customer_id)
		
		while customer_active:
			await get_tree().process_frame

@rpc("authority", "call_local", "reliable")
func spawn_customer(customer_id: int) -> void:
	var customer = CUSTOMER_SCENE.instantiate()
	customer.name = "Customer_" + str(customer_id)
	
	add_child(customer)
	
	customer.position = customer_spawn.position
	customer.order_completed.connect(
		on_customer_order_completed.bind(customer)
	)
	
	customer.call_deferred(
		"walk_to",
		customer_waiting_spot.position
	)

func reset_game():
	print("No players left! Resetting game...")
	
	coins = 0
	rpc("sync_score", 0)
	
	customer_active = false
	
	for child in get_children():
		if child.name.begins_with("Customer_"):
			child.queue_free()
	print("Game reset completed!")

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	if not event.pressed or event.echo:
		return
	if event.keycode == KEY_T:
		if not chat_panel.visible:
			chat_panel.show()
			chat_input.grab_focus()
		else:
			chat_panel.hide()
			chat_input.release_focus()

func _input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	if chat_input.has_focus() and not chat_input.get_global_rect().has_point(event.position):
		chat_input.release_focus()

func send_chat_message(message: String = ""):
	var clean_message := chat_input.text.strip_edges()
	chat_input.release_focus()
	if clean_message.is_empty():
		return
	if clean_message.length() > 200:
		clean_message = clean_message.substr(0,200)
	rpc_id(1, "receive_chat_message", clean_message)
	
	chat_input.clear()
	
	

@rpc("any_peer", "call_remote", "reliable")
func receive_chat_message(message: String):
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	var clean_message := message.strip_edges()
	if clean_message.is_empty():
		return
	if clean_message.length() > 200:
		clean_message = clean_message.substr(0, 200)
	rpc("display_chat_message", sender_id, clean_message)

@rpc("authority", "call_local", "reliable")
func display_chat_message(sender_id: int, message: String):
	chat_panel.show()
	var sender_name:= str(player_names.get(sender_id, "Player " + str(sender_id)))
	chat_messages.add_text(sender_name + ": " + message + "\n")
	chat_messages.scroll_to_line(chat_messages.get_line_count())


@rpc("authority", "call_local", "reliable")
func sync_player_name(peer_id: int, chosen_name: String):
	player_names[peer_id] = chosen_name

	var player = $Players.get_node_or_null(str(peer_id))

	if player:
		player.set_player_name(chosen_name)

func on_player_spawned(player: Node):
	var peer_id := int(player.name)
	if player_names.has(peer_id):
		player.set_player_name(player_names[peer_id])
