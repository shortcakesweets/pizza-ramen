extends RichTextLabel
class_name Notify

@onready var anim_player: AnimationPlayer = $AnimationPlayer

func notify_pizza() -> void:
	text = "[color=yellow]피자[/color]를 얻었다."
	
	if not anim_player.is_playing():
		_animate_notification()

func notify_ramen() -> void:
	text = "[color=yellow]라면[/color]을 얻었다."
	
	if not anim_player.is_playing():
		_animate_notification()

func notify_microwave(pizza_level: int) -> void:
	if pizza_level == 0:
		text = "아직은 사용할 수 없다."
	elif pizza_level == 1:
		text = "[color=yellow]데워진 피자[/color]를 얻었다."
	elif pizza_level == 2:
		text = "더이상 사용할 일은 없을 것 같다."
	
	if not anim_player.is_playing():
		_animate_notification()

func notify_gas_burner(ramen_level: int) -> void:
	if ramen_level == 0:
		text = "아직은 사용할 수 없다."
	elif ramen_level == 1:
		text = "[color=yellow]끓인 라면[/color]을 얻었다."
	elif ramen_level == 2:
		text = "더이상 사용할 일은 없을 것 같다."
		
	if not anim_player.is_playing():
		_animate_notification()

func notify_shrine(pizza_ramen_level: int) -> void:
	if pizza_ramen_level == 0:
		text = "어서 [color=yellow]데워진 피자[/color]와 [color=yellow]끓인 라면[/color]을 바쳐야해."
	elif pizza_ramen_level == 1:
		text = "드디어 바쳤다! 어서 출구로 탈출하자."
	elif pizza_ramen_level == 2:
		text = "더이상 사용할 일은 없을 것 같다."
	
	if not anim_player.is_playing():
		_animate_notification()

func notify_exit(pizza_ramen_level: int) -> void:
	if not pizza_ramen_level == 2:
		text = "아직은 나갈 수 없다."
	else:
		text = ""
	
	if not anim_player.is_playing():
		_animate_notification()

func _animate_notification() -> void:
	anim_player.stop()
	anim_player.play("show")
