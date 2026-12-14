extends TileMapLayer

const WALL_TILE := Vector2i(0, 0)
const TILE_SIZE := 32
const WIDTH := 20
const HEIGHT := 15
const PLAYER_START_CELL := Vector2i(2, 2)

var pellet_scene: PackedScene = preload("res://scenes/pellet.tscn")
var power_up_scene: PackedScene = preload("res://scenes/power_up.tscn")
var pellets_container: Node
var power_ups_container: Node

func _ready():
	pellets_container = get_parent().get_node("Pellets")
	power_ups_container = get_parent().get_node("PowerUps")
	create_level()

func create_level():
	clear()

	for x in range(WIDTH):
		for y in range(HEIGHT):
			if x == 0 or x == WIDTH - 1 or y == 0 or y == HEIGHT - 1:
				set_cell(Vector2i(x, y), 0, WALL_TILE)
			elif (x > 2 and x < 7 and y == 5) or (x > 12 and x < 17 and y == 10):
				set_cell(Vector2i(x, y), 0, WALL_TILE)

	place_items()

func place_items():
	var pellet_count := 0
	for x in range(1, WIDTH - 1):
		for y in range(1, HEIGHT - 1):
			var cell := Vector2i(x, y)
			if not is_cell_empty(cell) or cell == PLAYER_START_CELL:
				continue
			var roll := randf()
			if roll < 0.02:
				spawn(power_up_scene, power_ups_container, cell)
			elif roll < 0.17:
				spawn(pellet_scene, pellets_container, cell)
				pellet_count += 1

	# Guarantee at least one pellet so the level can be won.
	if pellet_count == 0:
		spawn(pellet_scene, pellets_container, Vector2i(WIDTH - 2, HEIGHT - 2))

func spawn(scene: PackedScene, container: Node, cell: Vector2i):
	var item: Node2D = scene.instantiate()
	item.position = cell_to_world(cell)
	container.add_child.call_deferred(item)

func cell_to_world(cell: Vector2i) -> Vector2:
	return Vector2(cell * TILE_SIZE) + Vector2(TILE_SIZE, TILE_SIZE) / 2.0

func is_cell_empty(cell: Vector2i) -> bool:
	return get_cell_source_id(cell) == -1
