extends Node2D

const PLAYER_SCENE = preload("res://scenes/players/Player.tscn")
var coins := 0

@onready var player_spawner : MultiplayerSpawner = $PlayerSpawner
@onready var customer = $Customer
@onready var score_label: Label = $CanvasLayer/ScoreLabel

func _ready() -> void:
	customer.order_completed.connect(on_order_completed)
	player_spawner.spawn_function = spawn_player
	multiplayer.peer_connected.connect(on_peer_connected)
	multiplayer.peer_disconnected.connect(on_peer_disconnected)

func on_order_completed(points: int):
	if not multiplayer.is_server():
		return
	coins += points
	rpc("sync_score", coins)
	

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
