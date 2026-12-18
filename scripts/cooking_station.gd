extends Area2D

var is_cooking := false
var is_ready := false

func _ready() -> void:
	add_to_group("interactable")
	
func interact(player: Node):
	if is_ready:
		if player.held_item == "":
			player.pick_up_item("Taiyaki")
			is_ready = false
			rpc("sync_state", is_cooking, is_ready)
			print("Taiyaki collected!")
		else:
			print("Your hands are full!")
		return
	if is_cooking:
		print("Still cooking...")
		return
	if player.held_item == "Batter":
		player.consume_item()
		is_cooking = true
		rpc("sync_state", is_cooking, is_ready)
		print("Taiyaki is cooking!")
		
		await get_tree().create_timer(4.0).timeout
		
		is_cooking = false
		is_ready = true
		rpc("sync_state", is_cooking, is_ready)
		print("Taiyaki is ready!")
	else:
		print("You need batter!")

@rpc("authority", "call_local", "reliable")
func sync_state(cooking: bool, ready: bool):
	is_cooking = cooking
	is_ready = ready
	
