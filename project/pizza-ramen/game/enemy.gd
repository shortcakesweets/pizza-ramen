extends CharacterBody2D
class_name Enemy

func _pick_wander_pos() -> Vector2:
	var n := %EnemyWanderCandidates.get_child_count()
	return %EnemyWanderCandidates.get_child(randi_range(0, n - 1)).global_position

enum State { WANDER, LINGER, PURSUE }

@onready var agent: NavigationAgent2D = $Agent
@onready var sight: RayCast2D = $Sight
@onready var linger_timer: Timer = $LingerTimer
@onready var pursue_fail_timer: Timer = $PursueFailTimer
@onready var horror_bgm: AudioStreamPlayer = $HorrorBgm

@export var move_speed: float = 400.0
@export var repath_interval: float = 0.1
@export var arrive_eps: float = 16.0
@export var sight_max_distance: float = 800.0
@export var pursue_fail_seconds: float = 3.0

@export var nav_layers: int = 1
@export var path_max_distance: float = 1e9

var _state: State = State.WANDER
var _repath_accum := 0.0
var _wander_target: Vector2
var _last_seen_pos: Vector2
var _pending_velocity := Vector2.ZERO
var _last_desired_velocity := Vector2.ZERO

var is_upgraded: bool = false

func _ready() -> void:
	# Navigation agent
	agent.navigation_layers = nav_layers
	agent.path_max_distance = path_max_distance
	agent.path_desired_distance = arrive_eps
	agent.target_desired_distance = arrive_eps
	agent.avoidance_enabled = false
	agent.velocity_computed.connect(_on_agent_velocity_computed)

	# Timers
	linger_timer.timeout.connect(_on_LingerTimer_timeout)
	pursue_fail_timer.one_shot = true
	pursue_fail_timer.wait_time = pursue_fail_seconds
	pursue_fail_timer.timeout.connect(_on_PursueFailTimer_timeout)

	# RayCast2D “vision”
	sight.enabled = true
	sight.exclude_parent = true
	sight.collide_with_bodies = true
	sight.collide_with_areas = false
	sight.hit_from_inside = true

	process_mode = Node.PROCESS_MODE_INHERIT
	_goto_new_wander_point()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(%Character):
		velocity = Vector2.ZERO
		move_and_slide()
		return

	_update_sight_to_player()
	
	if velocity.length() > 0.1:
		var target_angle := velocity.angle() + PI / 2.0
		$Sprite.rotation = lerp_angle($Sprite.rotation, target_angle, 0.2)

	# Vision → last-seen → pursue (also manages failsafe timer)
	var sees_now := _can_see_player_via_ray()
	if sees_now or is_upgraded:
		_last_seen_pos = %Character.global_position
		if _state != State.PURSUE:
			_state = State.PURSUE
			_set_chase_bgm(true)  # <-- start BGM on entering chase
		agent.target_position = _last_seen_pos
		pursue_fail_timer.stop()
		pursue_fail_timer.start(pursue_fail_seconds)
	
	match _state:
		State.WANDER:
			_tick_repath(delta, _wander_target)
			_drive_agent()
			if _arrived_at(_wander_target):
				_enter_linger()

		State.LINGER:
			agent.set_velocity(Vector2.ZERO)
			_pending_velocity = Vector2.ZERO

		State.PURSUE:
			if sees_now:
				if pursue_fail_timer.time_left < pursue_fail_seconds * 0.5:
					pursue_fail_timer.stop()
					pursue_fail_timer.start(pursue_fail_seconds)
			_tick_repath(delta, _last_seen_pos)
			_drive_agent()
			if _arrived_at(_last_seen_pos):
				if _can_see_player_via_ray():
					_last_seen_pos = %Character.global_position
					agent.target_position = _last_seen_pos
					pursue_fail_timer.stop()
					pursue_fail_timer.start(pursue_fail_seconds)
				else:
					pursue_fail_timer.stop()
					_set_chase_bgm(false)  # <-- stop BGM when chase ends
					_goto_new_wander_point()

	# Apply velocity
	if agent.avoidance_enabled:
		velocity = _pending_velocity
	else:
		velocity = _last_desired_velocity
	move_and_slide()

