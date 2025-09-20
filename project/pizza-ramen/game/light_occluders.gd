extends Node2D

@onready var static_body_2d: StaticBody2D = $"../StaticBody2D"

func _ready() -> void:
	for collision_polygon in static_body_2d.get_children():
		collision_polygon as CollisionPolygon2D
		var light_
