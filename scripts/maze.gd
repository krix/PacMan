extends Node2D
## Maze layout, wall rendering and pellets.

const Shapes = preload("res://scripts/shapes.gd")

const T := 24
const COLS := 28
const ROWS := 31
const TUNNEL_ROW := 13
const DOOR_ROW := 11
const EXIT_CELL := Vector2i(13, 10)
const HOUSE_EXIT := Vector2(14 * T, 10.5 * T)
const HOUSE_CENTER := Vector2(14 * T, 13.5 * T)
const PLAYER_START := Vector2(14 * T, 20.5 * T)

# Left half of the maze, the right half is mirrored.
# '#' wall, '.' pellet, 'o' power pellet, ' ' path without pellet,
# '-' ghost-house door, '_' ghost-house interior.
const LEFT_HALF := [
	"##############",
	"#.............",
	"#.####.#####.#",
	"#o####.#####.#",
	"#.............",
	"#.####.##.####",
	"#.####.##.####",
	"#......##....#",
	"######.#####.#",
	"######.#####.#",
	"######.##     ",
	"######.## ###-",
	"######.## #___",
	"      .   #___",
	"######.## #___",
	"######.## ####",
	"######.##     ",
	"######.##.####",
	"#............#",
	"#.####.#####.#",
	"#o..##....... ",
	"###.##.##.####",
	"###.##.##.####",
	"#......##....#",
	"#.####.#####.#",
	"#.####.#####.#",
	"#.............",
	"#.##########.#",
	"#.##########.#",
	"#.............",
	"##############",
]

const WALL_INSET := 7.0
const WALL_COLOR := Color(0.25, 0.55, 1.0)
const WALL_FLASH_COLOR := Color(1, 1, 1)
const DOOR_COLOR := Color(1.0, 0.6, 0.85)
const PELLET_COLOR := Color(1.0, 0.85, 0.7)

var rows: Array[String] = []
var pellets := {}  # Vector2i -> 1 (pellet) or 2 (power pellet)
var flashing := false
var blinking := false

var _flash_on := false
var _blink_on := true
var _blink_timer := 0.0
var _wall_lines: Array[PackedVector2Array] = []
var _walls := Node2D.new()

func _init():
	for half: String in LEFT_HALF:
		rows.append(half + half.reverse())
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_build_wall_geometry()

## The walls never change shape, so they are two static meshes (glow and line)
## that only get recolored.
func _ready():
	for style in [[7.0, 0.18], [2.5, 1.0]]:
		var wall := MeshInstance2D.new()
		wall.mesh = Shapes.stroke_mesh(_wall_lines, style[0])
		wall.self_modulate.a = style[1]
		_walls.add_child(wall)
	_walls.modulate = WALL_COLOR
	add_child(_walls)
	move_child(_walls, 0)

func _process(delta):
	_blink_timer += delta
	if _blink_timer < 0.2:
		return
	_blink_timer = 0.0
	_flash_on = not _flash_on
	_walls.modulate = WALL_FLASH_COLOR if flashing and _flash_on else WALL_COLOR
	var blink_on := not _blink_on or not blinking
	if blink_on != _blink_on:
		_blink_on = blink_on
		queue_redraw()

# --- Grid queries -----------------------------------------------------------

func char_at(cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= ROWS:
		return "#"
	if cell.x < 0 or cell.x >= COLS:
		return " " if cell.y == TUNNEL_ROW else "#"
	return rows[cell.y][cell.x]

## Walkable for the player and for ghosts roaming the maze.
func is_path(cell: Vector2i) -> bool:
	var ch := char_at(cell)
	return ch == "." or ch == "o" or ch == " "

func is_tunnel(cell: Vector2i) -> bool:
	return cell.y == TUNNEL_ROW and (cell.x <= 5 or cell.x >= COLS - 6)

func cell_center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * T

func world_to_cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / T), floori(p.y / T))

## Wraps positions that leave the maze through the side tunnel.
func wrap_position(p: Vector2) -> Vector2:
	var span := (COLS + 1) * T
	if p.x < -0.5 * T:
		p.x += span
	elif p.x > (COLS + 0.5) * T:
		p.x -= span
	return p

# --- Pellets ----------------------------------------------------------------

func reset_pellets():
	pellets.clear()
	for y in ROWS:
		for x in COLS:
			var ch := rows[y][x]
			if ch == ".":
				pellets[Vector2i(x, y)] = 1
			elif ch == "o":
				pellets[Vector2i(x, y)] = 2
	queue_redraw()

## Removes the pellet in the cell and returns its kind (0 = none).
func eat(cell: Vector2i) -> int:
	if not pellets.has(cell):
		return 0
	var kind: int = pellets[cell]
	pellets.erase(cell)
	queue_redraw()
	return kind

func pellets_left() -> int:
	return pellets.size()

# --- Rendering --------------------------------------------------------------

func _is_solid(cell: Vector2i) -> bool:
	return char_at(cell) == "#"

## Builds rounded outlines along every wall edge that faces an open cell.
func _build_wall_geometry():
	var d := WALL_INSET
	var r := T * 0.5 - d
	var sides := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	for y in ROWS:
		for x in COLS:
			var c := Vector2i(x, y)
			if not _is_solid(c):
				continue
			var center := cell_center(c)
			for i in 4:
				var na: Vector2i = sides[i]
				if _is_solid(c + na):
					continue
				var nav := Vector2(na)
				var ends: Array[Vector2] = []
				for nb: Vector2i in [sides[(i + 1) % 4], sides[(i + 3) % 4]]:
					var nbv := Vector2(nb)
					var corner := center + (nav + nbv) * (T * 0.5)
					if not _is_solid(c + nb):
						# Convex corner: shorten the edge and round it off.
						ends.append(corner - nav * d - nbv * (d + r))
						if na.y != 0:
							_add_arc(corner - (nav + nbv) * (d + r), r, nav, nbv)
					else:
						ends.append(corner - nav * d)
						if na.y != 0 and _is_solid(c + na + nb):
							# Concave corner: a fillet centered on the corridor's corner.
							_add_arc(corner, d, -nav, nbv)
				_wall_lines.append(PackedVector2Array(ends))

func _add_arc(center: Vector2, radius: float, from_dir: Vector2, to_dir: Vector2):
	var start := from_dir.angle()
	var end := start + wrapf(to_dir.angle() - start, -PI, PI)
	var points := PackedVector2Array()
	for i in 8:
		points.append(center + Vector2.from_angle(lerpf(start, end, i / 7.0)) * radius)
	_wall_lines.append(points)

func _draw():
	if not flashing:
		var door_y := (DOOR_ROW + 0.5) * T
		draw_line(Vector2(13 * T, door_y), Vector2(15 * T, door_y), DOOR_COLOR, 3.0)

	for cell: Vector2i in pellets:
		var p := cell_center(cell)
		if pellets[cell] == 1:
			draw_rect(Rect2(p - Vector2(2.5, 2.5), Vector2(5, 5)), PELLET_COLOR)
		elif _blink_on:
			Shapes.draw_disc(self, p, 7.0, PELLET_COLOR)
