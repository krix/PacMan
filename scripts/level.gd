extends TileMap

var WALL_TILE = Vector2i(0, 0)
var EMPTY_TILE = Vector2i(-1, -1)

func _ready():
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
