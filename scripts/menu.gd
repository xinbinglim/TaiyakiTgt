extends Control

@onready var timer = $Timer
@onready var Sakuraanimation = $SakuraAnimation
@onready var settings_panel: PanelContainer = $SettingsPanel
@onready var settings_button: Button = $MenuButtons/SettingsButton
@onready var back_button: Button = $SettingsPanel/VBoxContainer/BackButton
@onready var music_volume: HSlider = $SettingsPanel/VBoxContainer/MusicVolume
@onready var name_input: LineEdit = $MenuButtons/NameInput
@onready var play_button: Button = $MenuButtons/PlayButton
@export var game_scene: PackedScene

func _ready() -> void:
	settings_panel.hide()
	settings_button.pressed.connect(func():
		settings_panel.show())
	back_button.pressed.connect(func():
		settings_panel.hide())
	music_volume.value_changed.connect(on_music_volume_changed)
	play_button.pressed.connect(on_play_pressed)
	NetworkManager.multiplayer.connected_to_server.connect(on_game_connected)
	NetworkManager.multiplayer.connection_failed.connect(on_game_connection_failed)

func on_play_pressed():
	var chosen_name := name_input.text.strip_edges()
	
	if chosen_name.is_empty():
		name_input.placeholder_text = "Please enter your name!"
		name_input.grab_focus()
		return
	NetworkManager.player_name = chosen_name.substr(0, 16)
	
	play_button.disabled = true
	play_button.text = "CONNECTING..."
	
	NetworkManager.join_server(NetworkManager.LOCAL_SERVER_URL)
	
func on_game_connected():
	get_tree().change_scene_to_packed(game_scene)
	
func on_game_connection_failed():
	play_button.disabled = false
	play_button.text = "PLAY"
	

func on_music_volume_changed(value: float):
	var bus_index := AudioServer.get_bus_index("Music")
	if bus_index == -1:
		return
	AudioServer.set_bus_volume_db(
		bus_index,
		linear_to_db(maxf(value / 100.0, 0.001))
	)

func _on_timer_timeout() -> void:
	timer.start(randi_range(3, 5))
	Sakuraanimation.play("default")
	Sakuraanimation.sprite_frames.set_animation_speed("default", randi_range(3, 5))
