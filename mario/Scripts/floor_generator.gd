extends Node2D

signal player_hit
signal player_damaged
signal heart_collected
signal coin_collected
signal lizard_killed

const TILES_PATH := "res://Assets/groundTiles"
const MIN_TILES := 5
const MAX_TILES := 10

const SPAWN_DISTANCE := 4500.0 
const DESPAWN_DISTANCE := 2500.0

const LAVA_TEXTURE : Texture = preload("res://Assets/lava.png")
const LAVA_CHANCE := 0.4
const LAVA_WIDTH := 300.0

const BARRELS_PATH := "res://Assets/Barrels"
const BARREL_CHANCE := 0.3     
const BARREL_MIN_COUNT := 1      
const BARREL_MAX_COUNT := 4      
const BARREL_GAP := 400.0 
const BARREL_SCALE := 0.1
const BONUS_BARREL_CHANCE := 0.3
const BONUS_TOUCH_MARGIN := 4.0

const COIN_TEXTURE : Texture = preload("res://Assets/Bonus/Coin.png")
const COIN_CHANCE := 0.3     
const COIN_MIN_COUNT := 1      
const COIN_MAX_COUNT := 4  
const COIN_GAP := 300.0 
const COIN_SCALE := 0.05

const HEART_PATH : Texture = preload("res://Assets/Bonus/Heart.png")
const HEART_SCALE := 0.05

const LIZARD_SCENE = preload("res://Scenes/Lizard.tscn")
const LIZARD_CHANCE := 0.15
const LIZARD_DROP_HEIGHT := 40.0
const LIZARD_SCALE := 0.5  

const CRAB_SCENE = preload("res://Scenes/Crab.tscn")   
const CRAB_CHANCE := 0.15
const CRAB_SCALE := 0.5
const CRAB_DROP_HEIGHT := 40.0

var tiles_by_type := {}
var tile_size := Vector2.ZERO

var player: Node2D
var floor_type := ""
var cursor_x := 0.0
var previous_was_lava := false
var elements_placed := 0
var barrel_row_end_x := -INF
var barrel_textures: Array[Texture2D] = []


func _ready() -> void:
	load_tiles()
	generate()


func _process(_delta: float) -> void:

	player = get_tree().get_first_node_in_group("player")

	var player_x := to_local(player.global_position).x

	if cursor_x - player_x < SPAWN_DISTANCE:
		_spawn_chunk()
		_remove_old_tiles(player_x)


func load_tiles() -> void:
	tiles_by_type.clear()

	for folder_name in DirAccess.get_directories_at(TILES_PATH):
		var textures := _load_textures_from(TILES_PATH + "/" + folder_name)
		if textures.is_empty():
			continue

		tiles_by_type[folder_name] = textures
		
		if tile_size == Vector2.ZERO:
			tile_size = textures[0].get_size()
			
	barrel_textures = _load_textures_from(BARRELS_PATH)

func _load_textures_from(folder_path: String) -> Array[Texture2D]:
	var textures: Array[Texture2D] = []
	var loaded_names := []

	for file_name in DirAccess.get_files_at(folder_path):
		var clean_name := file_name.trim_suffix(".import")

		if clean_name in loaded_names:
			continue
		loaded_names.append(clean_name)

		var texture := load(folder_path + "/" + clean_name) as Texture2D
		if texture:
			textures.append(texture)

	return textures


func generate() -> void:
	clear()

	cursor_x = -tile_size.x / 2.0
	previous_was_lava = false
	elements_placed = 0
	barrel_row_end_x = -INF

	_spawn_chunk()


