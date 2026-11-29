extends Area2D

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var flames: Area2D = $Flames
@onready var sparks: CPUParticles2D = $Sparks
@onready var burn_timer: Timer = $BurnTimer
@onready var flame_sound: AudioStreamPlayer2D = $FlameSound
@onready var hit_sound: AudioStreamPlayer2D = $HitSound


func _ready() -> void:
	body_entered.connect(_on_plate_body_entered)
	flames.body_entered.connect(_on_flames_body_entered)
	burn_timer.timeout.connect(_extinguish)


func _on_plate_body_entered(body: Node2D) -> void:
	var player := body as PhysicsDude
	if player == null:
		return
	if burn_timer.is_stopped():
		_ignite()
	_push_player(player)


func _on_flames_body_entered(body: Node2D) -> void:
	var player := body as PhysicsDude
	if player != null and not burn_timer.is_stopped():
		_push_player(player)


func _ignite() -> void:
	burn_timer.start()
	sprite.play(&"burn")
	sparks.emitting = true
	flames.set_deferred("monitoring", true)
	flame_sound.play()


func _extinguish() -> void:
	sprite.play(&"off")
	sparks.emitting = false
	flames.set_deferred("monitoring", false)
	flame_sound.stop()


func _push_player(player: PhysicsDude) -> void:
	if player.knock_back_from(global_position.x):
		hit_sound.play()
