extends Area2D

func _ready() -> void:
	add_to_group("interactable")

func interact(player:Node):
	if player.held_item.is_empty():
		print("Nothing to throw away!")
		return
	
	print("Threw away: ", player.held_item)
	player.consume_item()
