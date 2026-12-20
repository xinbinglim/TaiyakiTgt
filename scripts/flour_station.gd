extends Area2D

var flash_tween: Tween
var original_modulate: Color

func _ready() -> void:
	add_to_group("interactable")
	original_modulate = modulate

func interact(player: Node):
	player.pick_up_item("flour")
	flash.rpc()
	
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
