extends Node2D

signal score_changed(new_score: int)
signal lives_changed(new_lives: int)
signal game_over
signal game_won
signal power_up_activated(type: String)

const PLAYER_SPEED := 150.0
const PLAYER_START := Vector2(80, 80)
const RESPAWN_GRACE_TIME := 2.0

var player: CharacterBody2D
var player_sprite: Sprite2D
var score = 0
var lives = 3
var game_over_flag = false
var is_invincible = false
var invincible_timer = 0.0
var respawn_timer = 0.0

func _ready():
	player = $Player
	player_sprite = $Player/Sprite2D
	print("PacMan Game Started!")

func _physics_process(delta):
	if game_over_flag:
		return

	update_timers(delta)

	var input = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	player.velocity = input * PLAYER_SPEED
	player.move_and_slide()

	if not is_invincible and respawn_timer <= 0:
		check_ghost_collision()

	if is_invincible or respawn_timer > 0:
		flash_player()

func add_score(points: int):
	score += points
	score_changed.emit(score)

func pellet_collected():
	add_score(10)
	var remaining = $Pellets.get_children().filter(func(p): return not p.is_queued_for_deletion())
	if remaining.is_empty():
		win_game()

func win_game():
	game_over_flag = true
	player_sprite.modulate = Color.WHITE
	game_won.emit()

func check_ghost_collision():
	for ghost in get_tree().get_nodes_in_group("ghost"):
		if player.global_position.distance_to(ghost.global_position) < 25:
			lose_life()
			return

func lose_life():
	lives -= 1
	lives_changed.emit(lives)
	create_death_effect()

	if lives <= 0:
		game_over_flag = true
		game_over.emit()
	else:
		reset_player_position()
		respawn_timer = RESPAWN_GRACE_TIME

func reset_player_position():
	player.global_position = PLAYER_START
	player.velocity = Vector2.ZERO

func activate_power_up(type: String, duration: float):
	if type == "invincible":
		is_invincible = true
		invincible_timer = duration
		power_up_activated.emit(type)
		add_score(50)
		create_power_up_effect()

func update_timers(delta):
	if is_invincible:
		invincible_timer -= delta
		if invincible_timer <= 0:
			is_invincible = false
	if respawn_timer > 0:
		respawn_timer -= delta
	if not is_invincible and respawn_timer <= 0:
		player_sprite.modulate = Color.WHITE

func flash_player():
	var t = Time.get_ticks_msec() / 1000.0
	var flash_value = abs(sin(t * 10.0))
	player_sprite.modulate = Color(1, 1, 1, 0.5 + flash_value * 0.5)

func spawn_burst(texture: Texture2D, count: int, scale: float, start_radius: float, end_radius: float, duration: float, random_spread := false):
	var effect = Node2D.new()
	effect.position = player.global_position
	add_child(effect)

	var tween = create_tween().set_parallel(true)
	for i in range(count):
		var particle = Sprite2D.new()
		particle.texture = texture
		particle.scale = Vector2(scale, scale)
		var target: Vector2
		if random_spread:
			particle.position = Vector2(randf_range(-start_radius, start_radius), randf_range(-start_radius, start_radius))
			target = Vector2(randf_range(-end_radius, end_radius), randf_range(-end_radius, end_radius))
		else:
			var dir = Vector2.from_angle(TAU / count * i)
			particle.position = dir * start_radius
			target = dir * end_radius
		effect.add_child(particle)
		tween.tween_property(particle, "position", target, duration)
		tween.tween_property(particle, "modulate:a", 0.0, duration)
	tween.chain().tween_callback(effect.queue_free)

func create_death_effect():
	spawn_burst(preload("res://assets/player.svg"), 8, 0.5, 10, 40, 0.5, true)

func create_power_up_effect():
	spawn_burst(preload("res://assets/power_up.svg"), 16, 0.3, 10, 50, 0.6)
