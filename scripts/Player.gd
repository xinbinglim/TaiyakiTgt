extends CharacterBody2D

@export var move_speed: float = 180.0
@onready var interaction_area: Area2D = $InteractionArea

var held_item: String = ""

func _ready() -> void:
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

func _physics_process(_delta: float) -> void:
	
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
	
	if nearest_station != null:
		nearest_station.interact(self)
	else:
		print("No station nearby...")

func pick_up_item(item_name: String):
	if held_item != "":
		print("Your hands are full! Carrying: ", held_item)
		return
	held_item = item_name
	print("Picked up: ", held_item)

func consume_item():
	held_item = ""

@rpc("authority", "call_remote", 'unreliable')
func sync_position(new_position: Vector2):
	if not is_multiplayer_authority():
		global_position = new_position
