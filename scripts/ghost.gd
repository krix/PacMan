extends "res://scripts/grid_actor.gd"
## A ghost: leaves the house, alternates between scatter and chase targets,
## can be frightened and eaten, then returns home as a pair of eyes.

enum State { HOUSE, LEAVING, ACTIVE, EATEN, ENTERING }

const COLORS := [Color("#ff4040"), Color("#ff80dd"), Color("#30e8c8"), Color("#ffa040")]
const SCATTER_TARGETS := [Vector2i(25, -3), Vector2i(2, -3), Vector2i(27, 33), Vector2i(0, 33)]
const FRIGHT_COLOR := Color("#2b3bff")
const FRIGHT_FLASH_COLOR := Color("#f0f0ff")
const HOUSE_SPEED := 60.0
const EYES_SPEED := 300.0
const RADIUS := 12.0
const GLOW_STEPS := 5
const TRAIL_LENGTH := 7
const TRAIL_INTERVAL := 0.035

@export var ghost_index := 0

var state := State.HOUSE
var frightened := false
var flash := false
var chase_mode := false
var speed := 150.0
var release_delay := 0.0
var home := Vector2.ZERO
var player: Node2D
var leader: Node2D

var _path: Array[Vector2] = []
var _anim := 0.0
var _bob := 0.0
var _trail: Array[Vector2] = []
var _trail_timer := 0.0

# Shared by all ghosts, one entry per position of the wavy hem.
static var _fill_meshes: Array[ArrayMesh] = []
static var _glow_meshes: Array[ArrayMesh] = []
static var _rim_meshes: Array[ArrayMesh] = []
static var _mouth_mesh: ArrayMesh

func _ready():
	if not _fill_meshes.is_empty():
		return
	for wave in 2:
		var outline: Array[PackedVector2Array] = [_body_points(wave)]
		_fill_meshes.append(Shapes.fill_mesh(outline[0]))
		_glow_meshes.append(Shapes.stroke_mesh(outline, 4.0, true))
		_rim_meshes.append(Shapes.stroke_mesh(outline, 1.5, true))
	var mouth := PackedVector2Array()
	for i in 7:
		mouth.append(Vector2(-7.0 + i * 14.0 / 6.0, 5.0 + (1.5 if i % 2 == 0 else -1.5)))
	var mouths: Array[PackedVector2Array] = [mouth]
	_mouth_mesh = Shapes.stroke_mesh(mouths, 1.5)

func reset(start: Vector2, delay: float):
	home = start
	position = start
	release_delay = delay
	frightened = false
	flash = false
	chase_mode = false
	_path.clear()
	_trail.clear()
	_bob = 0.0
	if delay <= 0.0:
		state = State.ACTIVE
		dir = Vector2.LEFT
	else:
		state = State.HOUSE
		dir = Vector2.UP if ghost_index != 1 else Vector2.DOWN
	visible = true
	queue_redraw()

func is_active() -> bool:
	return state == State.ACTIVE

func frighten():
	if state == State.ACTIVE or state == State.HOUSE or state == State.LEAVING:
		frightened = true
		flash = false
		reverse()

func reverse():
	if state == State.ACTIVE:
		dir = -dir

func eat():
	state = State.EATEN
	frightened = false
	flash = false

func tick(delta: float):
	_anim += delta
	match state:
		State.HOUSE:
			_bob += delta
			position.y = home.y + sin(_bob * 6.0) * 4.0
			dir = Vector2.DOWN if cos(_bob * 6.0) > 0.0 else Vector2.UP
			release_delay -= delta
			if release_delay <= 0.0:
				state = State.LEAVING
				_path = [Vector2(Maze.HOUSE_EXIT.x, Maze.HOUSE_CENTER.y), Maze.HOUSE_EXIT]
		State.LEAVING:
			if _follow_path(HOUSE_SPEED * delta):
				state = State.ACTIVE
				dir = Vector2.LEFT
		State.ACTIVE:
			var s := speed
			if frightened:
				s *= 0.55
			if maze.is_tunnel(maze.world_to_cell(position)):
				s *= 0.5
			move_along_grid(s * delta)
		State.EATEN:
			move_along_grid(EYES_SPEED * delta)
		State.ENTERING:
			if _follow_path(EYES_SPEED * 0.5 * delta):
				state = State.LEAVING
				_path = [Maze.HOUSE_EXIT]
	_update_trail(delta)
	queue_redraw()

func _follow_path(dist: float) -> bool:
	while dist > 0.0 and not _path.is_empty():
		var to := _path[0] - position
		var length := to.length()
		if length <= dist:
			position = _path[0]
			dist -= length
			_path.pop_front()
		else:
			dir = to / length
			position += dir * dist
			dist = 0.0
	return _path.is_empty()

