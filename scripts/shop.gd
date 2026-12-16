extends Node2D

var coins := 0

@onready var customer = $Customer
@onready var score_label: Label = $CanvasLayer/ScoreLabel

func _ready() -> void:
	customer.order_completed.connect(on_order_completed)
	update_score()

func on_order_completed(points: int):
	coins += points
	update_score()

func update_score():
	score_label.text = "Coins: " + str(coins)
