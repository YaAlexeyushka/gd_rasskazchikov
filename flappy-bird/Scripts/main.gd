extends Node2D

const GAME_OVER_SCENE := preload("res://Scenes/game_over.tscn")
const WIN_SCENE := preload("res://Scenes/win.tscn")
const PAUSE_SCENE := preload("res://Scenes/pause.tscn")

var game_over := false
var score := 0 

@onready var castle: Node2D = $Castle_rooms
@onready var score_label: Label = $UI/ScoreLabel 
@onready var params := GameSettings.get_params()
@onready var scores_to_win : int = params["scores_to_win"]
@onready var is_endless: bool = GameSettings.is_endless


func _ready() -> void:
	castle.player_hit.connect(_on_player_hit)
	castle.obstacle_passed.connect(_on_obstacle_passed)
	update_score_label()
	
func _on_obstacle_passed() -> void:                        
	if game_over:
		return
	score += 1
	update_score_label()
	
	if score >= scores_to_win and not(is_endless):
		if game_over:
			return
		game_over = true
		get_tree().paused = true
		add_child(WIN_SCENE.instantiate())

func update_score_label() -> void:                        
	score_label.text = "Счёт: %d" % score


func _on_player_hit() -> void:
	if game_over:
		return
	game_over = true
	get_tree().paused = true
	add_child(GAME_OVER_SCENE.instantiate())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not game_over:
		get_viewport().set_input_as_handled()
		get_tree().paused = true
		add_child(PAUSE_SCENE.instantiate())
