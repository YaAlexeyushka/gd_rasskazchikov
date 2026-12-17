extends CharacterBody2D

signal health_changed(current: int)
signal died


const INVINCIBLE_TIME := 1.5
const HURT_BOUNCE := -250.0 
const LAVA_BOUNCE := -600.0

const WALK_SPEED = 300.0
const RUN_SPEED = 500.0
const JUMP_VELOCITY = -400.0

var health := 3
var invincible := false
var is_dead := false

var was_on_floor := true
var is_landing := false
const HALF_WIDTH := 16.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	add_to_group("player")
	animated_sprite.animation_finished.connect(_on_animation_finished)


func _physics_process(delta: float) -> void:

	if not is_on_floor():
		velocity += get_gravity() * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var direction := Input.get_axis("move_left", "move_right")
	var is_running := Input.is_action_pressed("run")
	var current_speed := RUN_SPEED if is_running else WALK_SPEED

	if direction:
		velocity.x = direction * current_speed
	else:
		velocity.x = move_toward(velocity.x, 0, current_speed)

	if direction > 0:
		animated_sprite.flip_h = false
	elif direction < 0:
		animated_sprite.flip_h = true

	move_and_slide()
	
	var camera := get_viewport().get_camera_2d()
	var half_screen := get_viewport_rect().size.x / camera.zoom.x / 2.0
	var left_limit := camera.global_position.x - half_screen + HALF_WIDTH
	if global_position.x < left_limit:
		global_position.x = left_limit
		velocity.x = maxf(velocity.x, 0.0)

	if is_on_floor() and not was_on_floor:
		is_landing = true
	was_on_floor = is_on_floor()

	update_animation(direction, is_running)


func update_animation(direction: float, is_running: bool) -> void:
	
	if not is_on_floor():
		is_landing = false
		if animated_sprite.animation != "jump":
			animated_sprite.play("jump")

	elif is_landing:
		if animated_sprite.animation != "land":
			animated_sprite.play("land")

	elif direction != 0:
		if is_running:
			animated_sprite.play("run")
		else:
			animated_sprite.play("walk")

	else:
		animated_sprite.animation = "walk"
		animated_sprite.stop()


func _on_animation_finished() -> void:
	if animated_sprite.animation == "land":
		is_landing = false
		

func take_damage(amount: int = 1) -> void:
	if invincible or is_dead:
		return

	health -= amount
	health_changed.emit(health)

	if health <= 0:
		die()
		return

	velocity.y = HURT_BOUNCE
	_start_invincibility()


func die() -> void:
	if is_dead:
		return

	is_dead = true
	health = 0
	health_changed.emit(health)
	died.emit()


func _start_invincibility() -> void:
	invincible = true

	var tween := create_tween()
	tween.set_loops(int(INVINCIBLE_TIME / 0.2))
	tween.tween_property(animated_sprite, "modulate:a", 0.3, 0.1)
	tween.tween_property(animated_sprite, "modulate:a", 1.0, 0.1)

	await tween.finished

	animated_sprite.modulate.a = 1.0
	invincible = false
	
	
func heal(amount: int = 1) -> void:
	if is_dead:
		return

	health += amount
	health_changed.emit(health)
	
	
func hit_by_lava() -> void:
	if is_dead:
		return

	take_damage()

	if is_dead:
		return

	velocity.y = LAVA_BOUNCE
