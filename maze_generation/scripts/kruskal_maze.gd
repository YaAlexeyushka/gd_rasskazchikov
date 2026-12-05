class_name KruskalMaze
extends RefCounted

const WALL := 1
const OPEN := 0

var grid_size := Vector2i.ZERO
var entrance := Vector2i.ZERO
var exit := Vector2i.ZERO
var passage_count := 0

var _grid := PackedByteArray()
var _parents := PackedInt32Array()
var _component_sizes := PackedInt32Array()


func generate(rooms: Vector2i, maze_seed: int) -> void:
	assert(rooms.x > 0 and rooms.y > 0)
	var room_count := rooms.x * rooms.y
	grid_size = rooms * 2 + Vector2i.ONE
	entrance = Vector2i(0, 1)
	exit = grid_size - Vector2i(1, 2)
	passage_count = 0
	_grid.resize(grid_size.x * grid_size.y)
	_grid.fill(WALL)
	_parents.resize(room_count)
	_component_sizes.resize(room_count)
	_component_sizes.fill(1)

	var candidate_walls: Array[Vector2i] = []
	for y in rooms.y:
		for x in rooms.x:
			var room := y * rooms.x + x
			var cell := Vector2i(x, y) * 2 + Vector2i.ONE
			_parents[room] = room
			_grid[_index(cell)] = OPEN
			if x + 1 < rooms.x:
				candidate_walls.append(cell + Vector2i.RIGHT)
			if y + 1 < rooms.y:
				candidate_walls.append(cell + Vector2i.DOWN)

	_shuffle(candidate_walls, maze_seed)
	for wall in candidate_walls:
		var across := Vector2i.RIGHT if wall.x % 2 == 0 else Vector2i.DOWN
		var first := _room_index(wall - across, rooms.x)
		var second := _room_index(wall + across, rooms.x)
		if _join_components(first, second):
			_grid[_index(wall)] = OPEN
			passage_count += 1
			if passage_count == room_count - 1:
				break

	_grid[_index(entrance)] = OPEN
	_grid[_index(exit)] = OPEN


func is_open(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, grid_size).has_point(cell) and _grid[_index(cell)] == OPEN


func _index(cell: Vector2i) -> int:
	return cell.y * grid_size.x + cell.x


func _room_index(cell: Vector2i, columns: int) -> int:
	var room := cell / 2
	return room.y * columns + room.x


func _shuffle(walls: Array[Vector2i], maze_seed: int) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = maze_seed
	for index in range(walls.size() - 1, 0, -1):
		var other := random.randi_range(0, index)
		var saved := walls[index]
		walls[index] = walls[other]
		walls[other] = saved


func _find_root(room: int) -> int:
	while room != _parents[room]:
		_parents[room] = _parents[_parents[room]]
		room = _parents[room]
	return room


func _join_components(first: int, second: int) -> bool:
	var first_root := _find_root(first)
	var second_root := _find_root(second)
	if first_root == second_root:
		return false
	if _component_sizes[first_root] < _component_sizes[second_root]:
		var smaller := first_root
		first_root = second_root
		second_root = smaller
	_parents[second_root] = first_root
	_component_sizes[first_root] += _component_sizes[second_root]
	return true
