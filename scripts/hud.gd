extends CanvasLayer

var score_label: Label
var lives_label: Label
var power_up_label: Label
var game_over_label: Label
var game_manager: Node

func _ready():
	# Keep processing while the tree is paused so the restart key still works.
	process_mode = Node.PROCESS_MODE_ALWAYS
	game_manager = get_parent()

	score_label = make_label("Score: 0", 32, Vector2(20, 20))
	lives_label = make_label("Lives: %d" % game_manager.lives, 32, Vector2(20, 70))

	power_up_label = make_label("", 24, Vector2(20, 120))
	power_up_label.add_theme_color_override("font_color", Color.MAGENTA)

	game_over_label = make_label("", 48, Vector2(200, 250))
	game_over_label.visible = false

	game_manager.score_changed.connect(_on_score_changed)
	game_manager.lives_changed.connect(_on_lives_changed)
	game_manager.game_over.connect(_on_game_over)
	game_manager.game_won.connect(_on_game_won)

func make_label(text: String, font_size: int, pos: Vector2) -> Label:
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.position = pos
	add_child(label)
	return label

func _on_score_changed(new_score: int):
	score_label.text = "Score: " + str(new_score)

func _on_lives_changed(new_lives: int):
	lives_label.text = "Lives: " + str(new_lives)

func _on_game_over():
	show_end_screen("GAME OVER", Color.WHITE)

func _on_game_won():
	show_end_screen("YOU WIN!", Color.GOLD)

func show_end_screen(title: String, color: Color):
	game_over_label.text = "%s\nScore: %d\nPress R or Enter to Restart" % [title, game_manager.score]
	game_over_label.add_theme_color_override("font_color", color)
	game_over_label.visible = true
	power_up_label.text = ""
	get_tree().paused = true

func _process(_delta):
	if game_over_label.visible:
		if Input.is_key_pressed(KEY_R) or Input.is_action_just_pressed("ui_accept"):
			get_tree().paused = false
			get_tree().reload_current_scene()
		return

	if game_manager.is_invincible:
		power_up_label.text = "INVINCIBLE! (%.1f)" % game_manager.invincible_timer
	else:
		power_up_label.text = ""
