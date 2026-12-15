extends Node2D

signal player_hit
signal obstacle_passed

const ROOM_PATH := "res://Assets/backgrounds/castle_rooms/room%d.png"  
const ROOM_COUNT := 10

const LAMP_PATH := "res://Assets/backgrounds/lamps/lamp%d.png"
const LAMP_COUNT := 13
const LAMP_MIN_Y := -250.0
const LAMP_MAX_Y := -180.0
const LAMP_SCALE := 0.8
const LAMP_HITBOX := Vector2(0.6, 0.7)

const OBSTACLE_PATH := "res://Assets/backgrounds/obstacles/obstacle%d.png"
const OBSTACLE_COUNT := 10
const OBSTACLE_MIN_Y := 100
const OBSTACLE_MAX_Y := 400
const OBSTACLE_SCALE := 0.8
const OBSTACLE_OFFSET := 95
const OBSTACLE_HITBOX := Vector2(0.5, 0.8)

const SPAWN_MIN := 2.0   
const SPAWN_MAX := 4.0
const MAX_SPEED := 1200.0

const SHADOW_PADDING := 300.0
const SHADOW_ALPHA := 0.8
var shadows: Node2D
var shadow_texture: GradientTexture2D

var room_textures: Array[Texture2D] = []
var lamp_textures: Array[Texture2D] = [] 
var obstacle_textures: Array[Texture2D] = [] 

var sprite_a: Sprite2D
var sprite_b: Sprite2D

var props: Node2D
var spawn_timer: Timer
var SPEED := 500.0

@onready var params := GameSettings.get_params()
@onready var scroll_scale : float = params["speed_scale"]
@onready var is_endless : bool = GameSettings.is_endless


func _ready() -> void:
	room_textures = load_textures(ROOM_PATH, ROOM_COUNT)
	lamp_textures = load_textures(LAMP_PATH, LAMP_COUNT)
	obstacle_textures = load_textures(OBSTACLE_PATH, OBSTACLE_COUNT)
	
	sprite_a = create_sprite(0)
	sprite_b = create_sprite(sprite_a.texture.get_width())
	
	shadow_texture = make_shadow_texture()
	shadows = Node2D.new()
	shadows.name = "Shadows"
	add_child(shadows)
	
	props = Node2D.new()
	props.name = "Props"
	add_child(props)
	spawn_timer = Timer.new()
	spawn_timer.one_shot = true
	spawn_timer.timeout.connect(_on_spawn_timer_timeout)
	add_child(spawn_timer)
	spawn_timer.start(randf_range(SPAWN_MIN, SPAWN_MAX))


func _process(delta: float) -> void:
	sprite_a.position.x -= SPEED * delta * scroll_scale
	sprite_b.position.x -= SPEED * delta * scroll_scale
	props.position.x -= SPEED * delta * scroll_scale
	shadows.position.x -= SPEED * delta * scroll_scale
	cleanup_props()
	
	var sprite_a_width := sprite_a.texture.get_width()
	var sprite_b_width := sprite_b.texture.get_width()
	
	if sprite_a.position.x + sprite_a_width <= 0:
		sprite_a.texture = room_textures.pick_random()
		sprite_a.position.x = sprite_b.position.x + sprite_b_width
	if sprite_b.position.x + sprite_b_width <= 0:
		sprite_b.texture = room_textures.pick_random()
		sprite_b.position.x = sprite_a.position.x + sprite_a_width
		
	if is_endless:	
		SPEED = minf(SPEED + 10.0 * delta, MAX_SPEED)
	

func make_shadow_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(0, 0, 0, SHADOW_ALPHA), Color(0, 0, 0, 0)])
	gradient.offsets = PackedFloat32Array([0.0, 1.0])

	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	return tex


func load_textures(path_template: String, count: int) -> Array[Texture2D]:
	var result: Array[Texture2D] = []
	for i in range(count):
		var path := path_template % i
		var tex := load(path) as Texture2D
		result.append(tex)
	return result


func create_sprite(x: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = room_textures.pick_random()
	sprite.position = Vector2(x, 0)
	sprite.centered = false
	add_child(sprite)
	return sprite


func create_prop(tex: Texture2D, tex_scale: float, hitbox_scale: Vector2, x: float, y: float) -> Area2D:
	var size := tex.get_size() * tex_scale

	var prop := Area2D.new()
	prop.set_meta("width", size.x)

	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.centered = false
	sprite.scale = Vector2(tex_scale, tex_scale)
	prop.body_entered.connect(_on_prop_body_entered)
	
	var shadow := Sprite2D.new()
	shadow.texture = shadow_texture
	shadow.centered = false
	var shadow_size := size + Vector2(SHADOW_PADDING, SHADOW_PADDING) * 2.0
	shadow.scale = shadow_size / 256.0
	shadows.add_child(shadow)
	shadow.global_position = Vector2(x, y+50) - Vector2(SHADOW_PADDING, SHADOW_PADDING)
	prop.set_meta("shadow", shadow)
	
	prop.add_child(sprite)

	var shape := RectangleShape2D.new()
	shape.size = size * hitbox_scale
	var hitbox := CollisionShape2D.new()
	hitbox.shape = shape
	hitbox.position = size / 2.0
	prop.add_child(hitbox)

	props.add_child(prop)
	prop.global_position = Vector2(x, y)
	return prop


func cleanup_props() -> void:
	for prop in props.get_children():
		var node:= prop as Node2D
		var w: float = node.get_meta("width") 
		if node.global_position.x + w + SHADOW_PADDING <= 0:
			if prop.get_meta("scorable"):
				obstacle_passed.emit()
			var shadow = node.get_meta("shadow")
			if is_instance_valid(shadow):
				shadow.queue_free()
			node.queue_free()


func spawn_lamp() -> void:
	var x := get_viewport_rect().size.x + + SHADOW_PADDING
	var prop := create_prop(lamp_textures.pick_random(), LAMP_SCALE, LAMP_HITBOX, x, randf_range(LAMP_MIN_Y, LAMP_MAX_Y))
	prop.set_meta("scorable", false)
	

func spawn_obstacle() -> void:
	var tex: Texture2D = obstacle_textures.pick_random()
	var height := tex.get_height() * OBSTACLE_SCALE
	var y := get_viewport_rect().size.y - height + randf_range(OBSTACLE_MIN_Y, OBSTACLE_MAX_Y)
	var x := get_viewport_rect().size.x + OBSTACLE_OFFSET + SHADOW_PADDING
	var prop := create_prop(tex, OBSTACLE_SCALE, OBSTACLE_HITBOX, x, y) 
	prop.set_meta("scorable", true)


func _on_spawn_timer_timeout() -> void:
	spawn_lamp()
	spawn_obstacle()
	spawn_timer.start(randf_range(SPAWN_MIN, SPAWN_MAX))
	
	
func _on_prop_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_hit.emit()
