extends Node2D

var player: CharacterBody2D

func _ready():
	player = $Player

	var collision_shape = CollisionShape2D.new()
	collision_shape.shape = CircleShape2D.new()
	collision_shape.shape.radius = 16
	player.add_child(collision_shape)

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
