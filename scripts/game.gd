extends Node2D
## Game flow: rounds, scoring, ghost modes, power pellets, lives and levels.

enum State { READY, PLAYING, DYING, LEVEL_CLEAR, GAME_OVER }

const Maze = preload("res://scripts/maze.gd")
const T := Maze.T
const START_READY_TIME := 2.4
const READY_TIME := 1.6
const LEVEL_CLEAR_TIME := 2.4
const CAUGHT_FREEZE_TIME := 0.8
const GHOST_EATEN_FREEZE_TIME := 0.6
const EXTRA_LIFE_SCORE := 10000
const PLAYER_SPEED := 160.0
const GHOST_SPEED := 150.0
const GHOST_HOMES := [Maze.HOUSE_EXIT, Vector2(14 * T, 13.5 * T), Vector2(12 * T, 13.5 * T), Vector2(16 * T, 13.5 * T)]
const RELEASE_DELAYS := [0.0, 1.0, 4.0, 8.0]
# Alternating scatter / chase durations; after the last entry ghosts chase forever.
const MODE_SCHEDULE := [7.0, 20.0, 7.0, 20.0, 5.0, 20.0, 5.0]
const SAVE_PATH := "user://highscore.cfg"

@onready var maze: Node2D = $Maze
@onready var player: Node2D = $Maze/Player
@onready var ghosts: Array = $Maze/Ghosts.get_children()
@onready var hud: CanvasLayer = $HUD
@onready var sfx: Node = $Sfx

var state := State.READY
var state_timer := 0.0
var score := 0
var high_score := 0
var lives := 3
var level := 1
var paused := false
var extra_life_given := false
var fright_timer := 0.0
var ghost_combo := 0
var freeze_timer := 0.0
var mode_index := 0
var mode_timer := 0.0

func _ready():
	player.maze = maze
	for g in ghosts:
		g.maze = maze
		g.player = player
		g.leader = ghosts[0]
	_load_high_score()
	new_game()

func new_game():
	score = 0
	lives = 3
	level = 1
	extra_life_given = false
	hud.hide_overlay()
	start_level()
	state_timer = START_READY_TIME
	sfx.play("start")

func start_level():
	maze.reset_pellets()
	maze.flashing = false
	reset_round()

func reset_round():
	var speed_scale := minf(1.0 + (level - 1) * 0.05, 1.25)
	player.reset(Maze.PLAYER_START)
	player.speed = PLAYER_SPEED * speed_scale
	for i in ghosts.size():
		var g = ghosts[i]
		g.reset(GHOST_HOMES[i], RELEASE_DELAYS[i] * maxf(0.4, 1.0 - (level - 1) * 0.15))
		g.speed = GHOST_SPEED * speed_scale
	fright_timer = 0.0
	ghost_combo = 0
	freeze_timer = 0.0
	mode_index = 0
	mode_timer = MODE_SCHEDULE[0]
	paused = false
	maze.blinking = false
	state = State.READY
	state_timer = READY_TIME
	hud.show_ready(true)

func spare_lives() -> int:
	return 0 if state == State.GAME_OVER else lives - 1

func _process(delta):
	match state:
		State.READY:
			state_timer -= delta
			if state_timer <= 0.0:
				state = State.PLAYING
				maze.blinking = true
				hud.show_ready(false)
		State.PLAYING:
			if not paused:
				_update_playing(delta)
		State.DYING:
			_update_dying(delta)
		State.LEVEL_CLEAR:
			state_timer -= delta
			if state_timer <= 0.0:
				level += 1
				start_level()

func _update_playing(delta: float):
	if freeze_timer > 0.0:
		freeze_timer -= delta
		if freeze_timer <= 0.0:
			player.visible = true
			for g in ghosts:
				g.visible = true
		return

	_update_mode(delta)
	_update_fright(delta)
	player.tick(delta)
	_eat_pellet()
	if state != State.PLAYING:
		return
	for g in ghosts:
		g.tick(delta)
	_check_collisions()

