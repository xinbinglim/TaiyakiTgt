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
		else:
			print("Your hands are full!")
		return
		
	if player.held_item == "Flour" and not has_flour:
		has_flour = true
		player.consume_item()
		print("Flour added!")
	elif player.held_item == "Egg" and not has_egg:
		has_egg = true
		player.consume_item()
		print("Egg added!")
	else:
		print("Need flour and egg!")
