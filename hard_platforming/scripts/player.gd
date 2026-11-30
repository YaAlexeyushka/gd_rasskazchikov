class_name PlatformRunner
extends CharacterBody2D

const RUN_SPEED := 300.0
const GRAVITY := 1420.0
const JUMP_SPEED := 535.0
const AIR_JUMP_SPEED := 480.0
const MAX_FALL_SPEED := 980.0

var air_jump_available := true

@onready var sprite: Sprite2D = $Sprite2D
@onready var animation: AnimationPlayer = $Sprite2D/AnimationPlayer
@onready var jump_sound: AudioStreamPlayer = $JumpPlayer


func _physics_process(delta: float) -> void:
	var direction := Input.get_axis("move_left", "move_right")
	velocity.x = direction * RUN_SPEED
	velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)
	if direction != 0.0:
		sprite.flip_h = direction < 0.0

	var grounded := is_on_floor()
	if grounded:
		air_jump_available = true
	if Input.is_action_just_pressed("jump"):
		if grounded:
			_jump(JUMP_SPEED)
		elif air_jump_available:
			air_jump_available = false
			_jump(AIR_JUMP_SPEED)

	move_and_slide()
	if is_on_floor():
		animation.play(&"run" if direction != 0.0 else &"idle")
	elif not air_jump_available and velocity.y < 0.0:
		animation.play(&"double_jump")
	else:
		animation.play(&"jump")


func reset_at(spawn: Vector2) -> void:
	position = spawn
	velocity = Vector2.ZERO
	air_jump_available = true
	sprite.flip_h = false
	animation.play(&"idle")


func _jump(speed: float) -> void:
	velocity.y = -speed
	jump_sound.play()