func _spawn_chunk() -> void:
	var count := randi_range(MIN_TILES, MAX_TILES)
	var chunk_type: String = tiles_by_type.keys().pick_random()
	
	for i in count:
		var texture: Texture2D = tiles_by_type[chunk_type].pick_random()	
		var can_lava := elements_placed > 4 and not previous_was_lava

		if can_lava and randf() < LAVA_CHANCE:
			previous_was_lava = true
			_spawn_lava(cursor_x)
			cursor_x += LAVA_WIDTH
		else:
			previous_was_lava = false
			_spawn_tile(texture, cursor_x)
			
			var can_barrels := elements_placed > 0 and cursor_x >= barrel_row_end_x
			if can_barrels and randf() < BARREL_CHANCE:
				barrel_row_end_x = _spawn_barrel_row(cursor_x)
			
			if elements_placed > 4:
				var roll := randf()
				if roll < LIZARD_CHANCE:
					_spawn_lizard(cursor_x)
				elif roll < LIZARD_CHANCE + CRAB_CHANCE:
					_spawn_crab(cursor_x)
			
			cursor_x += tile_size.x
	
		elements_placed += 1
	
		if randf() < COIN_CHANCE:
			_spawn_coin_row(cursor_x)
	

func _spawn_crab(left_x: float) -> void:
	var crab := CRAB_SCENE.instantiate()

	crab.scale = Vector2(CRAB_SCALE, CRAB_SCALE)

	var tile_top := -200.0 - tile_size.y / 2.0
	crab.position = Vector2(
		left_x + tile_size.x / 2.0,
		tile_top - CRAB_DROP_HEIGHT * CRAB_SCALE
	)

	crab.player_touched.connect(_on_enemy_touched)
	add_child(crab)


func _spawn_coin_row(left_x: float) -> void:
	var count := randi_range(COIN_MIN_COUNT, COIN_MAX_COUNT)

	var bottom_y := -tile_size.y / 2.0 - COIN_GAP
	var x := left_x
	var texture := COIN_TEXTURE as Texture2D
	var size := texture.get_size() * COIN_SCALE

	for i in count:
		var coin := Area2D.new()
		coin.scale = Vector2(COIN_SCALE, COIN_SCALE)
		coin.position = Vector2(x + size.x / 2.0, bottom_y - size.y / 2.0)

		_add_sprite_and_shape(coin, texture, texture.get_size())
		coin.body_entered.connect(_on_coin_touched.bind(coin))
		
		add_child(coin)
		
		var tween := coin.create_tween().set_loops()

		tween.tween_property(coin, "position:y", coin.position.y - 20.0, 0.8)
		tween.tween_property(coin, "position:y", coin.position.y, 0.8)
		
		x += size.x + 20.0
	

func _on_coin_touched(body: Node2D, coin: Area2D) -> void:
	if not body.is_in_group("player"):
		return

	if coin.is_queued_for_deletion():
		return

	coin.queue_free()
	coin_collected.emit()


func _remove_old_tiles(player_x: float) -> void:
	for child in get_children():
		if child.position.x < player_x - DESPAWN_DISTANCE:
			child.queue_free()


func clear() -> void:
	for child in get_children():
		child.queue_free()


func _spawn_tile(texture: Texture2D, left_x: float) -> void:
	var body := StaticBody2D.new()
	body.position = Vector2(left_x + tile_size.x / 2.0, -200)
	_add_sprite_and_shape(body, texture, tile_size)
	add_child(body)


func _spawn_barrel_row(left_x: float) -> float:
	var count := randi_range(BARREL_MIN_COUNT, BARREL_MAX_COUNT)

	var bottom_y := -tile_size.y / 2.0 - BARREL_GAP
	var x := left_x
	var texture: Texture2D = barrel_textures.pick_random()
	var size := texture.get_size() * BARREL_SCALE

	for i in count:

		var barrel := StaticBody2D.new()
		barrel.scale = Vector2(BARREL_SCALE, BARREL_SCALE)
		barrel.position = Vector2(x + size.x / 2.0, bottom_y - size.y / 2.0)
		_add_sprite_and_shape(barrel, texture, texture.get_size())

		var is_bonus := randf() < BONUS_BARREL_CHANCE
		_add_barrel_trigger(barrel, texture.get_size(), is_bonus)

		add_child(barrel)
		x += size.x

	return x


