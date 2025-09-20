extends Node2D

@onready var character: Character = $Character
@onready var objectives: Objectives = $CanvasLayer/Control/Objectives
@onready var notify: Notify = %Notify

func _ready() -> void:
	objectives.update_objective(0,0)

var item_pizza := 0
var item_ramen := 0
var item_pizza_ramen: int:
	get():
		if item_pizza == 2 and item_ramen == 2:
			return 1
		elif item_pizza == 3 and item_ramen == 3:
			return 2
		return 0

func _on_near_pizza(body: Node2D) -> void:
	if not %Pizza.visible or not (body is Character):
		return
	
	if item_pizza == 0:
		item_pizza = 1
		%Pizza.visible = false
	notify.notify_pizza()
	objectives.update_objective(item_pizza, item_ramen)

func _on_near_ramen(body: Node2D) -> void:
	if not %Ramen.visible or not (body is Character):
		return
	
	if item_ramen == 0:
		item_ramen = 1
		%Ramen.visible = false
	notify.notify_ramen()
	objectives.update_objective(item_pizza, item_ramen)

func _on_enter_microwave(body: Node2D) -> void:
	if not (body is Character):
		return
	
	print("전자렌지 도착, ", item_pizza)
	notify.notify_microwave(item_pizza)
	if item_pizza == 1:
		item_pizza = 2
	objectives.update_objective(item_pizza, item_ramen)

func _on_enter_gas_burner(body: Node2D) -> void:
	if not (body is Character):
		return
	
	notify.notify_gas_burner(item_ramen)
	if item_ramen == 1:
		item_ramen = 2
	objectives.update_objective(item_pizza, item_ramen)

func _on_exit_microwave(body: Node2D) -> void:
	pass # Replace with function body.

func _on_exit_gas_burner(body: Node2D) -> void:
	pass # Replace with function body.

func _on_enter_shrine(body: Node2D) -> void:
	if not (body is Character):
		return
	
	notify.notify_shrine(item_pizza_ramen)
	if item_pizza == 2 and item_ramen == 2:
		item_pizza = 3
		item_ramen = 3
	objectives.update_objective(item_pizza, item_ramen)
	$Enemy.is_upgraded = true
	$Enemy.move_speed = 450

func _on_near_exit(body: Node2D) -> void:
	if item_pizza == 3 and item_ramen == 3:
		get_tree().change_scene_to_file("res://game/main_menu.tscn")

func _on_area_2d_body_entered(body: Node2D) -> void:
	if body is Character:
		get_tree().change_scene_to_file("res://game/gameover.tscn")
