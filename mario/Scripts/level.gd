extends Node2D

const PAUSE_SCENE := preload("res://Scenes/Pause.tscn")
const GAME_OVER_SCENE := preload("res://Scenes/GameOver.tscn")

var game_over := false
var score := 0

@onready var floor_generator : Node2D = $FloorGenerator
@onready var player: CharacterBody2D = $Player
@onready var health_label : Label = $UI/HealthLabel
@onready var score_label : Label = $UI/ScoreLabel


func _ready() -> void:
	floor_generator.player_hit.connect(player.hit_by_lava)
	floor_generator.player_damaged.connect(player.take_damage)
	floor_generator.heart_collected.connect(player.heal)
	player.health_changed.connect(_on_health_changed)
	player.died.connect(_on_player_died)
	floor_generator.coin_collected.connect(_on_coin_collected)
	floor_generator.lizard_killed.connect(_on_lizard_killed)
	
	_on_health_changed(player.health)
	

func _on_health_changed(health: int) -> void:
	health_label.text = "Здоровье: %d" % health

func _on_coin_collected() -> void:
	score += 25
	score_label.text = "Счёт: %d" % score
	
func _on_lizard_killed() -> void:
	score += 100
	score_label.text = "Счёт: %d" % score


func _on_player_died() -> void:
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
		