func _add_barrel_trigger(barrel: StaticBody2D, barrel_size: Vector2, is_bonus: bool) -> void:
	var trigger := Area2D.new()

	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = barrel_size + Vector2.ONE * BONUS_TOUCH_MARGIN * 2.0 / BARREL_SCALE
	collision.shape = shape
	trigger.add_child(collision)

	trigger.body_entered.connect(_on_barrel_touched.bind(barrel, trigger, is_bonus))
	barrel.add_child(trigger)


func _on_barrel_touched(body: Node2D, barrel: StaticBody2D, trigger: Area2D, is_bonus: bool) -> void:
	if not body.is_in_group("player"):
		return

	if barrel.get_meta("breaking", false):
		return

	barrel.set_meta("breaking", true)

	trigger.set_deferred("monitoring", false)
	barrel.set_deferred("collision_layer", 0)
	barrel.set_deferred("collision_mask", 0)

	if is_bonus:
		_spawn_heart.call_deferred(barrel.position)

	var tween := barrel.create_tween().set_parallel(true)

	tween.tween_property(barrel, "position:y", barrel.position.y - 35.0, 0.3)
	tween.tween_property(barrel, "rotation", barrel.rotation + 0.5, 0.3)
	tween.tween_property(barrel, "scale", barrel.scale * 0.4, 0.3)
	tween.tween_property(barrel, "modulate:a", 0.0, 0.3)

	tween.chain().tween_callback(barrel.queue_free)


func _spawn_lizard(left_x: float) -> void:
	var lizard := LIZARD_SCENE.instantiate()

	lizard.scale = Vector2(LIZARD_SCALE, LIZARD_SCALE)

	var tile_top := -200.0 - tile_size.y / 2.0
	lizard.position = Vector2(
		left_x + tile_size.x / 2.0,
		tile_top - LIZARD_DROP_HEIGHT * LIZARD_SCALE
	)

	lizard.player_touched.connect(_on_enemy_touched)
	add_child(lizard)


func _on_lizard_killed() -> void:
	lizard_killed.emit()


func _on_enemy_touched() -> void:
	player_damaged.emit()


func _spawn_lava(left_x: float) -> void:
	var size := Vector2(LAVA_WIDTH, tile_size.y)

	var area := Area2D.new()
	area.position = Vector2(left_x + size.x / 2.0, -200)
	_add_sprite_and_shape(area, LAVA_TEXTURE, size)
	area.body_entered.connect(_on_lava_body_entered)
	add_child(area)


func _make_sprite(texture: Texture2D, size: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.region_enabled = true
	sprite.region_rect = Rect2(Vector2.ZERO, size)
	sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	return sprite


func _add_sprite_and_shape(parent: Node2D, texture: Texture2D, size: Vector2) -> void:
	parent.add_child(_make_sprite(texture, size))

	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	collision.shape = shape
	parent.add_child(collision)


func _spawn_heart(spawn_position: Vector2) -> void:
	var heart := Area2D.new()
	var texture := HEART_PATH as Texture2D

	heart.scale = Vector2(HEART_SCALE, HEART_SCALE)
	heart.position = spawn_position + Vector2(0, 30.0)

	_add_sprite_and_shape(heart, texture, texture.get_size())

	heart.body_entered.connect(_on_heart_touched.bind(heart))
	add_child(heart)

	var tween := heart.create_tween().set_loops()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)

	tween.tween_property(heart, "position:y", heart.position.y - 20.0, 0.8)
	tween.tween_property(heart, "position:y", heart.position.y, 0.8)


func _on_heart_touched(body: Node2D, heart: Area2D) -> void:
	if not body.is_in_group("player"):
		return

	if heart.is_queued_for_deletion():
		return

	heart.queue_free()
	heart_collected.emit()


func _on_lava_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_hit.emit()
