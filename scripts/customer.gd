extends Area2D

signal order_completed(points: int)

@onready var order_sign: AnimatedSprite2D = $OrderItem
var order_item := "taiyaki"
var served := false

func _ready() -> void:
	add_to_group("interactable")
	order_sign.play(order_item)
	print("order updated!")
	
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
	if served:
		order_sign.play("heart")
	else:
		order_sign.play(order_item)

func walk_to(target_position: Vector2):
	var tween = create_tween()
	tween.tween_property(self, 'position', target_position, 1.0)

@rpc("authority", "call_local", "reliable")
func leave_shop(exit_position: Vector2):
	var tween = create_tween()
	tween.tween_interval(1.0)
	tween.tween_property(self, "position", exit_position, 1.0)
	tween.tween_callback(queue_free)
