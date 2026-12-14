extends Node2D

var player: CharacterBody2D

func _ready():
	player = $Player

	var collision_shape = CollisionShape2D.new()
	collision_shape.shape = CircleShape2D.new()
	collision_shape.shape.radius = 16
	player.add_child(collision_shape)

	var sprite = player.get_node("Sprite2D")
	sprite.set_texture(preload("res://assets/player.png"))

	print("PacMan Game Started!")

func _process(delta):
	var velocity = Vector2.ZERO

	if Input.is_action_pressed("ui_right"):
		velocity.x += 200
	if Input.is_action_pressed("ui_left"):
		velocity.x -= 200
	if Input.is_action_pressed("ui_down"):
		velocity.y += 200
	if Input.is_action_pressed("ui_up"):
		velocity.y -= 200

	player.velocity = velocity
	player.move_and_slide()
