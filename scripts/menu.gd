extends Control

@onready var timer = $Timer
@onready var Sakuraanimation = $SakuraAnimation

func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_timer_timeout() -> void:
	timer.start(randi_range(3, 5))
	Sakuraanimation.play("default")
	Sakuraanimation.sprite_frames.set_animation_speed("default", randi_range(4, 6))
