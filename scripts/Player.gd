extends CharacterBody2D

@export var move_speed: float = 180.0
@onready var interaction_area: Area2D = $InteractionArea

var sync_timer := 0.0
var held_item: String = ""
var target_position: Vector2

func _ready() -> void:
	set_collision_layer_value(1, false)
	set_collision_layer_value(2, true)
	set_collision_mask_value(1, true)
	set_collision_mask_value(2, false)
	target_position = global_position
	var is_local_player := is_multiplayer_authority()
	$Camera2D.enabled = is_local_player
	if is_local_player:
		$Camera2D.make_current()
	print(
		"Player: ", name,
		" | My ID: ", multiplayer.get_unique_id(),
		" | Authority: ", get_multiplayer_authority(),
		" | Can control: ", is_local_player
	)

func _process(delta: float) -> void:
	if not is_multiplayer_authority():
		global_position = global_position.lerp(
			target_position,
			1.0 - exp(-18.0 * delta)
		)

func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority():
		return
	var direction := Input.get_vector(
		"move_left",
		"move_right",
		"move_up",
        "move_down"
	)
	if Input.is_action_just_pressed("interact"):
		try_interact()
	velocity = direction * move_speed
	move_and_slide()
	sync_timer += delta
	if sync_timer >= 0.015:
		sync_timer = 0.0
		if multiplayer.has_multiplayer_peer() and multiplayer.get_peers().size() > 0:
			rpc("sync_position", global_position)
	
func try_interact() -> void:
	var nearest_station: Area2D = null
	var nearest_distance: float = INF
	
	for area in interaction_area.get_overlapping_areas():
		if area.is_in_group("interactable"):
			var distance := global_position.distance_squared_to(
				area.global_position
			)
			if distance < nearest_distance:
				nearest_distance = distance
				nearest_station = area
	
	if nearest_station == null:
		print("No station nearby...")
		return
	if multiplayer.is_server():
		nearest_station.interact(self)
	else:
		request_interaction.rpc_id(1, nearest_station.get_path())

@rpc("any_peer", "call_remote", 'reliable')
func request_interaction(station_path: NodePath):
	if not multiplayer.is_server():
		return
	
	var sender_id := multiplayer.get_remote_sender_id()
	if sender_id != get_multiplayer_authority():
		return
	var station = get_tree().current_scene.get_node_or_null(station_path)
	if station == null or not station.is_in_group("interactable"):
		return
	if global_position.distance_to(station.global_position) > 100.0:
		return
	
	station.interact(self)
	
func pick_up_item(item_name: String):
	if not multiplayer.is_server():
		return
	if held_item != "":
		print("Your hands are full! Carrying: ", held_item)
		return
	held_item = item_name
	rpc("sync_held_item", held_item)
	print("Picked up: ", held_item)

func consume_item():
	if not multiplayer.is_server():
		return
	held_item = ""
	rpc("sync_held_item", held_item)

@rpc("any_peer", "call_local", 'reliable')
func sync_held_item(item_name: String):
	var sender_id := multiplayer.get_remote_sender_id()
	if sender_id != 0 and sender_id != 1:
		return
	held_item = item_name


@rpc("authority", "call_remote", 'reliable')
func sync_position(new_position: Vector2):
	if not is_multiplayer_authority():
		target_position = new_position
