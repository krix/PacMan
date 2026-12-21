extends CanvasLayer
## Score bar, lives, level indicator, center messages and score popups.

const T := 24
const WIDTH := 672
const ACCENT := Color(1.0, 0.85, 0.3)

var game: Node
var font: SystemFont
var score_label: Label
var high_label: Label
var level_label: Label
var ready_label: Label
var overlay: PanelContainer
var overlay_title: Label
var overlay_hint: Label
var lives_icons: Control
var _shown_lives := -1

func _ready():
	game = get_parent()
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Consolas", "Lucida Console", "Courier New", "monospace"])
	font.font_weight = 700

	_label("SCORE", Vector2(16, 2), 15, ACCENT)
	score_label = _label("0", Vector2(16, 20), 20, Color.WHITE)
	_label("HIGH SCORE", Vector2(0, 2), 15, ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	high_label = _label("0", Vector2(0, 20), 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	level_label = _label("LEVEL 1", Vector2(-16, 33 * T + 10), 18, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	# "READY!" sits in the empty corridor below the ghost house.
	ready_label = _label("", Vector2(0, 2 * T + 16 * T - 3), 22, Color.YELLOW, HORIZONTAL_ALIGNMENT_CENTER)

	lives_icons = Control.new()
	lives_icons.position = Vector2(0, 33 * T)
	lives_icons.draw.connect(_draw_lives)
	add_child(lives_icons)

	_build_overlay()

func _label(text: String, pos: Vector2, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, parent: Node = self) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	l.horizontal_alignment = align
	l.position = pos
	if align != HORIZONTAL_ALIGNMENT_LEFT:
		l.size = Vector2(WIDTH, size + 8)
	parent.add_child(l)
	return l

func _build_overlay():
	overlay = PanelContainer.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE  # let taps reach the game
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.88)
	style.border_color = Color(0.25, 0.55, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(18)
	overlay.add_theme_stylebox_override("panel", style)
	overlay.position = Vector2((WIDTH - 440) / 2.0, 2 * T + 13 * T)
	overlay.custom_minimum_size = Vector2(440, 0)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 10)
	overlay.add_child(box)
	overlay_title = _label("", Vector2.ZERO, 34, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, box)
	overlay_hint = _label("", Vector2.ZERO, 16, Color(0.85, 0.85, 0.85), HORIZONTAL_ALIGNMENT_CENTER, box)
	overlay.visible = false
	add_child(overlay)

func _process(_delta):
	score_label.text = str(game.score)
	high_label.text = str(game.high_score)
	level_label.text = "LEVEL %d" % game.level
	if game.spare_lives() != _shown_lives:
		_shown_lives = game.spare_lives()
		lives_icons.queue_redraw()

func show_ready(visible_now: bool):
	ready_label.text = "READY!" if visible_now else ""

func show_overlay(title: String, hint: String, color: Color):
	overlay_title.text = title
	overlay_title.add_theme_color_override("font_color", color)
	overlay_hint.text = hint
	overlay.visible = true

func hide_overlay():
	overlay.visible = false

func show_popup(text: String, pos: Vector2):
	var l := _label(text, pos - Vector2(WIDTH / 2.0, 12), 16, Color(0.4, 1.0, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	var tween := create_tween()
	tween.tween_property(l, "position:y", l.position.y - 20, 0.9)
	tween.parallel().tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.4)
	tween.tween_callback(l.queue_free)

func _draw_lives():
	for i in clampi(game.spare_lives(), 0, 6):
		var c := Vector2(30 + i * 30, 24)
		var pts := PackedVector2Array([c])
		for k in 21:
			pts.append(c + Vector2.from_angle(PI + 0.6 + (TAU - 1.2) * k / 20.0) * 10.0)
		lives_icons.draw_colored_polygon(pts, Color("#FFD700"))
