extends CharacterBody2D

@export var move_speed: float = 180.0
@onready var interaction_area: Area2D = $InteractionArea

var held_item: String = ""

func _physics_process(_delta: float) -> void:
	var direction := Input.get_vector(
		"move_left",
		"move_right",
		"move_up",
        "move_down"
	)

	velocity = direction * move_speed
	move_and_slide()
	
	if Input.is_action_just_pressed("Interact"):
		try_interact()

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
