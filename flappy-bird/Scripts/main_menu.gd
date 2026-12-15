extends Control

const GAME_SCENE := "res://Scenes/main.tscn"

@onready var main_box: VBoxContainer = $CenterContainer/MainBox
@onready var play_button: Button = $CenterContainer/MainBox/PlayButton
@onready var settings_button: Button = $CenterContainer/MainBox/SettingsButton
@onready var quit_button: Button = $CenterContainer/MainBox/QuitButton

@onready var difficulty_box: VBoxContainer = $CenterContainer/DifficultyBox
@onready var easy_button: Button = $CenterContainer/DifficultyBox/EasyButton
@onready var normal_button: Button = $CenterContainer/DifficultyBox/NormalButton
@onready var hard_button: Button = $CenterContainer/DifficultyBox/HardButton
@onready var endless_button: Button = $CenterContainer/DifficultyBox/EndlessButton
@onready var back_button: Button = $CenterContainer/DifficultyBox/BackButton

@onready var settings_box: VBoxContainer = $CenterContainer/SettingsBox
@onready var volume_slider: HSlider = $CenterContainer/SettingsBox/Volume/VolumeSlider
@onready var back_button_settings: Button = $CenterContainer/SettingsBox/BackButton


func _ready() -> void:
	volume_slider.value = db_to_linear(MusicPlayer.volume_db)
	volume_slider.value_changed.connect(_on_volume_changed)
	
	play_button.pressed.connect(show_difficulty)
	settings_button.pressed.connect(show_settings)
	quit_button.pressed.connect(get_tree().quit)
	back_button.pressed.connect(show_main)
	back_button_settings.pressed.connect(show_main)
	easy_button.pressed.connect(_on_difficulty_chosen.bind("easy", false))
	normal_button.pressed.connect(_on_difficulty_chosen.bind("normal", false))
	hard_button.pressed.connect(_on_difficulty_chosen.bind("hard", false))
	endless_button.pressed.connect(_on_difficulty_chosen.bind("easy", true))
	
	show_main()


func show_main() -> void:
	difficulty_box.hide()
	settings_box.hide()
	main_box.show()
	play_button.grab_focus()
	
	
func show_difficulty() -> void:
	main_box.hide()
	difficulty_box.show()
	normal_button.grab_focus()
	
	
func show_settings() -> void:
	main_box.hide()
	settings_box.show()
	back_button_settings.grab_focus()


func _on_difficulty_chosen(difficulty: String, is_endless: bool) -> void:
	GameSettings.difficulty = difficulty
	GameSettings.is_endless = is_endless
	get_tree().change_scene_to_file(GAME_SCENE)
	

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and (difficulty_box.visible or settings_box.visible):
		show_main()
		
		
func _on_volume_changed(value: float) -> void:
	MusicPlayer.volume_db = linear_to_db(value)
	
		
