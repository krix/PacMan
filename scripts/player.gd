extends "res://scripts/grid_actor.gd"
## The player: buffered turns, chomping mouth and death animation.

const RADIUS := 13.0
const BODY_COLOR := Color("#FFD700")
const OUTLINE_COLOR := Color("#FFA500")
const SHRINK_TIME := 1.0
const DEATH_TIME := 1.5
const SWIPE_DISTANCE := 30.0
const MOUTH_STEP := 0.04

var want_dir := Vector2.LEFT
var facing := Vector2.LEFT
var speed := 160.0
var dying := false

var _chomp := 0.0
var _death_t := 0.0
var _swipe_origin := Vector2.ZERO
var _swipe_finger := -1
var _body_meshes := {}  # mouth step -> [fill, outline], facing right

func reset(start: Vector2):
	position = start
	dir = Vector2.LEFT
	want_dir = Vector2.LEFT
	facing = Vector2.LEFT
	_chomp = 0.6
	dying = false
	_death_t = 0.0
	visible = true
	queue_redraw()

func _unhandled_input(event):
	var d := _dir_from_event(event)
	if d != Vector2.ZERO:
		want_dir = d

func _dir_from_event(event: InputEvent) -> Vector2:
	# Follow the most recent finger. Its index can be any number: iOS Safari
	# does not count fingers from 0.
	if event is InputEventScreenTouch:
		if event.pressed:
			_swipe_finger = event.index
			_swipe_origin = event.position
		return Vector2.ZERO
	if event is InputEventScreenDrag and event.index == _swipe_finger:
		return _dir_from_swipe(event.position)
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_W: return Vector2.UP
			KEY_A: return Vector2.LEFT
			KEY_S: return Vector2.DOWN
			KEY_D: return Vector2.RIGHT
	if event.is_action_pressed("ui_up"): return Vector2.UP
	if event.is_action_pressed("ui_left"): return Vector2.LEFT
	if event.is_action_pressed("ui_down"): return Vector2.DOWN
	if event.is_action_pressed("ui_right"): return Vector2.RIGHT
	return Vector2.ZERO

## Restarts the swipe after each detected direction, so a finger can stay on
## the screen and steer continuously.
func _dir_from_swipe(pos: Vector2) -> Vector2:
	var swipe := pos - _swipe_origin
	if swipe.length() < SWIPE_DISTANCE:
		return Vector2.ZERO
	_swipe_origin = pos
	if absf(swipe.x) > absf(swipe.y):
		return Vector2(signf(swipe.x), 0)
	return Vector2(0, signf(swipe.y))

func tick(delta: float):
	if dir != Vector2.ZERO and want_dir == -dir:
		dir = want_dir
	var before := position
	move_along_grid(speed * delta)
	if dir != Vector2.ZERO:
		facing = dir
	if position != before:
		_chomp += delta * 18.0
	queue_redraw()

func _choose_dir(cell: Vector2i) -> Vector2:
	if want_dir != Vector2.ZERO and maze.is_path(cell + Vector2i(want_dir)):
		return want_dir
	if dir != Vector2.ZERO and maze.is_path(cell + Vector2i(dir)):
		return dir
	return Vector2.ZERO

func start_death():
	dying = true
	_death_t = 0.0
	queue_redraw()

## Advances the death animation, returns true when it is finished.
func tick_death(delta: float) -> bool:
	_death_t += delta
	queue_redraw()
	return _death_t >= DEATH_TIME

func _draw():
	if dying:
		if _death_t < SHRINK_TIME:
			_draw_body(lerpf(0.3, PI * 0.95, _death_t / SHRINK_TIME), Vector2.UP, false)
		else:
			var k := (_death_t - SHRINK_TIME) / (DEATH_TIME - SHRINK_TIME)
			for i in 10:
				var v := Vector2.from_angle(TAU * i / 10.0)
				draw_line(v * (4.0 + k * 12.0), v * (9.0 + k * 14.0), Color(BODY_COLOR, 1.0 - k), 2.0, true)
		return
	_draw_body(absf(sin(_chomp)) * 0.8 + 0.05, facing, true)

func _draw_body(half_angle: float, face: Vector2, with_eye: bool):
	var base := face.angle()
	var step := maxi(roundi(half_angle / MOUTH_STEP), 1)
	if not _body_meshes.has(step):
		_body_meshes[step] = _build_body(step * MOUTH_STEP)
	var turn := Transform2D(base, Vector2.ZERO)
	draw_mesh(_body_meshes[step][0], null, turn, BODY_COLOR)
	draw_mesh(_body_meshes[step][1], null, turn, OUTLINE_COLOR)
	if with_eye:
		var eye := Vector2(RADIUS * 0.15, -RADIUS * 0.5)
		if face == Vector2.LEFT:
			eye.x = -eye.x
		else:
			eye = eye.rotated(base)
		Shapes.draw_disc(self, eye, 2.2, Color.BLACK)

func _build_body(half_angle: float) -> Array[ArrayMesh]:
	var pts := PackedVector2Array([Vector2.ZERO])
	var steps := 28
	for i in steps + 1:
		var a := half_angle + (TAU - 2.0 * half_angle) * i / steps
		pts.append(Vector2.from_angle(a) * RADIUS)
	var outline: Array[PackedVector2Array] = [pts]
	return [Shapes.fill_mesh(pts), Shapes.stroke_mesh(outline, 2.0, true)]
