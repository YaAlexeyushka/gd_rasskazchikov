extends CharacterBody2D

signal player_touched

const SPEED := 50.0
const PATROL_DISTANCE := 60.0     
const STOMP_BOUNCE := -350.0      

var direction := 1.0              
var dead := false
var left_bound := 0.0
var right_bound := 0.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var body_shape: CollisionShape2D = $Collision
@onready var hitbox: Area2D = $Hitbox


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	
	set_collision_layer_value(1, false)
	set_collision_layer_value(2, true)

	animated_sprite.animation_finished.connect(_on_animation_finished)

	left_bound = global_position.x - PATROL_DISTANCE
	right_bound = global_position.x + PATROL_DISTANCE

	if randf() < 0.5:
		direction = -1.0

	animated_sprite.play("run")


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
		velocity.x = 0.0
	else:
		velocity.x = direction * SPEED

	move_and_slide()

	if global_position.x <= left_bound:
		direction = 1.0
	elif global_position.x >= right_bound:
		direction = -1.0
	elif is_on_wall():
		direction *= -1.0

	animated_sprite.flip_h = direction < 0

	_check_player_contact()


func _check_player_contact() -> void:
	for body in hitbox.get_overlapping_bodies():
		if body.is_in_group("player"):
			_handle_contact(body)
			return


func _handle_contact(body: Node2D) -> void:
	var player_body := body as CharacterBody2D

	var from_above := (
		player_body.velocity.y > 0.0
		and not player_body.is_on_floor()
		and player_body.global_position.y < global_position.y
	)

	if from_above:
		player_body.velocity.y = STOMP_BOUNCE
		_die()
	else:
		player_touched.emit()


func _die() -> void:
	dead = true
	velocity = Vector2.ZERO

	body_shape.set_deferred("disabled", true)
	hitbox.set_deferred("monitoring", false)
	set_physics_process(false)

	animated_sprite.play("death")


func _on_animation_finished() -> void:
	if animated_sprite.animation == "death":
		queue_free()
		
		
		
