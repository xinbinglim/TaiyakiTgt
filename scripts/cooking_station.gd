extends Area2D

var is_cooking := false
var is_ready := false

var flash_tween: Tween
var original_modulate: Color

func _ready() -> void:
	add_to_group("interactable")
	original_modulate = modulate
	
func interact(player: Node):
	flash.rpc()
	if is_ready:
		if player.held_item == "":
			player.pick_up_item("taiyaki")
			is_ready = false
			rpc("sync_state", is_cooking, is_ready)
			print("Taiyaki collected!")
		else:
			print("Your hands are full!")
		return
	if is_cooking:
		print("Still cooking...")
		return
	if player.held_item == "batter":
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
	
@rpc("authority", "call_local", "reliable")
func flash():
	if flash_tween and flash_tween.is_running():
		flash_tween.kill()
	flash_tween = create_tween()
	flash_tween.tween_property(
		self, "modulate", Color(1.0, 0.85, 0.35), 0.08
	)
	flash_tween.tween_property(
		self, "modulate", original_modulate, 0.2
	)
