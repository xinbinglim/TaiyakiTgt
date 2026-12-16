extends Area2D

func _ready() -> void:
	add_to_group("interactable")

func interact(player: Node):
	if player.has_method("pick_up_item"):
		player.pick_up_item("Flour")
