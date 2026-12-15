extends CharacterBody2D

const JUMP_VELOCITY = -800.0
const GRAVITY = 1000
const MAX_FALL_SPEED = 1000
var anim: AnimatedSprite2D

func _ready():
	anim = $AnimatedSprite2D
	add_to_group("player")
	
	
func _physics_process(delta: float) -> void:
	velocity.y += GRAVITY * delta
	velocity.y = min(velocity.y, MAX_FALL_SPEED)
	
	if Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VELOCITY 
		anim.stop()
		anim.play('jump')

	var target = deg_to_rad(clamp(velocity.y * 0.08, -25.0, 25.0))
	anim.rotation = lerp_angle(anim.rotation, target, 10.0 * delta)
	
	move_and_slide()
	
	position.y = clamp(position.y, -100, 1500)
