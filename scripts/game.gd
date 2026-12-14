extends Node2D

signal score_changed(new_score: int)
signal lives_changed(new_lives: int)
signal game_over

var player: CharacterBody2D
var score = 0
var lives = 3
var game_over_flag = false

func _ready():
	player = $Player
	print("PacMan Game Started!")

func _process(delta):
	if game_over_flag:
		return

	var velocity = Vector2.ZERO
	var speed = 150

	if Input.is_action_pressed("ui_right"):
		velocity.x += speed
	if Input.is_action_pressed("ui_left"):
		velocity.x -= speed
	if Input.is_action_pressed("ui_down"):
		velocity.y += speed
	if Input.is_action_pressed("ui_up"):
		velocity.y -= speed

	player.velocity = velocity
	player.move_and_slide()

	check_ghost_collision()

func add_score(points: int):
	score += points
	score_changed.emit(score)

func check_ghost_collision():
	var ghosts = get_tree().get_nodes_in_group("ghost")
	for ghost in ghosts:
		if player.global_position.distance_to(ghost.global_position) < 25:
			lose_life()

func lose_life():
	lives -= 1
	lives_changed.emit(lives)

	if lives <= 0:
		game_over_flag = true
		game_over.emit()
	else:
		reset_player_position()

func reset_player_position():
	player.global_position = Vector2(96, 96)
