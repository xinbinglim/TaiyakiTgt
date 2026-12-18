extends Area2D

signal order_completed(points: int)

var order_item := "Taiyaki"
var served := false

func _ready() -> void:
	add_to_group("interactable")
	
func interact(player: Node):
	if served:
		print("This customer has already been served!")
		return
	if player.held_item == order_item:
		player.consume_item()
		served = true
		rpc("sync_served", true)
		print("Order completed! + 10 coins")
		order_completed.emit(10)
	else:
		print("Customer wants: ", order_item)

@rpc("authority", "call_local", "reliable")
func sync_served(value: bool):
	served = value
