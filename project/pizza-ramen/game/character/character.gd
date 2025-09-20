extends CharacterBody2D
class_name Character

#region physics & light
const WALK_SPEED := 500
const DEADZONE := 0.05   # treat tiny movement as idle

@onready var near_light: Light2D = $NearLight
@onready var flash_light: Light2D = $Flashlight
@onready var walk_sfx: AudioStreamPlayer = $WalkSfx

func _physics_process(_delta: float) -> void:
	# 1) No gravity in top-down
	# 2) Read 4-way input and set velocity
	var dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down") # y>0 is down
	velocity = dir * WALK_SPEED

	# 3) Move
	move_and_slide()

	# 4) Drive your animation (function already exists in this script)
	update_animation(velocity)
	
	var moving := velocity.length() > DEADZONE
	if moving and not walk_sfx.playing:
		walk_sfx.play()
	
	var to_mouse := get_global_mouse_position() - global_position
	flash_light.rotation = to_mouse.angle()
	
#endregion

#region animation
@onready var sprite: AnimatedSprite2D = $Sprite

var _last_suffix: String = "down"     # remember facing when we go idle
var _last_vert_sign: int = 1          # +1 => down, -1 => up (used when x-only input)

func update_animation(velocity: Vector2) -> void:
	# 1) Decide whether we're moving or idle
	var moving := velocity.length() > DEADZONE

	# 2) Choose a 6-way direction suffix that matches your animation set
	var suffix := _choose_suffix(velocity) if moving else _last_suffix

	# 3) Build the animation name
	var next_anim: String = ""
	if moving:
		next_anim = "walk-" + suffix
	else:
		next_anim = "idle-" + suffix

	# 4) Only change animation if it actually changed (avoid restarts)
	if sprite.animation != next_anim:
		sprite.play(next_anim)

	# 5) Remember last facing (for idle orientation & x-only ties)
	_last_suffix = suffix
	if suffix.ends_with("up"):
		_last_vert_sign = -1
	elif suffix.ends_with("down"):
		_last_vert_sign = 1

func _choose_suffix(v: Vector2) -> String:
	# Snap input into these 6 directions: up, down, left-up, left-down, right-up, right-down
	# Heuristic: if vertical is clearly dominant => pure up/down; else use diagonals
	var ax := absf(v.x)
	var ay := absf(v.y)

	# If vertical dominates (or x is ~0), pick up/down
	if ay >= ax * 1.2 or is_equal_approx(v.x, 0.0):
		if v.y > 0.0:
			return "down"
		else:
			return "up"

	# If horizontal dominates but y ~0, we have no pure left/right anim;
	# bias to the last known vertical sign so we choose left/right-<up|down>
	if is_equal_approx(v.y, 0.0):
		var vert := _last_vert_sign   # +1 => down, -1 => up
		if v.x < 0.0:
			if vert > 0:
				return "left-down"
			else:
				return "left-up"
		else:
			if vert > 0:
				return "right-down"
			else:
				return "right-up"

	# Otherwise, use diagonal based on signs
	if v.x < 0.0 and v.y < 0.0:
		return "left-up"
	if v.x < 0.0 and v.y > 0.0:
		return "left-down"
	if v.x > 0.0 and v.y < 0.0:
		return "right-up"
	# v.x > 0.0 and v.y > 0.0
	return "right-down"
#endregion

func get_area_global_position() -> Vector2:
	return $Area2D.global_position
