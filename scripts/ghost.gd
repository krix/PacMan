extends CharacterBody2D

var speed = 100
var direction = Vector2.RIGHT
var change_direction_timer = 0
var change_direction_interval = 2.0
var player: CharacterBody2D
var color: Color

func _ready():
	add_to_group("ghost")
	player = get_tree().root.get_child(0).get_node("Player")

	var collision_shape = CollisionShape2D.new()
	collision_shape.shape = CircleShape2D.new()
	collision_shape.shape.radius = 14
	add_child(collision_shape)

	var sprite = Sprite2D.new()
	sprite.texture = preload("res://assets/ghost.svg")
	sprite.centered = true
	add_child(sprite)

	randomize()
	direction = [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP].pick_random()

func _process(delta):
	change_direction_timer -= delta

	if change_direction_timer <= 0:
		choose_new_direction()
		change_direction_timer = change_direction_interval

	velocity = direction * speed
	move_and_slide()

func choose_new_direction():
	var possible_directions = [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]

	var distance_to_player = global_position.distance_to(player.global_position)

	if distance_to_player < 150:
		direction = (global_position - player.global_position).normalized()
		direction = snap_to_grid(direction)
	else:
		direction = possible_directions.pick_random()

func snap_to_grid(dir: Vector2) -> Vector2:
	if abs(dir.x) > abs(dir.y):
		return Vector2.RIGHT if dir.x > 0 else Vector2.LEFT
	else:
		return Vector2.DOWN if dir.y > 0 else Vector2.UP
