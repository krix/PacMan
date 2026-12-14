extends Node2D

signal score_changed(new_score: int)
signal lives_changed(new_lives: int)
signal game_over
signal power_up_activated(type: String)

var player: CharacterBody2D
var score = 0
var lives = 3
var game_over_flag = false
var is_invincible = false
var invincible_timer = 0.0

func _ready():
	player = $Player
	print("PacMan Game Started!")

func _process(delta):
	if game_over_flag:
		return

	update_invincibility(delta)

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

	if not is_invincible:
		check_ghost_collision()

	if is_invincible:
		flash_player()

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
	create_death_effect()

	if lives <= 0:
		game_over_flag = true
		game_over.emit()
	else:
		reset_player_position()

func reset_player_position():
	player.global_position = Vector2(96, 96)

func activate_power_up(type: String, duration: float):
	if type == "invincible":
		is_invincible = true
		invincible_timer = duration
		power_up_activated.emit(type)
		add_score(50)
		create_power_up_effect()

func update_invincibility(delta):
	if is_invincible:
		invincible_timer -= delta
		if invincible_timer <= 0:
			is_invincible = false
			player.get_node("Sprite2D").modulate = Color.WHITE

func flash_player():
	var sprite = player.get_node("Sprite2D")
	var flash_speed = 10.0
	var flash_value = abs(sin(get_process_delta_time() * flash_speed))
	sprite.modulate = Color(1, 1, 1, 0.5 + flash_value * 0.5)

func create_death_effect():
	var effect = Node2D.new()
	effect.position = player.global_position

	for i in range(8):
		var particle = Sprite2D.new()
		particle.texture = preload("res://assets/player.svg")
		particle.scale = Vector2(0.5, 0.5)
		particle.position = Vector2(randf_range(-10, 10), randf_range(-10, 10))
		effect.add_child(particle)

		var tween = create_tween()
		tween.tween_property(particle, "position", Vector2(randf_range(-40, 40), randf_range(-40, 40)), 0.5)
		tween.parallel().tween_property(particle, "modulate:a", 0.0, 0.5)

	add_child(effect)

func create_power_up_effect():
	var effect = Node2D.new()
	effect.position = player.global_position

	for i in range(16):
		var particle = Sprite2D.new()
		particle.texture = preload("res://assets/power_up.svg")
		particle.scale = Vector2(0.3, 0.3)
		var angle = (TAU / 16) * i
		particle.position = Vector2(cos(angle) * 10, sin(angle) * 10)
		effect.add_child(particle)

		var tween = create_tween()
		tween.tween_property(particle, "position", Vector2(cos(angle) * 50, sin(angle) * 50), 0.6)
		tween.parallel().tween_property(particle, "modulate:a", 0.0, 0.6)

	add_child(effect)
