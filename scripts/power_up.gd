extends Area2D

var power_up_type: String = "invincible"
var duration: float = 8.0

func _ready():
	var collision_shape = CollisionShape2D.new()
	collision_shape.shape = CircleShape2D.new()
	collision_shape.shape.radius = 8
	add_child(collision_shape)

	var sprite = Sprite2D.new()
	sprite.texture = preload("res://assets/power_up.svg")
	sprite.centered = true
	add_child(sprite)

	var animation_tween = create_tween()
	animation_tween.set_loops()
	animation_tween.tween_property(sprite, "scale", Vector2(1.2, 1.2), 0.5)
	animation_tween.tween_property(sprite, "scale", Vector2(1.0, 1.0), 0.5)

	area_entered.connect(_on_area_entered)

func _on_area_entered(area):
	if area.is_in_group("player_collision"):
		get_tree().root.get_child(0).activate_power_up(power_up_type, duration)
		queue_free()
