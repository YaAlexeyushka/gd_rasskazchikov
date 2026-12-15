extends CanvasLayer

const MENU_SCENE := "res://Scenes/MainMenu.tscn"

@onready var restart_button: Button = $Center/Box/RestartButton
@onready var menu_button: Button = $Center/Box/MenuButton
@onready var resume_button: Button = $Center/Box/ResumeButton


func _ready() -> void:
	resume_button.pressed.connect(_on_resume_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	menu_button.pressed.connect(_on_menu_pressed)
	restart_button.grab_focus() 


func _on_restart_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)
	

func _on_resume_pressed() -> void:
	get_tree().paused = false
	queue_free()
	


	
	
	
