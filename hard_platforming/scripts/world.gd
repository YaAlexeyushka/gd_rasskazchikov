extends Node2D

const PLATFORM_SCENE := preload("res://scenes/platform.tscn")
const FRUIT_SCENE := preload("res://scenes/finish_fruit.tscn")

const MAX_HEALTH := 3
const START_WIDTH := 384.0
const START_TOP := 502.0
const PLAYER_START := Vector2(163, START_TOP - 34.0)
const CAMERA_START := Vector2(576, 324)
const FALL_Y := 724.0
const LOOK_AHEAD := 1640.0
const KEEP_BEHIND := 1460.0
const FRUIT_INTERVAL := 6
const DISTANCE_PER_TIER := 920.0
const MAX_DIFFICULTY := 8

var health := MAX_HEALTH
var run_distance := 0.0
var finishes := 0
var furthest_x := PLAYER_START.x
var next_edge := START_WIDTH
var last_top := START_TOP
var platform_number := 0
var route_reset_pending := false
var platforms: Array[RunPlatform] = []
var random := RandomNumberGenerator.new()

@onready var player: PlatformRunner = $Player
@onready var platform_root: Node2D = $Platforms
@onready var camera: Camera2D = $Camera2D
@onready var hud: PlatformingHUD = $HUD
@onready var fall_sound: AudioStreamPlayer = $FallSound


func _ready() -> void:
	hud.restart_requested.connect(_restart_run)
	_restart_run()


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
		_restart_run()
		return
	if health == 0 or route_reset_pending:
		return
	if player.position.y > FALL_Y:
		_lose_life()
		return

	_track_distance()
	_extend_route()
	_remove_passed_platforms()
	camera.position.x = maxf(CAMERA_START.x, player.position.x + 160.0)
	_update_hud()


func _extend_route() -> void:
	while next_edge < player.position.x + LOOK_AHEAD:
		_add_next_platform()


func _add_next_platform() -> void:
	platform_number += 1
	var ahead := maxf(0.0, next_edge - furthest_x)
	var difficulty := _difficulty_at(run_distance + ahead)
	var rate := float(difficulty - 1) / float(MAX_DIFFICULTY - 1)
	var gap := lerpf(68.0, 150.0, rate) + random.randf_range(-12.0, 12.0)
	var width := lerpf(160.0, 88.0, rate) + random.randf_range(-12.0, 12.0)
	var top := clampf(last_top + random.randf_range(-44.0, 32.0), 350.0, 491.0)
	var is_finish := platform_number % FRUIT_INTERVAL == 0
	if is_finish:
		width = 184.0

	var travel := Vector2.ZERO
	if not is_finish and (platform_number % 3 != 0 or difficulty >= 5):
		var amplitude := lerpf(24.0, 49.0, rate)
		if platform_number % 2 == 0:
			travel.x = amplitude * 0.65
		else:
			travel.y = amplitude

	var center := Vector2(next_edge + gap + width * 0.5, top)
	var platform := _add_platform(center, width, travel, lerpf(1.65, 3.5, rate))
	if is_finish:
		var fruit: Area2D = FRUIT_SCENE.instantiate()
		platform.add_child(fruit)
		fruit.body_entered.connect(_on_fruit_entered)
	next_edge = center.x + width * 0.5
	last_top = top


func _add_platform(center: Vector2, width: float, travel: Vector2, speed: float) -> RunPlatform:
	var platform: RunPlatform = PLATFORM_SCENE.instantiate()
	platform.position = center
	platform.width = width
	platform.travel = travel
	platform.motion_speed = speed
	platform.phase = random.randf_range(0.0, TAU)
	platform_root.add_child(platform)
	platforms.append(platform)
	return platform


func _remove_passed_platforms() -> void:
	var cutoff := player.position.x - KEEP_BEHIND
	while not platforms.is_empty() and platforms[0].right_edge() < cutoff:
		var platform: RunPlatform = platforms.pop_front()
		platform.queue_free()


func _track_distance() -> void:
	if player.position.x > furthest_x:
		run_distance += player.position.x - furthest_x
		furthest_x = player.position.x


func _difficulty_at(distance: float) -> int:
	return mini(1 + floori(distance / DISTANCE_PER_TIER), MAX_DIFFICULTY)


func _start_route() -> void:
	for platform in platforms:
		platform_root.remove_child(platform)
		platform.queue_free()
	platforms.clear()
	platform_number = 0
	next_edge = START_WIDTH
	last_top = START_TOP
	furthest_x = PLAYER_START.x
	player.reset_at(PLAYER_START)
	camera.position = CAMERA_START
	camera.reset_smoothing()
	camera.force_update_scroll()
	_add_platform(Vector2(START_WIDTH * 0.5, START_TOP), START_WIDTH, Vector2.ZERO, 0.0)
	_extend_route()
	route_reset_pending = false


func _lose_life() -> void:
	health -= 1
	fall_sound.play()
	if health > 0:
		_start_route()
		hud.show_notice("Падение · −1 жизнь")
	else:
		player.set_physics_process(false)
		hud.show_game_over(_distance_in_meters(), finishes)
	_update_hud()


func _on_fruit_entered(body: Node2D) -> void:
	if body == player and not route_reset_pending and health > 0:
		route_reset_pending = true
		_complete_route.call_deferred()


func _complete_route() -> void:
	if not route_reset_pending:
		return
	_track_distance()
	finishes += 1
	_start_route()
	hud.show_notice("Финиш! Снова к началу")
	_update_hud()


func _restart_run() -> void:
	health = MAX_HEALTH
	run_distance = 0.0
	finishes = 0
	random.seed = 2026
	player.set_physics_process(true)
	hud.hide_overlays()
	_start_route()
	_update_hud()


func _distance_in_meters() -> int:
	return floori(run_distance / 16.0)


func _update_hud() -> void:
	hud.display_stats(health, _distance_in_meters(), _difficulty_at(run_distance), finishes)
