extends Control

const SIZES := [Vector2i(8, 6), Vector2i(12, 8), Vector2i(16, 10)]
const DEFAULT_SEED := 24025
const MAX_SEED := 2147483647
const STEP_INTERVAL := 0.12
const GRASS_TILES := [Vector2i(0, 5), Vector2i(1, 5), Vector2i(2, 5), Vector2i(3, 5)]
const DIRT_DETAILS := [Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]
const WALK_ROWS := {Vector2i.DOWN: 0, Vector2i.UP: 1, Vector2i.LEFT: 2, Vector2i.RIGHT: 3}

var maze := KruskalMaze.new()
var active_seed := DEFAULT_SEED
var player_cell := Vector2i.ZERO
var won := false
var step_cooldown := 0.0
var movement: Tween

@onready var size_picker: OptionButton = %SizePicker
@onready var seed_input: LineEdit = %SeedInput
@onready var seed_error: Label = %SeedError
@onready var connections: Label = %Connections
@onready var status: Label = %Status
@onready var board: Control = %Board
@onready var stage: Node2D = %Stage
@onready var mat: ColorRect = %Mat
@onready var ground: TileMapLayer = %Ground
@onready var paths: TileMapLayer = %Paths
@onready var walls: TileMapLayer = %Walls
@onready var entry_marker: Polygon2D = %EntryMarker
@onready var exit_marker: Polygon2D = %ExitMarker
@onready var player: Sprite2D = %Player
@onready var chest: Sprite2D = %Chest


func _ready() -> void:
	for maze_size in SIZES:
		size_picker.add_item("%d × %d" % [maze_size.x, maze_size.y])
	size_picker.select(1)
	%BuildButton.pressed.connect(_build_from_input)
	%RandomButton.pressed.connect(_build_random)
	seed_input.text_submitted.connect(func(_value: String): _build_from_input())
	board.resized.connect(_fit_board)
	_build(DEFAULT_SEED)


func _physics_process(delta: float) -> void:
	step_cooldown = maxf(0.0, step_cooldown - delta)
	if won or step_cooldown > 0.0 or seed_input.has_focus() or size_picker.get_popup().visible:
		return
	var horizontal := roundi(Input.get_axis("move_left", "move_right"))
	var vertical := roundi(Input.get_axis("move_up", "move_down"))
	var direction := Vector2i(horizontal, 0) if horizontal != 0 else Vector2i(0, vertical)
	if direction != Vector2i.ZERO and maze.is_open(player_cell + direction):
		_move_player(direction)


func _build_from_input() -> void:
	var value := seed_input.text.strip_edges()
	if value.length() <= 10 and value.is_valid_int():
		var maze_seed := value.to_int()
		if maze_seed >= 0 and maze_seed <= MAX_SEED:
			_build(maze_seed)
			return
	seed_error.show()


func _build_random() -> void:
	var next_seed := randi_range(0, MAX_SEED)
	if next_seed == active_seed:
		next_seed = (next_seed + 1) % (MAX_SEED + 1)
	_build(next_seed)


func _build(maze_seed: int) -> void:
	active_seed = maze_seed
	seed_input.text = str(maze_seed)
	seed_input.release_focus()
	seed_error.hide()
	var rooms: Vector2i = SIZES[size_picker.selected]
	maze.generate(rooms, maze_seed)
	_draw_maze()
	_fit_board()

	if movement != null:
		movement.kill()
	step_cooldown = 0.0
	won = false
	player_cell = maze.entrance
	player.position = ground.map_to_local(maze.entrance)
	player.frame = 0
	entry_marker.position = player.position
	exit_marker.position = ground.map_to_local(maze.exit)
	chest.position = exit_marker.position
	chest.frame = 0
	connections.text = "%d / %d" % [maze.passage_count, rooms.x * rooms.y - 1]
	status.text = "Доберитесь до сундука у выхода."


func _draw_maze() -> void:
	ground.clear()
	paths.clear()
	walls.clear()
	var wall_cells: Array[Vector2i] = []
	for y in maze.grid_size.y:
		for x in maze.grid_size.x:
			var cell := Vector2i(x, y)
			var detail := posmod(x * 31 + y * 17 + active_seed, 23)
			ground.set_cell(cell, 0, GRASS_TILES[detail % GRASS_TILES.size()])
			if maze.is_open(cell):
				var tile: Vector2i = DIRT_DETAILS[detail] if detail < DIRT_DETAILS.size() else Vector2i.ZERO
				paths.set_cell(cell, 0, tile)
			else:
				wall_cells.append(cell)
	walls.set_cells_terrain_connect(wall_cells, 0, 0, false)


func _fit_board() -> void:
	var map_size := Vector2(maze.grid_size * ground.tile_set.tile_size)
	var available := board.size - Vector2(46, 46)
	if map_size.x <= 0.0 or available.x <= 0.0 or available.y <= 0.0:
		return
	var zoom := floorf(minf(available.x / map_size.x, available.y / map_size.y) * 4.0) / 4.0
	stage.scale = Vector2.ONE * maxf(zoom, 0.25)
	stage.position = ((board.size - map_size * stage.scale) * 0.5).floor()
	mat.size = map_size + Vector2(6, 6)


func _move_player(direction: Vector2i) -> void:
	step_cooldown = STEP_INTERVAL
	player_cell += direction
	player.frame_coords = Vector2i((player.frame_coords.x + 1) % 4, WALK_ROWS[direction])
	movement = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	movement.tween_property(player, "position", ground.map_to_local(player_cell), 0.09)
	if player_cell == maze.exit:
		won = true
		chest.frame = 3
		status.text = "Выход найден!"
