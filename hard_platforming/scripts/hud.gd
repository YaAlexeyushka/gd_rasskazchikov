class_name PlatformingHUD
extends CanvasLayer

signal restart_requested

const FULL_HEALTH := Color("f7959e")
const LOST_HEALTH := Color("563b57")

@onready var pips: HBoxContainer = %HealthPips
@onready var health_text: Label = %HealthValue
@onready var distance_text: Label = %DistanceValue
@onready var difficulty_text: Label = %DifficultyValue
@onready var finishes_text: Label = %FinishesValue
@onready var notice: PanelContainer = %Notice
@onready var notice_text: Label = %NoticeValue
@onready var notice_timer: Timer = $NoticeTimer
@onready var game_over: ColorRect = %GameOver
@onready var summary: Label = %Summary
@onready var restart_button: Button = %RestartButton


func _ready() -> void:
	notice_timer.timeout.connect(notice.hide)
	restart_button.pressed.connect(restart_requested.emit)


func display_stats(health: int, distance: int, difficulty: int, finishes: int) -> void:
	for index in pips.get_child_count():
		var pip: ColorRect = pips.get_child(index)
		pip.color = FULL_HEALTH if index < health else LOST_HEALTH
	health_text.text = "%d / %d" % [health, pips.get_child_count()]
	distance_text.text = "%d м" % distance
	difficulty_text.text = str(difficulty)
	finishes_text.text = str(finishes)


func show_notice(message: String) -> void:
	notice_text.text = message
	notice.show()
	notice_timer.start()


func show_game_over(distance: int, finishes: int) -> void:
	notice.hide()
	summary.text = "Пройдено %d м · Финишей %d" % [distance, finishes]
	game_over.show()
	restart_button.grab_focus()


func hide_overlays() -> void:
	notice_timer.stop()
	notice.hide()
	game_over.hide()
