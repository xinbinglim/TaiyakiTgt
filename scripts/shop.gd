extends Node2D

const PLAYER_SCENE = preload("res://scenes/players/Player.tscn")
const CUSTOMER_SCENE = preload("res://scenes/shop/Customer.tscn")

var coins := 0
var customer_active := false
var customer_loop_started := false
var next_customer_id := 0

@onready var player_spawner : MultiplayerSpawner = $PlayerSpawner
@onready var customer_spawn : Marker2D = $CustomerSpawn
@onready var customer_waiting_spot: Marker2D = $CustomerWaitingSpot
@onready var score_label: Label = $CanvasLayer/ScoreLabel

func _ready() -> void:
	player_spawner.spawn_function = spawn_player
	multiplayer.peer_connected.connect(on_peer_connected)
	multiplayer.peer_disconnected.connect(on_peer_disconnected)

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
	if multiplayer.is_server():
		print("Spawning player: ", peer_id)
		player_spawner.spawn(peer_id)
		
		if customer_active:
			rpc_id(peer_id, "spawn_customer", next_customer_id)
		
func on_peer_disconnected(peer_id: int):
	if not multiplayer.is_server():
		return
	var player = $Players.get_node_or_null(str(peer_id))
	
	if player:
		player.queue_free()
		print("Remove disconnected player: ", peer_id)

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
