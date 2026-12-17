extends CharacterBody2D

signal player_touched
signal killed

const SPEED := 400.0               
const JUMP_VELOCITY := -500.0     
const JUMP_SPEED := 400.0
const STOP_DISTANCE := 10.0
const LOOKAHEAD := 150.0
const FLOOR_CHECK_DEPTH := 100.0
const STOMP_BOUNCE := -350.0

var direction := -1
var dead := false
var active := false
var player: Node2D

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hitbox: Area2D = $Hitbox
@onready var screen_notifier: VisibleOnScreenNotifier2D = $ScreenNotifier
@onready var body_shape: CollisionShape2D = $Collision

var floor_check := RayCast2D.new()


func _ready() -> void:
	set_collision_layer_value(1, false)
	set_collision_layer_value(2, true)
	
	screen_notifier.screen_entered.connect(_on_screen_entered)
	animated_sprite.animation_finished.connect(_on_animation_finished)
	
	floor_check.target_position = Vector2(0, FLOOR_CHECK_DEPTH)
	add_child(floor_check)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	elif not active:
		velocity.x = 0.0
	else:
		_chase_player()
		
	move_and_slide()
	_check_player_contact()
	

func _chase_player() -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("player")
		velocity.x = 0.0
		return

	var dx := player.global_position.x - global_position.x
	if absf(dx) > STOP_DISTANCE:
		direction = signf(dx)
	animated_sprite.flip_h = direction < 0

	floor_check.position.x = direction * LOOKAHEAD
	floor_check.force_raycast_update()

	if floor_check.is_colliding():
		velocity.x = direction * SPEED
	else:
		velocity.x = direction * JUMP_SPEED
		velocity.y = JUMP_VELOCITY


func _on_screen_entered() -> void:
	active = true
	animated_sprite.play("run")


func _check_player_contact() -> void:
	if dead:
		return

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
	killed.emit()
		

func _on_animation_finished() -> void:
	if animated_sprite.animation == "death":
		queue_free()
		
