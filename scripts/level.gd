extends TileMap

var WALL_TILE = Vector2i(0, 0)
var EMPTY_TILE = Vector2i(-1, -1)
var pellet_scene = preload("res://scenes/pellet.tscn")
var power_up_scene = preload("res://scenes/power_up.tscn")
var pellets_container: Node
var power_ups_container: Node

func _ready():
	pellets_container = get_tree().root.get_child(0).get_node("Pellets")
	power_ups_container = get_tree().root.get_child(0).get_node("PowerUps")
	create_level()

func create_level():
	clear()

	var width = 20
	var height = 15

	for x in range(width):
		for y in range(height):
			if x == 0 or x == width - 1 or y == 0 or y == height - 1:
				set_cell(0, Vector2i(x, y), 0, WALL_TILE)
			elif (x > 2 and x < 7 and y == 5) or (x > 12 and x < 17 and y == 10):
				set_cell(0, Vector2i(x, y), 0, WALL_TILE)

	place_pellets(width, height)
	place_power_ups(width, height)

func place_pellets(width: int, height: int):
	for x in range(1, width - 1):
		for y in range(1, height - 1):
			if is_cell_empty(Vector2i(x, y)):
				if randf() < 0.15:
					var pellet = pellet_scene.instantiate()
					pellet.global_position = Vector2(x * 32 + 16, y * 32 + 16)
					pellets_container.add_child(pellet)

func place_power_ups(width: int, height: int):
	for x in range(1, width - 1):
		for y in range(1, height - 1):
			if is_cell_empty(Vector2i(x, y)):
				if randf() < 0.02:
					var power_up = power_up_scene.instantiate()
					power_up.global_position = Vector2(x * 32 + 16, y * 32 + 16)
					power_ups_container.add_child(power_up)

func is_cell_empty(cell: Vector2i) -> bool:
	return get_cell_source_id(0, cell) == -1
