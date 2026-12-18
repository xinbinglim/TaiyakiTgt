extends Area2D

func _ready() -> void:
	add_to_group("interactable")

func interact(player: Node):
	player.pick_up_item("Flour")
