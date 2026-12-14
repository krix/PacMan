extends Area2D

func _ready():
	var collision_shape = CollisionShape2D.new()
	collision_shape.shape = CircleShape2D.new()
	collision_shape.shape.radius = 4
	add_child(collision_shape)

	var sprite = Sprite2D.new()
	sprite.texture = preload("res://assets/pellet.svg")
	add_child(sprite)

	area_entered.connect(_on_area_entered)

func _on_area_entered(area):
	if area.is_in_group("player_collision"):
		queue_free()
		get_tree().current_scene.pellet_collected()
