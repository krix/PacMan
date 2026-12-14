extends CharacterBody2D

const DIRECTIONS := [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]

var speed = 100
var direction = Vector2.RIGHT
var change_direction_timer = 0.0
var change_direction_interval = 2.0
var player: CharacterBody2D
var game_manager: Node

func _ready():
	add_to_group("ghost")
	game_manager = get_tree().current_scene
	player = game_manager.get_node("Player")

	# Ghosts collide only with walls, not with the player or each other.
	collision_layer = 4
	collision_mask = 1
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	var collision_shape = CollisionShape2D.new()
	collision_shape.shape = CircleShape2D.new()
	collision_shape.shape.radius = 14
	add_child(collision_shape)

	var sprite = Sprite2D.new()
	sprite.texture = preload("res://assets/ghost.svg")
	add_child(sprite)

	direction = DIRECTIONS.pick_random()

func _physics_process(delta):
	change_direction_timer -= delta

	if change_direction_timer <= 0 or is_on_wall():
		choose_new_direction()
		change_direction_timer = change_direction_interval

	velocity = direction * speed
	move_and_slide()

func choose_new_direction():
	var to_player = player.global_position - global_position

	if to_player.length() < 150:
		# Chase the player, or flee while the player is invincible.
		if game_manager.is_invincible:
			to_player = -to_player
		var preferred = snap_to_grid(to_player)
		if not (is_on_wall() and preferred == direction):
			direction = preferred
			return

	var options = DIRECTIONS.filter(func(d): return d != direction)
	direction = options.pick_random()

func snap_to_grid(dir: Vector2) -> Vector2:
	if abs(dir.x) > abs(dir.y):
		return Vector2.RIGHT if dir.x > 0 else Vector2.LEFT
	else:
		return Vector2.DOWN if dir.y > 0 else Vector2.UP
