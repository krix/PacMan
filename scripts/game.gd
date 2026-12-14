extends Node2D

var player: CharacterBody2D
var score = 0

func _ready():
	player = $Player
	print("PacMan Game Started!")

func _process(delta):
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

func add_score(points: int):
	score += points
	print("Score: ", score)
