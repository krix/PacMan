extends Node2D
## Tile-to-tile movement shared by the player and the ghosts.
## Actors travel between cell centers; at each center _choose_dir() decides
## where to go next.

const Maze = preload("res://scripts/maze.gd")
const Shapes = preload("res://scripts/shapes.gd")

var maze: Node2D
var dir := Vector2.ZERO

func _init():
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func move_along_grid(dist: float) -> void:
	var guard := 0
	while dist > 0.001 and guard < 10:
		guard += 1
		var cell: Vector2i = maze.world_to_cell(position)
		var center: Vector2 = maze.cell_center(cell)
		var to_center := center - position
		if to_center.length_squared() < 0.0001:
			position = center
			dir = _choose_dir(cell)
			if dir == Vector2.ZERO:
				return
			var step := minf(dist, Maze.T)
			position += dir * step
			dist -= step
		elif dir == Vector2.ZERO:
			return
		else:
			var target := center if to_center.dot(dir) > 0.0 else center + dir * Maze.T
			var d := position.distance_to(target)
			if dist >= d:
				position = target
				dist -= d
			else:
				position += dir * dist
				dist = 0.0
		position = maze.wrap_position(position)

func _choose_dir(_cell: Vector2i) -> Vector2:
	return dir
