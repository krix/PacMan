extends CanvasLayer

var score_label: Label
var lives_label: Label
var game_over_label: Label
var game_manager: Node2D

func _ready():
	game_manager = get_tree().root.get_child(0)

	score_label = Label.new()
	score_label.text = "Score: 0"
	score_label.add_theme_font_size_override("font_size", 32)
	score_label.position = Vector2(20, 20)
	add_child(score_label)

	lives_label = Label.new()
	lives_label.text = "Lives: 3"
	lives_label.add_theme_font_size_override("font_size", 32)
	lives_label.position = Vector2(20, 70)
	add_child(lives_label)

	game_over_label = Label.new()
	game_over_label.text = "GAME OVER\nPress R to Restart"
	game_over_label.add_theme_font_size_override("font_size", 48)
	game_over_label.position = Vector2(300, 300)
	game_over_label.visible = false
	add_child(game_over_label)

	game_manager.score_changed.connect(_on_score_changed)
	game_manager.lives_changed.connect(_on_lives_changed)
	game_manager.game_over.connect(_on_game_over)

func _on_score_changed(new_score: int):
	score_label.text = "Score: " + str(new_score)

func _on_lives_changed(new_lives: int):
	lives_label.text = "Lives: " + str(new_lives)

func _on_game_over():
	game_over_label.visible = true
	get_tree().paused = true

func _process(delta):
	if game_over_label.visible and Input.is_action_pressed("ui_accept"):
		get_tree().paused = false
		get_tree().reload_current_scene()
