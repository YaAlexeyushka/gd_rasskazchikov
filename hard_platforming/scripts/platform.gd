class_name RunPlatform
extends AnimatableBody2D

const HEIGHT := 32.0
const MOVING_TILES := Rect2(0, 128, 48, 48)

var width := 144.0
var travel := Vector2.ZERO
var motion_speed := 0.0
var phase := 0.0

@onready var origin := position
@onready var surface: NinePatchRect = $Surface
@onready var hitbox: CollisionShape2D = $Hitbox


func _ready() -> void:
	surface.position.x = -width * 0.5
	surface.size = Vector2(width, HEIGHT)
	var rectangle: RectangleShape2D = hitbox.shape
	rectangle.size = Vector2(width, HEIGHT)
	if travel == Vector2.ZERO:
		set_physics_process(false)
	else:
		surface.region_rect = MOVING_TILES
		position = origin + travel * sin(phase)


func _physics_process(delta: float) -> void:
	phase = fposmod(phase + motion_speed * delta, TAU)
	position = origin + travel * sin(phase)


func right_edge() -> float:
	return origin.x + width * 0.5