# --- Navigation driving ---

func _tick_repath(delta: float, target: Vector2) -> void:
	_repath_accum += delta
	if _repath_accum >= repath_interval:
		_repath_accum = 0.0
		agent.target_position = target

func _drive_agent() -> void:
	if agent.is_navigation_finished():
		_pending_velocity = Vector2.ZERO
		_last_desired_velocity = Vector2.ZERO
		agent.set_velocity(Vector2.ZERO)
		return

	var next_pos := agent.get_next_path_position()
	if next_pos.is_equal_approx(Vector2.INF):
		_pending_velocity = Vector2.ZERO
		_last_desired_velocity = Vector2.ZERO
		agent.set_velocity(Vector2.ZERO)
		return

	var to_next := next_pos - global_position
	var dist_next := to_next.length()

	var to_final := agent.target_position - global_position
	var dist_final := to_final.length()

	# Snap-arrival rule
	if dist_final <= arrive_eps:
		_last_desired_velocity = Vector2.ZERO
		_pending_velocity = Vector2.ZERO
		agent.set_velocity(Vector2.ZERO)
		return

	var steer_vec := to_next
	if dist_next <= arrive_eps and dist_final > arrive_eps:
		steer_vec = to_final

	var desired := Vector2.ZERO
	if steer_vec.length() > 0.001:
		desired = steer_vec.normalized() * move_speed

	_last_desired_velocity = desired
	_pending_velocity = desired
	agent.set_velocity(desired)

func _on_agent_velocity_computed(safe_velocity: Vector2) -> void:
	if agent.avoidance_enabled:
		_pending_velocity = safe_velocity

# --- State helpers ---

func _goto_new_wander_point() -> void:
	pursue_fail_timer.stop()
	_set_chase_bgm(false)  # <-- ensure BGM off when returning to wander
	for i in 8:
		var p := _pick_wander_pos()
		if global_position.distance_to(p) <= arrive_eps * 2.0:
			continue
		agent.target_position = p
		await get_tree().process_frame
		if not agent.is_navigation_finished():
			_wander_target = p
			_state = State.WANDER
			return
	_state = State.LINGER
	linger_timer.start()

func _enter_linger() -> void:
	_state = State.LINGER
	pursue_fail_timer.stop()
	_set_chase_bgm(false)  # <-- ensure BGM off while lingering
	linger_timer.start()

func _on_LingerTimer_timeout() -> void:
	_goto_new_wander_point()

func _on_PursueFailTimer_timeout() -> void:
	if _state == State.PURSUE:
		_set_chase_bgm(false)  # <-- stop BGM on pursue timeout
		_goto_new_wander_point()

func _arrived_at(pos: Vector2) -> bool:
	if global_position.distance_to(pos) <= arrive_eps:
		return true
	return agent.is_navigation_finished()

# --- Vision (RayCast2D LOS) ---

func _update_sight_to_player() -> void:
	var to_player := %Character.get_area_global_position() - global_position as Vector2
	if to_player.length() > sight_max_distance:
		to_player = to_player.normalized() * sight_max_distance
	sight.target_position = to_local(global_position + to_player)
	sight.force_raycast_update()

func _can_see_player_via_ray() -> bool:
	_update_sight_to_player()
	if not sight.is_colliding():
		return false
	var col := sight.get_collider()
	if col == self:
		return false
	return col == %Character

# --- Audio helper ---

func _set_chase_bgm(active: bool) -> void:
	if active:
		if not horror_bgm.playing:
			horror_bgm.play()
	else:
		if horror_bgm.playing:
			horror_bgm.stop()
