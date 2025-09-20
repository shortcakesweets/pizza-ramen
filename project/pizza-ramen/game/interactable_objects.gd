extends Node2D

@onready var PositionCandidates: Node = %PositionCandidates
@onready var Pizza: Node2D        = %Pizza
@onready var Ramen: Node2D        = %Ramen
@onready var Microwave: Node2D    = %Microwave
@onready var GasBurner: Node2D    = %GasBurner
@onready var Shrine: Node2D       = %Shrine

const MIN_SEPARATION := 256.0
const MAX_TRIES := 400  # more tries -> higher chance to satisfy tight layouts

func _ready() -> void:
	_place_objects()

func _place_objects() -> void:
	# 1) Gather candidate positions (global)
	var points: Array[Vector2] = []
	for n in PositionCandidates.get_children():
		if n is Node2D:
			points.append((n as Node2D).global_position)

	# 2) Validate we have enough points
	var objects: Array[Node2D] = [Pizza, Ramen, Microwave, GasBurner, Shrine]
	if points.size() < objects.size():
		push_warning("Not enough PositionCandidates for all objects.")
		return

	# 3) Try to pick positions satisfying the min-distance constraint
	var chosen := _choose_positions(points, objects.size(), MIN_SEPARATION, MAX_TRIES)

	if chosen.is_empty():
		var fallback := points.duplicate()
		fallback.shuffle()
		chosen = fallback.slice(0, objects.size())

	# 4) Assign positions
	for i in range(objects.size()):
		objects[i].global_position = chosen[i]

func _choose_positions(points: Array[Vector2], needed: int, min_sep: float, tries: int) -> Array[Vector2]:
	# Greedy selection over many random shuffles
	for _attempt in range(tries):
		var shuffled := points.duplicate()
		shuffled.shuffle()

		var picked: Array[Vector2] = []
		for p in shuffled:
			var ok := true
			for q in picked:
				if p.distance_to(q) < min_sep:
					ok = false
					break
			if ok:
				picked.append(p)
				if picked.size() == needed:
					return picked
	return []
