extends Area2D

var has_flour := false
var has_egg := false

func _ready() -> void:
	add_to_group("interactable")
	
func interact(player: Node):
	if has_flour and has_egg:
		if player.held_item == "" :
			player.pick_up_item("Batter")
			has_flour = false
			has_egg = false
			print("Batter collected")
			rpc("sync_state", has_flour, has_egg)
		else:
			print("Your hands are full!")
		return
		
	if player.held_item == "Flour" and not has_flour:
		player.consume_item()
		has_flour = true
		print("Flour added!")
	elif player.held_item == "Egg" and not has_egg:
		player.consume_item()
		has_egg = true
		print("Egg added!")
	else:
		print("Need flour and egg!")
	
	rpc("sync_state", has_flour, has_egg)

@rpc("authority", "call_local", "reliable")
func sync_state(flour: bool, egg: bool):
	has_flour = flour
	has_egg = egg
