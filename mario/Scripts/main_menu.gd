extends Control


const GAME_SCENE := "res://Scenes/level.tscn"

@onready var main_box: VBoxContainer = $CenterContainer/MainBox
@onready var play_button: Button = $CenterContainer/MainBox/PlayButton
@onready var settings_button: Button = $CenterContainer/MainBox/SettingsButton
@onready var quit_button: Button = $CenterContainer/MainBox/QuitButton

@onready var settings_box: VBoxContainer = $CenterContainer/SettingsBox
@onready var volume_slider: HSlider = $CenterContainer/SettingsBox/Volume/VolumeSlider
@onready var back_button_settings: Button = $CenterContainer/SettingsBox/BackButton


func _ready() -> void:
	MusicPlayer.volume_db = linear_to_db(0.1)
	volume_slider.value = db_to_linear(MusicPlayer.volume_db)
	volume_slider.value_changed.connect(_on_volume_changed)
	
	play_button.pressed.connect(start_game)
	settings_button.pressed.connect(show_settings)
	
	quit_button.pressed.connect(get_tree().quit)
	back_button_settings.pressed.connect(show_main)
	
	show_main()


func show_main() -> void:
	settings_box.hide()
	main_box.show()
	play_button.grab_focus()
		
	
func show_settings() -> void:
	main_box.hide()
	settings_box.show()
	back_button_settings.grab_focus()
	

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and (settings_box.visible):
		show_main()


func start_game() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)


func _on_volume_changed(value: float) -> void:
	MusicPlayer.volume_db = linear_to_db(value)
	
