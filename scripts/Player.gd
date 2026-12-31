extends CharacterBody2D

@export var move_speed: float = 150.0
@export var run_speed: float = 200.0
@onready var interaction_area: Area2D = $InteractionArea
@onready var character_sprite: AnimatedSprite2D = $Sprite
@onready var name_label: Label = $NameLabel
@onready var interact_label: Label = $InteractLabel

var sync_timer := 0.0
var held_item: String = ""
var target_position: Vector2
var last_facing := "down"
var is_interacting := false

func _ready() -> void:
	character_sprite.animation_finished.connect(on_animation_finished)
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
	else:
		interact_label.visible = interaction_area.get_overlapping_areas().any(
			func(area): return area.is_in_group("interactable")
		)

func _physics_process(delta: float) -> void:
	if get_viewport().gui_get_focus_owner() is LineEdit:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	if not is_multiplayer_authority():
		return
	if is_interacting:
		velocity = Vector2.ZERO
		move_and_slide()
		return
		
	var direction := Input.get_vector(
		"move_left",
		"move_right",
		"move_up",
        "move_down"
	)
	if Input.is_action_just_pressed("interact"):
		if get_viewport().gui_get_focus_owner() is LineEdit:
			return
		if try_interact():
			is_interacting = true
			play_character_animation("interact")
			velocity = Vector2.ZERO
			move_and_slide()
			return
		
	var is_running := Input.is_key_pressed(KEY_SHIFT)

	if direction != Vector2.ZERO:
		update_facing(direction)
		if is_running:
			play_character_animation("run")
		else:
			play_character_animation("walk")
	else:
		play_character_animation("idle")
		
	velocity = direction * (run_speed if is_running else move_speed)
	move_and_slide()
	
	sync_timer += delta
	if sync_timer >= 0.015:
		sync_timer = 0.0
		if multiplayer.has_multiplayer_peer() and multiplayer.get_peers().size() > 0:
			rpc("sync_position", global_position)
	
func try_interact() -> bool:
	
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
		return false
	if multiplayer.is_server():
		nearest_station.interact(self)
	else:
		request_interaction.rpc_id(1, nearest_station.get_path())
	return true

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
	update_held_item_icon(item_name)
	print("Picked up: ", held_item)

func consume_item():
	if not multiplayer.is_server():
		return
	held_item = ""
	rpc("sync_held_item", held_item)
	update_held_item_icon(held_item)

@rpc("any_peer", "call_local", 'reliable')
func sync_held_item(item_name: String):
	var sender_id := multiplayer.get_remote_sender_id()
	if sender_id != 0 and sender_id != 1:
		return
	held_item = item_name
	update_held_item_icon(item_name)


@rpc("authority", "call_remote", 'reliable')
func sync_position(new_position: Vector2):
	if not is_multiplayer_authority():
		target_position = new_position

func update_facing(direction: Vector2):
	if abs(direction.x) < 0.35:
		last_facing="up" if direction.y < 0 else "down"
	elif abs(direction.y) < 0.35:
		last_facing = "right"
	else:
		last_facing = "up_right" if direction.y < 0 else 'down_right'
	
	character_sprite.flip_h = direction.x < 0

func play_character_animation(action: String):
	var animation_name := action + '_' + last_facing
	
	if character_sprite.animation == animation_name and character_sprite.is_playing():
		return
	
	if not character_sprite.sprite_frames.has_animation(animation_name):
		print("Missing animation: ", animation_name)
		return
	
	character_sprite.play(animation_name)
	if multiplayer.has_multiplayer_peer() and multiplayer.get_peers().size() > 0:
		rpc("sync_character_animation", animation_name, character_sprite.flip_h)
	

@rpc("authority", "call_remote", "reliable")
func sync_character_animation(animation_name: String, flip: bool):
	character_sprite.flip_h = flip
	character_sprite.play(animation_name)

func on_animation_finished():
	if character_sprite.animation.begins_with("interact_"):
		is_interacting = false


func update_held_item_icon(item: String):
	print("Updating held item icon: ", item)
	print("Available animations: ", $HeldItemIcon.sprite_frames.get_animation_names())
	
	if item.is_empty():
		$HeldItemIcon.hide()
		return
	if $HeldItemIcon.sprite_frames.has_animation(item):
		$HeldItemIcon.play(item)
		$HeldItemIcon.show()
	else:
		$HeldItemIcon.hide()
		
func set_player_name(player_name: String):
	name_label.text = player_name
	name_label.show()