func _choose_dir(cell: Vector2i) -> Vector2:
	if state == State.EATEN and cell == Maze.EXIT_CELL:
		state = State.ENTERING
		_path = [Maze.HOUSE_EXIT, Maze.HOUSE_CENTER]
		return Vector2.ZERO

	var options: Array[Vector2] = []
	for d: Vector2 in [Vector2.UP, Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT]:
		if d != -dir and maze.is_path(cell + Vector2i(d)):
			options.append(d)
	if options.is_empty():
		return -dir
	if frightened and state == State.ACTIVE:
		return options.pick_random()

	var target := Vector2(_target_cell())
	var best := options[0]
	var best_dist := INF
	for d in options:
		var dist := Vector2(cell + Vector2i(d)).distance_squared_to(target)
		if dist < best_dist:
			best_dist = dist
			best = d
	return best

func _target_cell() -> Vector2i:
	if state == State.EATEN:
		return Maze.EXIT_CELL
	if not chase_mode:
		return SCATTER_TARGETS[ghost_index]
	var pc: Vector2i = maze.world_to_cell(player.position)
	var pd := Vector2i(player.facing)
	match ghost_index:
		1:
			return pc + pd * 4
		2:
			var lc: Vector2i = maze.world_to_cell(leader.position)
			var pivot := pc + pd * 2
			return pivot + (pivot - lc)
		3:
			var mc: Vector2i = maze.world_to_cell(position)
			if Vector2(mc).distance_to(Vector2(pc)) > 8.0:
				return pc
			return SCATTER_TARGETS[3]
	return pc

# --- Rendering --------------------------------------------------------------

func _draw():
	if state == State.EATEN or state == State.ENTERING:
		_draw_eyes()
		return

	var body: Color = COLORS[ghost_index]
	if frightened:
		body = FRIGHT_FLASH_COLOR if flash else FRIGHT_COLOR

	var pulse := 0.8 + 0.2 * sin(_anim * 5.0 + ghost_index)
	var wave := 0 if fmod(_anim, 0.3) < 0.15 else 1

	# Soft halo around the ghost.
	for i in GLOW_STEPS:
		var k := 1.0 - float(i) / GLOW_STEPS
		Shapes.draw_disc(self, Vector2(0, 1), RADIUS + 3.0 + i * 3.0, Color(body, 0.10 * k * pulse))

	# Fading afterimages along the recent path.
	for i in _trail.size():
		var k := float(i + 1) / (_trail.size() + 1)
		var offset := _trail[i] - position + Vector2(0, 2)
		if offset.length() < 4.0:
			continue
		Shapes.draw_disc(self, offset, 5.0 + 6.0 * k, Color(body, 0.08 * k))
		Shapes.draw_disc(self, offset, 2.0 + 3.0 * k, Color(body.lightened(0.4), 0.12 * k))

	# Translucent body with a brighter core and a glowing rim.
	draw_mesh(_fill_meshes[wave], null, Transform2D.IDENTITY, Color(body, 0.55))
	for i in 4:
		Shapes.draw_disc(self, Vector2(0, -2), 9.0 - i * 2.0, Color(body.lightened(0.5), 0.12 * pulse))
	draw_mesh(_glow_meshes[wave], null, Transform2D.IDENTITY, Color(body.lightened(0.5), 0.6))
	draw_mesh(_rim_meshes[wave], null, Transform2D.IDENTITY, body.lightened(0.35))

	if frightened:
		var face := Color("#ff6060") if flash else Color("#ffd0a0")
		Shapes.draw_disc(self, Vector2(-4, -3), 1.8, face)
		Shapes.draw_disc(self, Vector2(4, -3), 1.8, face)
		draw_mesh(_mouth_mesh, null, Transform2D.IDENTITY, face)
	else:
		_draw_eyes()

static func _body_points(wave: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		pts.append(Vector2(cos(a), sin(a)) * RADIUS + Vector2(0, -1))
	var n := 8
	for i in n + 1:
		var x := RADIUS - 2.0 * RADIUS * i / n
		var y := 12.0 - (3.0 if (i + wave) % 2 == 1 else 0.0)
		pts.append(Vector2(x, y))
	return pts

func _update_trail(delta: float):
	_trail_timer += delta
	if _trail_timer < TRAIL_INTERVAL:
		return
	_trail_timer = 0.0
	# A jump (tunnel wrap, reset) would smear the trail across the maze.
	if not _trail.is_empty() and _trail[-1].distance_to(position) > Maze.T:
		_trail.clear()
	_trail.append(position)
	if _trail.size() > TRAIL_LENGTH:
		_trail.pop_front()

func _draw_eyes():
	var look := dir if dir != Vector2.ZERO else Vector2.LEFT
	for side in [-1.0, 1.0]:
		var c := Vector2(side * 5.0, -3.0) + look * 1.5
		Shapes.draw_disc(self, c, 4.0, Color.WHITE)
		Shapes.draw_disc(self, c + look * 2.0, 2.0, Color("#1a3cff"))