func _update_mode(delta: float):
	if fright_timer > 0.0 or mode_index >= MODE_SCHEDULE.size():
		return
	mode_timer -= delta
	if mode_timer <= 0.0:
		mode_index += 1
		var chase := mode_index % 2 == 1
		for g in ghosts:
			g.chase_mode = chase
			g.reverse()
		if mode_index < MODE_SCHEDULE.size():
			mode_timer = MODE_SCHEDULE[mode_index]

func _update_fright(delta: float):
	if fright_timer <= 0.0:
		return
	fright_timer -= delta
	var flash := fright_timer < 2.0 and fmod(fright_timer, 0.4) < 0.2
	for g in ghosts:
		g.flash = flash and g.frightened
	if fright_timer <= 0.0:
		for g in ghosts:
			g.frightened = false
			g.flash = false

func _eat_pellet():
	var kind: int = maze.eat(maze.world_to_cell(player.position))
	if kind == 0:
		return
	if kind == 1:
		add_score(10)
		sfx.chomp()
	else:
		add_score(50)
		sfx.play("power")
		fright_timer = maxf(1.5, 7.0 - level)
		ghost_combo = 0
		for g in ghosts:
			g.frighten()
	if maze.pellets_left() == 0:
		state = State.LEVEL_CLEAR
		state_timer = LEVEL_CLEAR_TIME
		maze.flashing = true
		maze.blinking = false
		for g in ghosts:
			g.visible = false
		sfx.play("level_clear")

func _check_collisions():
	for g in ghosts:
		if not g.is_active() or player.position.distance_to(g.position) > T * 0.6:
			continue
		if g.frightened:
			ghost_combo += 1
			var points := 200 * (1 << (ghost_combo - 1))
			add_score(points)
			hud.show_popup(str(points), g.position + maze.position)
			g.eat()
			g.visible = false
			player.visible = false
			freeze_timer = GHOST_EATEN_FREEZE_TIME
			sfx.play("eat_ghost")
		else:
			state = State.DYING
			state_timer = CAUGHT_FREEZE_TIME
			fright_timer = 0.0
			maze.blinking = false
		return

func _update_dying(delta: float):
	if state_timer > 0.0:
		state_timer -= delta
		return
	if not player.dying:
		for g in ghosts:
			g.visible = false
		player.start_death()
		sfx.play("death")
	elif player.tick_death(delta):
		lives -= 1
		if lives > 0:
			reset_round()
		else:
			_game_over()

func _game_over():
	state = State.GAME_OVER
	player.visible = false
	hud.show_ready(false)
	var hint := "Tap: new game" if DisplayServer.is_touchscreen_available() else "Enter or R: new game"
	hud.show_overlay("GAME OVER", "Score %d\n%s" % [score, hint], Color("#ff4040"))
	_save_high_score()

func add_score(points: int):
	score += points
	if score > high_score:
		high_score = score
	if not extra_life_given and score >= EXTRA_LIFE_SCORE:
		extra_life_given = true
		lives += 1
		sfx.play("extra_life")

func _unhandled_input(event):
	if event is InputEventScreenTouch and event.pressed and state == State.GAME_OVER:
		new_game()
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_F11:
			var fullscreen := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fullscreen else DisplayServer.WINDOW_MODE_FULLSCREEN)
		KEY_P, KEY_ESCAPE:
			if state == State.PLAYING:
				paused = not paused
				if paused:
					hud.show_overlay("PAUSED", "P or Esc: continue", Color.WHITE)
				else:
					hud.hide_overlay()
		KEY_R, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if state == State.GAME_OVER:
				new_game()

func _load_high_score():
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		high_score = cfg.get_value("score", "high", 0)

func _save_high_score():
	var cfg := ConfigFile.new()
	cfg.set_value("score", "high", high_score)
	cfg.save(SAVE_PATH)
